extends SceneTree

const Cards = preload("res://affinity_cards.gd")
const Checkpoint = preload("res://tests/support/checkpoint_card_acquisition.gd")
const Expedition = preload("res://tests/support/expedition_case.gd")
const Terrain = preload("res://tests/support/terrain_case.gd")
const Actions = preload("res://player_weapon_actions.gd")
const Vitals = preload("res://player_vitals.gd")
const Hurt = preload("res://enemy_hurtbox.gd")
const Contact = preload("res://weapon_contact.gd")
const Rules = preload("res://weaver_reaper_oracle_cards.gd")
var world: Node
var actor: Dictionary
var checks := 0
var failures := 0
var now := 0


func check(ok: bool, reason: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL weapon cards: ", reason)


func equip(frame: int, weapon: int) -> void:
	world.weapon_attacks.clear()
	world.encounter.clear_scouts()
	world.encounter.set_hp(-1, 1000)
	world.tactics.position = Vector3(0,0,1.2)
	world.tactics.rooted_until = 0
	world.tactics.boss_kind = -1
	world.tactics.winding_up = false
	world.enemy_mutations = 0
	world.combat_events.clear()
	actor.erase(Cards.STATE)
	actor.frame = frame
	actor.weapon_kind = weapon
	actor.weapon = 0
	actor.secondary = 0
	actor.catalyst = 0
	actor[Actions.STATE] = Actions.State.new()
	actor.pos = Vector3.ZERO
	actor.aim_direction = Vector3.BACK
	actor.facing = Vector3.BACK
	actor.mouse_aim = true
	world.mouse_controls.states.erase(1)
	Terrain.walls(world.battlefield,[])
	now += 10000


func take(id: String, grade := 0) -> void:
	check(Checkpoint.take(world,1,id,grade), "normal checkpoint accepts " + id)


func scout(at: Vector3) -> int:
	var id: int = world.encounter.register_scout(world.make_scout(0,at,world.encounter.scout_count()+1))
	world.encounter.set_hp(id,1000)
	return id


func cast(distance := -1.0) -> Dictionary:
	actor[Actions.STATE] = actor[Actions.STATE].with_ready_at(0)
	if distance >= 0:
		world.mouse_controls.receive(world,1,Vector2(0,2+distance),false,now)
	if not world.weapon_attacks.try_start(world.weapon_attack_world,1,actor.pos,now):
		check(false,"native weapon admitted")
		return {}
	return world.weapon_attacks.views().back()


func advance(at: int) -> void:
	world.weapon_attacks.advance(world.weapon_attack_world,at)


func staff() -> void:
	equip(1,0)
	take("spore_canopy",3)
	take("stillspore")
	var side := scout(Vector3(1.60 + Hurt.radius(world,-1),0,2.8))
	var description := preload("res://weapon_system.gd").describe(world.combat_build(actor).basic_stats())
	check("Takes root" in description and "1.75 m" in description and "2.2 s" in description, "loadout describes the purchased stationary area, radius and lifetime")
	var shot := cast(2.8)
	if shot.is_empty(): return
	advance(shot.release)
	var cloud: Dictionary = world.weapon_attacks.views()[0]
	check(cloud.origin.distance_to(Vector3(0,0,2.8))<.01 and cloud.origin==cloud.aim and cloud.due-cloud.began==2200,
		"Stillspore deposits a stationary 2.2 s ambush at the selected point")
	check(is_equal_approx(cloud.area_profile.radius,1.75) and world.encounter.hp(side)<1000,
		"a real target beyond the default cloud radius receives the expanded pulse")
	var hp: int = world.encounter.hp(side)
	advance(shot.release+1600)
	check(world.encounter.hp(side)<hp and world.combat_events.any(func(e):return e.shape=="spore_staff_cloud" and e.from==e.to and is_equal_approx(float(e.reach),1.75)),
		"a late pulse after the old lifetime still hits, and its rendered footprint agrees")
	var replica: Dictionary = shot.stats.merged({"spirit_replica":true},true)
	check(Rules.area_profile("staff",replica,preload("res://weapon_motion.gd").autonomous_profile("staff")).get("stationary",false)==false,
		"a leaf replica never duplicates the purchased ambush")


func thread() -> void:
	equip(1,1)
	check(not Checkpoint.take(world,1,"cross_stitch"),"Cross Stitch is unavailable until Silk Cinch is owned")
	take("silk_cinch")
	take("cross_stitch")
	take("spindle_draw",3)
	world.tactics.position = Vector3(0,0,2.8)
	var beside := scout(Vector3(.65,0,2.8))
	var remote := scout(Vector3(3,0,2.8))
	var key: String = world.ActionIdentity.current_stamp(world,actor)
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,4.8),"press",key,1,now)
	check(world.enemy_health()<1000 and is_equal_approx(world.tactics.position.z,2.25) and world.tactics.rooted_until==now+250,
		"the real held pulse draws and pins its original target")
	check(int(world.encounter.scout(beside).rooted_until)==now+200 and int(world.encounter.scout(remote).rooted_until)<=now
		and world.encounter.hp(beside)==1000,"Cross Stitch roots only the nearest neighbor without a second strike")
	world.mouse_controls.receive_charge_edge(world,1,Vector2(0,4.8),"release",key,1,now+1)


func seed_focus() -> void:
	equip(1,2)
	take("quickening_husk",3)
	take("toothed_radicle")
	world.tactics.position = Vector3(0,0,2.5)
	var shot := cast(2.5)
	if shot.is_empty(): return
	advance(shot.release)
	var planted: Dictionary = world.weapon_attacks.views()[0]
	check(planted.due-planted.arrival==330,"Quickening Husk changes germination after flight")
	advance(planted.arrival)
	advance(planted.due-1)
	check(world.enemy_health()==1000 and world.tactics.rooted_until==0,"Seed Focus waits for germination")
	advance(planted.due)
	check(world.enemy_health()<1000 and world.tactics.rooted_until==planted.due+600,"the actual burst damages and roots the survivor")


func talons() -> void:
	equip(3,0)
	take("lasting_notch",3)
	take("sap_return")
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(10)
	for offset in [0,3300,650]:
		now+=offset
		world.tactics.position=Vector3(0,0,1)
		var shot:=cast()
		if shot.is_empty():return
		advance(shot.release)
		if offset!=650:check(Vitals.current_hp(actor)==10,"Talons cannot heal before the eruption")
	check(Vitals.current_hp(actor)==13 and world.combat_events.any(func(e):return e.shape=="talon_payoff"),
		"extended marks bridge the old three-second expiry and the third cut restores 3 HP")


func scythe() -> void:
	equip(3,1)
	take("early_reaping",3)
	take("cross_reap")
	var description := preload("res://weapon_system.gd").describe(world.combat_build(actor).basic_stats())
	check("behind the original swing" in description and "0.325 s" in description,"loadout shows reversed and shortened scythe echo")
	var shot:=cast()
	if shot.is_empty():return
	var shape:=Contact.describe("scythe",shot.stats)
	var forward:=Vector3.BACK.rotated(Vector3.UP,float(shape.yaw_offset))
	world.tactics.position=forward*1.4
	var behind:=scout(-forward*1.4)
	advance(shot.release)
	var echo:Dictionary=world.weapon_attacks.views()[0]
	var hp:int=world.enemy_health()
	check(hp<1000 and world.encounter.hp(behind)==1000 and echo.due-shot.release==325 and echo.aim.z<echo.origin.z,
		"the direct swing hits ahead and a shorter warning aims behind it")
	actor.pos=Vector3(5,0,0)
	advance(echo.due)
	check(world.enemy_health()==hp and world.encounter.hp(behind)<1000,"the returning sweep strikes behind its original world position")


func grasp() -> void:
	equip(3,2)
	take("forked_runners",3)
	take("graves_tow",3)
	world.tactics.position=Vector3(0,0,2.65)
	var shot:=cast()
	if shot.is_empty():return
	var plain:Dictionary=shot.stats.duplicate()
	plain.erase(Rules.CAPTURE)
	var extra:=scout(Vector3.ZERO)
	var found:=false
	for i in 36:
		world.encounter.scout(extra).pos=Vector3(.4+i*.035,0,2)
		if Contact.accepts(world,extra,shot.origin,shot.aim,"whip",shot.stats) and not Contact.accepts(world,extra,shot.origin,shot.aim,"whip",plain):
			found=true
			break
	advance(shot.release)
	check(found and world.encounter.hp(extra)<1000,"Forked Runners catches a body outside the original lash path")
	world.encounter.clear_scouts()
	world.tactics.position=Vector3(0,0,2.65)
	now+=1000
	shot=cast()
	advance(shot.release)
	check(world.tactics.position.z<1.45 and world.combat_events.any(func(e):return e.shape=="grave_draw"),
		"Grave Tow moves a real lesser target farther than the normal 0.85 m pull")


func bell() -> void:
	equip(4,0)
	take("far_chime",3)
	take("receding_chime")
	var description := preload("res://weapon_system.gd").describe(world.combat_build(actor).basic_stats())
	check("3.3 m reach" in description,"equipped Bloom Bell shows its actual expanded range")
	var radius:=Hurt.radius(world,-1)
	world.tactics.position=Vector3(0,0,2.7+radius+.35)
	var start:Vector3=world.tactics.position
	var shot:=cast()
	if shot.is_empty():return
	advance(shot.release)
	advance(shot.release+450)
	check(world.enemy_health()<1000 and world.tactics.position.z>start.z+.70
		and world.combat_events.any(func(e):return e.shape=="bloom_bell_wave" and is_equal_approx(float(e.reach),3.3)),
		"the wider rendered bell wave reaches its outer band and pushes the enemy away")


func lantern() -> void:
	equip(4,1)
	take("votive_light")
	take("omen_halo",3)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(10)
	var center:=Vector3(0,0,1.65)
	world.tactics.position=center+Vector3(1.8+Hurt.radius(world,-1),0,0)
	var second:=scout(center+Vector3(.65,0,0))
	var shot:=cast(1.65)
	if shot.is_empty():return
	advance(shot.release)
	var omen:Dictionary=world.weapon_attacks.views()[0]
	advance(omen.due)
	check(world.enemy_health()<1000 and world.encounter.hp(second)<1000 and Vitals.current_hp(actor)==13,
		"the wider omen catches two foes and heals the traveler inside exactly once")
	world.encounter.clear_scouts()
	world.tactics.position=Vector3(8,0,8)
	now+=1500
	shot=cast(1.65)
	advance(shot.release)
	advance(world.weapon_attacks.views()[0].due)
	check(Vitals.current_hp(actor)==13,"a lantern on empty ground cannot heal the party")


func lyre() -> void:
	equip(4,2)
	take("last_verse")
	take("far_refrain",3)
	var description := preload("res://weapon_system.gd").describe(world.combat_build(actor).basic_stats())
	check("Up to 5 enemies" in description and "3.55 m" in description,"equipped Lyre shows both the extra note and hop distance")
	world.tactics.position=Vector3(0,0,1.4)
	var targets:Array[int]=[]
	for x in [3.55,5.85,8.0,10.2]: targets.append(scout(Vector3(x,0,1.75)))
	var shot:=cast()
	if shot.is_empty():return
	advance(shot.release)
	advance(shot.due)
	for index in 4:
		if world.weapon_attacks.is_empty():
			check(false,"Chorus Lyre has a live resonance for enemy %d" % (index+1))
			return
		var next:Dictionary=world.weapon_attacks.views()[0]
		advance(next.due)
	check(targets.all(func(id):return world.encounter.hp(id)<1000) and world.weapon_attacks.is_empty(),
		"the extended first hop crosses the old gap, then Last Verse reaches a fifth distinct enemy")


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	world=load("res://world.tscn").instantiate()
	var path:="user://release-fixtures/weapon-card-"+str(OS.get_process_id())
	world.progress.path=path+".garden"
	world.local_character.path=path+".character"
	world.guest_character.path=path+".guest"
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	actor=world.players[1]
	Expedition.set_membership(world,actor,true)
	now=preload("res://combat_clock.gd").now()
	staff()
	thread()
	seed_focus()
	talons()
	scythe()
	grasp()
	bell()
	lantern()
	lyre()
	world.free()
	await process_frame
	if failures==0: print("PASS: 19 purchased weapon cards across all nine Weaver, Reaper and Oracle weapons (%d checks)"%checks)
	quit(int(failures>0))
