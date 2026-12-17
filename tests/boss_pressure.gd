extends SceneTree
## Production floor selectors and combat clock, fixed steering and HP setup.
const Common=preload("res://tests/support/orchard_case.gd")
const Bloom=preload("res://tests/support/bloom_case.gd")
const Matriarch=preload("res://tests/support/matriarch_case.gd")
const Drowned=preload("res://tests/support/drowned_case.gd")
const Rules=preload("res://bloom_moves.gd")
const Fight=preload("res://bloom_fight.gd")
const Hazards=preload("res://bloom_hazards.gd")
const Clock=preload("res://combat_clock.gd")
var failed:=false

func _initialize()->void:call_deferred("run")

func check(ok:bool,label:String)->bool:
	if not ok:failed=true;printerr("FAIL boss pressure ",label)
	else:print("PASS ",label)
	return ok

func run()->void:
	if not Common.isolated("boss_pressure"):quit(1);return
	for fixture in [Bloom,Common,Matriarch,Drowned,Drowned]:
		var game:Node=load("res://world.tscn").instantiate()
		var base:="user://release-fixtures/pressure-"+Crypto.new().generate_random_bytes(6).hex_encode()
		game.progress.path=base+".garden";game.local_character.path=base+".character"
		game.guest_character.path=base+".guest";game.settings_path=base+".settings"
		root.add_child(game);game.set_process(false);game.set_physics_process(false)
		Clock.begin_stepped(28000)
		if check(fixture.start(game),"ordinary expedition selector"):
			if fixture==Bloom:garden(game)
			elif fixture==Drowned:
				bank(game,turn)
				turn=-turn
			else:pursuit(game,fixture==Common)
		Clock.end_stepped();game.free()
	if not failed:print("PASS: partition, mobile pursuit, nursery at range and bank intercepts")
	quit(1 if failed else 0)

var turn:=1.

func wait_for(game:Node,mode:String,phase:int)->bool:
	for i in 3000:
		if game.tactics.winding_up and game.tactics.attack_mode==mode and game.tactics.boss_phase==phase:return true
		if Common.hp(game.players[1])<55:Common.reset_hp(game.players[1])
		Common.step(game)
	return false

func garden(game:Node)->void:
	var actor:Dictionary=game.players[1]
	actor.pos=Vector3(3.5,0,1.2)
	if not check(wait_for(game,"bloom_petals",Rules.OPENING),"two-beat cast in ordinary rotation"):return
	var pair:Array=game.enemy_hazards.filter(func(h):return h.kind==Hazards.PETAL_KIND)
	if not check(pair.size()==2 and Fight.valid_saved(game) and Hazards.valid_saved(game),"valid petals for suspension"):return
	var first:Dictionary=pair[0];var second:Dictionary=pair[1]
	var malformed:=first.duplicate(true);malformed.axis=NAN
	check(not Hazards.valid(malformed) and Hazards.hint(second,Clock.now()).is_empty(),"reject malformed axis and hide queued half")
	var samples:=0
	for x in range(-50,51):
		for z in range(-50,51):
			var point:=Vector3(x*.25,0,z*.25)
			if game.battlefield.occupied(point,.34):continue
			if Hazards.covers(first,point)==Hazards.covers(second,point) or not game.battlefield.combat_sight(Vector3.ZERO,point):
				check(false,"missed or double-owned floor at "+str(point));return
			samples+=1
	check(samples>6500,"single ownership and line of attack for %d walkable quarter-meter samples"%samples)
	for seam in 12:
		var angle:float=first.axis+(seam+.5)*PI/6.
		var point:=Vector3(cos(angle),0,sin(angle))*11.5
		if Hazards.covers(first,point)==Hazards.covers(second,point):check(false,"angular seam");return
	var route:=Fight.safe_from(game,actor.pos,[first],Rules.RING_BEAT_MS)
	if not check(route!=actor.pos and route.is_finite() and Common.walk(game,1,route,first.activate-90),"walk into marked gap before first pulse"):return
	Common.reset_hp(actor)
	Common.advance(game,first.activate)
	check(Common.hp(actor)==100 and first.wave.contacts.is_empty() and Hazards.covers(second,actor.pos),"gap clears first beat and second is committed")
	Common.advance(game,second.activate)
	check(Common.hp(actor)<100 and second.wave.contacts.size()==1,"second set strikes exactly once")
	if not check(wait_for(game,"bloom_rings",Rules.OPENING),"next ring cycle"):return
	var outer:=Bloom.ring(game,3);var inner:=Bloom.ring(game,0)
	check(not outer.is_empty() and outer.inward and inner.activate-outer.activate==Rules.RING_BEAT_MS*3 and Hazards.hint(outer,Clock.now()).inward,"reverse sequence starts outside with matching crest")

func pursuit(game:Node,orchard:bool)->void:
	var actor:Dictionary=game.players[1]
	var distance:=5. if orchard else 6.7
	for i in 300:
		actor.pos=Common.at_range(game,game.tactics.position,distance,Vector3.RIGHT.rotated(Vector3.UP,i*.02))
		Common.step(game)
		if game.tactics.winding_up:break
	var mode:String=game.tactics.attack_mode
	check(game.tactics.winding_up and (mode=="orchard_slam" if orchard else mode=="matriarch_ribs"),"ranged commitment after orbit "+mode)
	if orchard:return
	if not check(Common.hit_to(game,1,floori(game.encounter_health()*.25)),"lower to scream threshold"):return
	for i in 1300:
		actor.pos=Common.at_range(game,game.tactics.position,6.7,Vector3.RIGHT.rotated(Vector3.UP,i*.015))
		if Common.hp(actor)<55:Common.reset_hp(actor)
		Common.step(game)
		if game.tactics.attack_mode=="matriarch_scream":break
	check(game.tactics.attack_mode=="matriarch_scream" and game.tactics.memory.nursery_middle_casts>0,"nursery can reach scream while chased player stays at range")

func bank(game:Node,direction:float)->void:
	var actor:Dictionary=game.players[1]
	actor.pos=Drowned.melee(game)
	if not check(Common.hit_to(game,1,floori(game.encounter_health()*.25)),"enter flooded transition"):return
	for i in 2500:
		if game.tactics.boss_phase==Drowned.Rules.FINAL:break
		if Common.hp(actor)<55:Common.reset_hp(actor)
		Common.step(game)
	if not check(game.tactics.boss_phase==Drowned.Rules.FINAL,"body emerges"):return
	for i in 240:
		actor.pos=Vector3.RIGHT.rotated(Vector3.UP,direction*i*.0109)*8.4
		game.combat_velocity[1]=Vector3.UP.cross(actor.pos.normalized())*direction*5.5
		Common.step(game)
		if game.tactics.winding_up:break
	var crest:=Drowned.entry(game,Drowned.Hazards.SLAM)
	if not check(not crest.is_empty() and game.tactics.memory.phase_plan.get("intercept",false),"detect sustained bank rotation "+str(direction)):return
	var point:Vector3=crest.point
	var predicted:Vector3=actor.pos.rotated(Vector3.UP,direction*5.5*2.1/8.4)
	check(predicted.distance_to(point)<Drowned.Rules.SLAM_RADIUS and point.distance_to(actor.pos)>5.,"committed impact intersects continuation")
	game.combat_velocity[1]=Vector3.ZERO
	Common.reset_hp(actor)
	Common.advance(game,crest.activate)
	check(crest.point==point and Common.hp(actor)==100 and game.tactics.memory.bank_turns.is_empty(),"stop avoids initial contact without retargeting")
