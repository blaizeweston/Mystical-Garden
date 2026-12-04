extends SceneTree
const Common = preload("res://tests/support/orchard_case.gd")
const Drowned = preload("res://tests/support/drowned_case.gd")
const Matriarch = preload("res://tests/support/matriarch_case.gd")
const Bloom = preload("res://tests/support/bloom_case.gd")
const Discovery = preload("res://boss_discovery.gd")
const Hud = preload("res://boss_health_hud.gd")
const Clock = preload("res://combat_clock.gd")
const Outgoing = preload("res://outgoing_hits.gd")
var failed := false

func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> bool:
	if not ok: failed=true; printerr("FAIL boss HUD: ",label)
	else: print("PASS ",label)
	return ok

func run() -> void:
	if not Common.isolated("boss_health_hud"): printerr("FAIL disposable root required"); quit(1); return
	var game: Node = load("res://world.tscn").instantiate()
	var base := "user://release-fixtures/boss-hud-"+Crypto.new().generate_random_bytes(6).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game)
	game.set_process(false); game.set_physics_process(false)
	Clock.begin_stepped(30000)
	for kind in [20,21,22,23]:
		var fixture = {20:Common,21:Drowned,22:Matriarch,23:Bloom}[kind]
		if not check(fixture.start(game),"ordinary generated boss %d"%kind): break
		if not exercise(game,kind): break
	var hud: Control = Hud.new()
	root.add_child(hud)
	var intro := {"identity":"restored","kind":20,"hp":3,"maximum":1000,"discovered":true}
	hud.update_view(intro)
	check(hud.visible and hud.last_reveal=="restored" and Hud.INTRO_SLOTS.values().all(func(slot):return slot.is_empty()),"late discovery restores directly; all four awakening slots are empty")
	for width in [640,760,850,1100,1920]:
		var bounds := Hud.bounds(Vector2(width,720))
		check(bounds.position.y>104 and bounds.position.x>=216 and bounds.end.x<=width-216 and is_equal_approx(bounds.get_center().x,width*.5),"centered layout fits floor tracker and both gutters at %d"%width)
		for kind in [20,21,22,23]:
			var track := Hud.outline(bounds,kind)
			for ratio in [.001,.1,.5,1.0]:
				var edge: float = bounds.position.x+bounds.size.x*ratio
				var fill := Hud.clipped(track,edge)
				check(fill.size()>=3 and Array(fill).all(func(point):return point.x<=edge+.001) and not Geometry2D.triangulate_polygon(fill).is_empty(),"valid exact fill contour %d/%d/%s"%[kind,width,ratio])
	hud.free()
	Clock.end_stepped();game.free()
	if not failed: print("PASS: authoritative encounter discovery, exact boss health and layout")
	quit(1 if failed else 0)

func exercise(game: Node,kind: int) -> bool:
	var actor: Dictionary=game.players[1]
	var panel: Control=game.ui._player_hud.boss_panel
	var point: Vector3=game.tactics.position
	# Choose legal points beyond and within the exact body-extended sight radius.
	var margin := Discovery.body_margin(kind,game.tactics.boss_phase,true)
	var far := Common.at_range(game,point,6.8+margin+.65)
	var near := Common.at_range(game,point,6.8+margin-1.0)
	if not check(far.is_finite() and near.is_finite(),"reachable sight test locations"): return false
	actor.pos=far; game._process(.05)
	if not check(not panel.visible and not game.stage.foe.visible and not Discovery.revealed(game),"fresh encounter undiscovered beyond ordinary sight"): return false
	# Falling/spectating is not independent discovery.
	var life = actor[game.PlayerLifecycle.STATE]
	actor.pos=near; actor[game.PlayerLifecycle.STATE]=life.fall()
	Discovery.observe(game)
	if not check(not Discovery.revealed(game),"fallen participant cannot reveal"): return false
	actor[game.PlayerLifecycle.STATE]=life
	actor.pos=far
	if not check(Common.walk(game,1,near,Clock.now()+2500),"ordinary movement crosses sight threshold"): return false
	game._process(.05)
	if not check(panel.visible and panel.last_reveal=="discovered" and game.stage.foe.visible and panel.view.maximum==game.encounter_health() and panel.view.hp==game.enemy_health(),"first actual sight reveals exact full boss health"): return false
	if not check(not Discovery.observe(game),"already discovered encounter never raises first-sighting edge again"):return false
	var target := floori(game.encounter_health()*.12)
	if not check(Common.hit_to(game,1,target),"real HP owner receives damage"):return false
	game._process(.05)
	if not check(panel.view.hp==game.enemy_health() and panel.view.maximum==game.encounter_health(),"low-health HUD reads authoritative HP, not a second health pool"): return false
	actor.pos=Common.at_range(game,game.tactics.position,6.8+margin+.65)
	game._process(.05)
	if not check(panel.visible and Discovery.revealed(game) and not game.stage.foe.visible,"retreat hides body but not discovered HUD"): return false
	# A departure/defeat clears the panel, and the next actual generated boss
	# starts undiscovered. The boss's normal real life owner confirms defeat.
	Outgoing.hit_world(game,1,-1,actor.pos,{"affinity_hp":game.enemy_health()+100,"damage":0.0,"knockback":0.0},Clock.now())
	game._process(.05)
	return check(game.enemy_health()==0 and not panel.visible and not Discovery.revealed(game),"confirmed defeat hides HUD")
