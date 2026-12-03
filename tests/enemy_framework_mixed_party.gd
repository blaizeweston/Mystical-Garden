extends SceneTree
## Independent peers reproduce both implemented kits in one ordinary generated
## roster. Clear fixture terrain isolates actual simultaneous footprints from
## sight/clearance variation. No synthetic participants or client-side damage.
const Case=preload("res://tests/support/expedition_case.gd")
const Session=preload("res://network_session.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Escape=preload("res://thief_escape.gd")
const Cutoff=preload("res://tests/support/hookthief_cutoff_case.gd")
const WorldView=preload("res://tests/support/world_presentation_case.gd")
const ORCHID:=6
const THIEF:=16
var game:Node
var role:String
var base:String
var failed:=false

func _initialize() -> void:call_deferred("run")

func check(ok:bool,message:String) -> bool:
	if not ok:
		failed=true
		printerr("FAIL mixed botanical party ",role,": ",message)
	return ok

func mark(key:String,value:Variant=true) -> void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE)
	file.store_var(value)

func marked(key:String) -> bool:return FileAccess.file_exists(base+key)
func read(key:String) -> Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()

func guests_marked(key:String) -> bool:
	return marked(key+"-1") and marked(key+"-2") and marked(key+"-3")

func until(predicate:Callable) -> bool:
	var limit:=Time.get_ticks_msec()+25000
	while not predicate.call() and Time.get_ticks_msec()<limit:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()

func step() -> void:
	Clock.step()
	game.tick_enemies(1.0/60.0,Clock.now())

func run() -> void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="enemy_framework_mixed_party":
		printerr("FAIL: disposable validation profile required")
		quit(1)
		return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/botanical-party-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden"
	game.local_character.path=base+role+".character"
	game.guest_character.path=base+role+".guest"
	game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":
		await host_run()
		Clock.end_stepped()
	elif role=="overflow":
		await overflow_run()
	else:
		await guest_run()
	game.free()
	if not failed:print("PASS: mixed botanical party ",role,"; real ordinary roster, concurrent warnings, host damage, carrier rake/route, all peer reconciliation and capacity")
	quit(1 if failed else 0)

func overflow_run() -> void:
	if not check(await until(func():return marked("full")),"ordinary party full"):return
	if not check(game.session_world.join("127.0.0.1")==OK,"fifth peer attempts ordinary join"):return
	if not check(await until(func():return game.network_session.role()!="Connecting"),"fifth peer receives outcome"):return
	check(game.network_session.role()=="Solo","fifth peer refused")
	mark("overflow")

func host_run() -> void:
	if not check(Framework.available() and game.session_world.host()==OK,"ordinary host with approved native framework"):return
	if not check(await until(func():return game.players.size()==4 and game.players.values().all(func(p):return Session.ready_for(p))),"three independently registered guests"):return
	mark("full")
	if not check(await until(func():return marked("overflow")) and game.players.size()==4,"fifth refusal preserves four participants"):return
	game.set_physics_process(false)
	var peers:Array=game.players.keys()
	peers.sort_custom(func(a,b):return Session.slot_for(game.players[a])<Session.slot_for(game.players[b]))
	for peer in peers:
		var player:Dictionary=game.players[peer]
		Case.set_membership(game,player,true)
		player[Life.STATE]=player[Life.STATE].clear_inactive()
		player[Vitals.STATE]=player[Vitals.STATE].with_hp(100)
		player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	Case.set_world(game,{"destination":1,"encounter_number":7,"depth":1})
	Clock.begin_stepped(20000)
	var orchid:=-1
	var thief:=-1
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(1,7,seed)
		var roster:=Composition.roster(game,game.Director.scout_count(game))
		if ORCHID not in roster or THIEF not in roster:continue
		game.reset_encounter(seed)
		orchid=-1;thief=-1
		for slot in game.encounter.scout_count():
			var body:Dictionary=game.encounter.scout(slot)
			if not Framework.marked(body):continue
			if int(body.kind)==ORCHID:orchid=slot
			elif int(body.kind)==THIEF:thief=slot
		if orchid>=0 and thief>=0:break
	if not check(orchid>=0 and thief>=0 and game.encounter_party_size==4,"both marked kits generated normally for four participants"):return
	game.encounter.despawn(-1)
	for slot in game.encounter.scout_count():
		if slot not in [orchid,thief]:game.encounter.despawn(slot)
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var flower:Dictionary=game.encounter.scout(orchid)
	var hook:Dictionary=game.encounter.scout(thief)
	flower.pos=Vector3(-3,0,0);flower.engaged=true
	hook.pos=Vector3(3,0,0);hook.engaged=true
	game.players[peers[0]].pos=Vector3(-3,0,4)
	game.players[peers[1]].pos=Vector3(-3,0,3.8)
	game.players[peers[2]].pos=Vector3(3.75,0,0)
	game.players[peers[3]].pos=Vector3(3.8,0,.25)
	for _i in 180:
		step()
		if int(flower.windup)>Clock.now() and int(hook.windup)>Clock.now():break
	if not check(flower.get("attack",{}).has("framework_release") and hook.get("attack",{}).get("framework_release",{}).has("sector"),"both simultaneous scripted commitments"):return
	var points:Array=flower.attack.patches.duplicate()
	var sector:Dictionary=hook.attack.framework_release.sector
	if not check(points.size()==3 and is_equal_approx(float(sector.span),1.65),"full authored warning geometry"):return
	var warning:Array=game.attack_hints_snapshot().filter(func(h):return h.role=="enemy_sweep" and int(h.actor)==thief)
	if not check(warning.size()==1,"one actual rake warning"):return
	mark("warning",{"flower":orchid,"hook":thief,"points":points,"rake":warning[0]})
	if not check(await until(func():return guests_marked("warning")),"every guest receives identical pool and rake warnings and both models"):return
	var from:=Vector3(sector.from.x,0,sector.from.y)
	var direction:=Vector3(sector.facing.x,0,sector.facing.y)
	# Each attack has one real hit and one clear evade; the two attacks
	# commit concurrently but their damage regions do not overlap here.
	game.players[peers[0]].pos=Vector3(points[0]).lerp(Vector3(points[1]),.5)
	game.players[peers[1]].pos=points[0]
	game.players[peers[2]].pos=from+direction*.4
	game.players[peers[3]].pos=from-direction*.4
	var due:=maxi(int(flower.windup),int(hook.windup))
	while Clock.now()<due:step()
	if not check(game.enemy_hazards.size()==3 and int(hook.windup)==0,"one authoritative release of each kit"):return
	if not check(Vitals.current_hp(game.players[peers[2]])<100 and Vitals.current_hp(game.players[peers[3]])==100,"rake hit and behind-sector evade"):return
	mark("pools")
	if not check(await until(func():return guests_marked("pools")),"every guest receives three active hazard positions"):return
	game.Bosses.tick_hazards(game,maxi(Clock.now(),int(game.enemy_hazards[0].activate)))
	if not check(Vitals.current_hp(game.players[peers[1]])<100 and Vitals.current_hp(game.players[peers[0]])==100,"pool hit and gap evade"):return
	var health:={}
	for peer in peers:health[peer]=Vitals.current_hp(game.players[peer])
	mark("health",health)
	if not check(await until(func():return guests_marked("health")),"all peers reconcile host-confirmed health"):return
	await host_carrier(peers,orchid,thief,hook)
	mark("done")

func host_carrier(peers:Array,orchid:int,slot:int,hook:Dictionary) -> void:
	# Continue from the same normally generated Hookthief, with the first
	# mixed-combat outcome already confirmed by every independent guest.
	game.encounter.despawn(orchid)
	game.enemy_hazards.clear()
	var far:Vector3=game.battlefield.entry if hook.pos.distance_to(game.battlefield.entry)>4.0 else game.battlefield.advance
	for peer in peers:
		game.players[peer].pos=far
		game.players[peer][Vitals.STATE]=game.players[peer][Vitals.STATE].with_hp(100)
		game.players[peer][Conditions.STATE]=game.players[peer][Conditions.STATE].clear_grace()
	var at:Vector3=hook.pos
	game.wild_item_drops.assign([{"id":"party-hook-cargo","owner":peers[2],"stack":{"item":game.Items.part_id(game.Parts.monster_part(0)),"quantity":2},"position":[at.x,0,at.z]}])
	for _i in 300:
		if int(hook.windup)>Clock.now():break
		step()
	if not check(int(hook.windup)>Clock.now() and hook.attack.get("mode","")=="trophy_grab" and hook.attack.get("drop_id","")=="party-hook-cargo","shared carrier locks the genuine next trophy grab"):return
	var due:int=hook.windup
	while Clock.now()<due:step()
	if not check(hook.get("stolen",[]).size()==1 and game.wild_item_drops.is_empty() and hook.has("escape"),"genuine host pickup assigns exactly one cargo"):return
	var lane:=Cutoff.lane(game,hook)
	if not check(not lane.is_empty(),"same real carrier has a reachable forward route"):return
	at=lane.from
	var forward:Vector3=lane.forward
	var side:=forward.cross(Vector3.UP)
	# All observers remain near enough to see the model, but only the real
	# guest in the narrow route is blocking it.
	game.players[peers[0]].pos=at-forward*3
	game.players[peers[1]].pos=at-forward*2.5+side*1.4
	game.players[peers[3]].pos=at-forward*2.5-side*1.4
	game.players[peers[2]].pos=lane.point
	if not check(Escape.cut_off(game,hook) and Cutoff.lock_rake(hook,step),"actual guest's blockade yields to the legal shared rake"):return
	var sector:Dictionary=hook.attack.framework_release.sector
	var warning:Array=game.attack_hints_snapshot().filter(func(h):return h.role=="enemy_sweep" and int(h.actor)==slot)
	var route:=Escape.route_info(game,hook,slot)
	var cargo:Array=hook.stolen.duplicate(true)
	if not check(warning.size()==1 and not route.is_empty() and hook.pos==at and int(hook.attack[preload("res://enemy_attack.gd").SCOUT_COMMIT].target)==int(peers[2]),"carrier locks a real guest target without abandoning its route"):return
	mark("carrier-warning",{"slot":slot,"rake":warning[0],"route":route})
	if not check(await until(func():return guests_marked("carrier-warning")),"every guest sees the actual carrier, exact rake warning and same trail"):return
	var facing:=Vector3(sector.facing.x,0,sector.facing.y)
	game.players[peers[2]].pos=at+facing*.45
	game.players[peers[1]].pos=at+facing*.52
	game.players[peers[3]].pos=at-facing*.4
	due=int(hook.windup)
	while Clock.now()<due:step()
	if not check(Vitals.current_hp(game.players[peers[2]])<100 and Vitals.current_hp(game.players[peers[1]])<100 and Vitals.current_hp(game.players[peers[3]])==100 and Vitals.current_hp(game.players[peers[0]])==100,"committed carrying rake hits both eligible guest lives, not behind or far participants"):return
	if not check(hook.stolen==cargo and Escape.route_info(game,hook,slot)==route and game.wild_item_drops.is_empty(),"rake keeps original custody and exact tunnel route"):return
	var health:={}
	for peer in peers:health[peer]=Vitals.current_hp(game.players[peer])
	mark("carrier-health",health)
	if not check(await until(func():return guests_marked("carrier-health")),"all guests reconcile carrying-rake damage and unchanged route"):return
	preload("res://outgoing_hits.gd").hit_world(game,peers[0],slot,hook.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	if not check(game.encounter.hp(slot)==0 and game.wild_item_drops.filter(func(drop):return drop.id=="party-hook-cargo" and drop.owner==peers[2] and drop.stack.quantity==2).size()==1,"defeat returns exact actual guest-owned cargo once"):return
	mark("carrier-recovered",slot)
	check(await until(func():return guests_marked("carrier-recovered")),"all guests remove the recovered carrier and its trail")

func guest_run() -> void:
	game.guest_character.data.name="Botanical guest "+role
	game.guest_character.save_profile()
	if not check(game.session_world.join("127.0.0.1")==OK,"ordinary Garden connection"):return
	if not check(await until(func():return marked("warning") and game.guest_replication.has_details()),"real mixed warning arrives"):return
	var expected:Dictionary=read("warning")
	if not check(await until(func():return matching_pools("artillery",expected.points) and matching_rake(expected.rake)),"exact three spots and committed rake direction, span and radius"):return
	if not check(await until(func():return botanical(expected.flower) and botanical(expected.hook)),"both botanical models selected by the real guest roster"):return
	mark("warning-"+role)
	if not check(await until(func():return marked("pools") and matching_pools("hazard",expected.points)),"same three hazard positions after release"):return
	mark("pools-"+role)
	if not check(await until(func():return marked("health") and all_health(read("health"))),"host-confirmed damage and evades reconcile for the whole party"):return
	mark("health-"+role)
	if not check(await until(func():return marked("carrier-warning")),"real carrier follow-up arrives"):return
	var carrying:Dictionary=read("carrier-warning")
	if not check(await until(func():return matching_rake(carrying.rake) and matching_carrier(carrying)),"carrier keeps visible cargo, exact rake warning and shared tunnel route"):return
	mark("carrier-warning-"+role)
	if not check(await until(func():return marked("carrier-health") and all_health(read("carrier-health")) and matching_carrier(carrying)),"host-confirmed carrying rake health and route reconcile"):return
	mark("carrier-health-"+role)
	if not check(await until(func():return marked("carrier-recovered") and not (game.guest_replication.campaign_word(19+int(carrying.slot))&game.Enemies.BOTANICAL_CARRY) and not WorldView.component(game,"map").thief_routes.any(func(row):return row.id==carrying.slot)),"original carrier marker and cargo clear after defeat"):return
	mark("carrier-recovered-"+role)
	check(await until(func():return marked("done")),"host completes")

func botanical(slot:int) -> bool:
	return (game.guest_replication.campaign_word(19+slot)&game.Enemies.BOTANICAL_PRESENTATION)!=0 and game.stage.scout_models[slot].get("botanical",false)

func matching_pools(role_name:String,points:Array) -> bool:
	var hints:Array=game.guest_replication.details().get("attack_hints",[])
	return points.all(func(point):return hints.any(func(h):return h.role==role_name and world_point(h.to).is_equal_approx(point) and is_equal_approx(float(h.radius),.5)))

func world_point(coordinates:Array) -> Vector3:
	return Vector3(float(coordinates[0]),0,float(coordinates[2]))

func matching_rake(expected:Dictionary) -> bool:
	for h in game.guest_replication.details().get("attack_hints",[]):
		if h.role!="enemy_sweep" or int(h.actor)!=int(expected.actor):continue
		if (world_point(h.from).is_equal_approx(world_point(expected.from))
			and world_point(h.face).is_equal_approx(world_point(expected.face))
			and is_equal_approx(float(h.radius),float(expected.radius))
			and is_equal_approx(float(h.span),float(expected.span))):return true
	return false

func all_health(expected:Dictionary) -> bool:
	return expected.keys().all(func(peer):return game.players.has(peer) and is_equal_approx(Vitals.current_hp(game.players[peer]),float(expected[peer])))

func matching_carrier(expected:Dictionary) -> bool:
	var slot:int=expected.slot
	if not botanical(slot) or not (game.guest_replication.campaign_word(19+slot)&game.Enemies.BOTANICAL_CARRY):return false
	var actor:Dictionary=game.stage.scout_models[slot]
	if not actor.model.get_node("LowBody/CarrySocket").visible:return false
	return WorldView.component(game,"map").thief_routes.any(func(row):return row.id==slot and row.token==expected.route.token and row.tunnel==expected.route.tunnel and row.path==expected.route.path)
