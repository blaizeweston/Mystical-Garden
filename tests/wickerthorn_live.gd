extends SceneTree
## Actual procedural tree selection and an independently authored opening
## strike, followed by a detached ground stab; no synthetic target actor.
const Case=preload("res://tests/support/expedition_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Perches=preload("res://enemy_perches.gd")
const Clock=preload("res://combat_clock.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Attack=preload("res://enemy_attack.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Wickerthorn: ",detail)
	if not ok:failed=true
	return ok

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="wickerthorn_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/wicker-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(22000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var slot:=Wicker.generate(game,actor,0)
	if require(slot>=0,"ordinary Grove composition selects a Wickerthorn on an actual tree"):
		exercise(game,actor,slot)
	if not failed:
		for route in [1,2]:
			slot=Wicker.generate(game,actor,route)
			if not require(slot>=0,"actual procedural biome %d supplies another valid tree perch"%route):break
			var attached:Node3D=Wicker.present(game,slot)
			if not require(attached.presentation_mode=="wrapped" and attached.reveal==0. and not attached.bark_asset.is_empty(),"actual biome tree supplies its own dark wrapped skin"):break
			if route==1 and not exercise_blocked(game,actor,slot):break
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Wickerthorn true perch, independent opening and stab, source identity and trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	var token:int=game.encounter.token(slot)
	var perch:Dictionary=scout.framework_perch.duplicate(true)
	var origin:Vector3=perch.anchor
	var approach:=Wicker.approach(game,scout)
	actor.pos=game.battlefield.entry
	if not require(Perches.valid(game.battlefield,perch) and scout.pos==origin and origin.distance_to(game.battlefield.entry)>=Perches.INITIAL_ENTRY_CLEARANCE and game.prepare_resumed_enemy_framework(),"perch owns a valid generated tree identity and grounded adjacent anchor beyond the ordinary entry safety lane"):return
	var art:=Wicker.present(game,slot)
	if not require(art.presentation_mode=="wrapped" and art.reveal==0. and art.material.get_shader_parameter("camouflage")==1.,"actual live imported silhouette and fully camouflaged dark split"):return
	for _i in 20:Roll.step(game)
	if not require(scout.framework_perched and scout.pos==origin and int(scout.windup)==0,"no premature roaming or opening before approach"):return
	actor.pos=approach
	if not require(Wicker.lock(game,slot,Wicker.OPENING),"scripted shared brain locks actual one-shot spring"):return
	var plan:Dictionary=scout.attack.duplicate(true)
	var mark:Vector3=plan.to
	var hints:Array=game.attack_hints_snapshot()
	var pose:Dictionary=Attack.poses(hints)[slot]
	if not require(plan.mode=="perch_spring" and plan.role=="pounce" and plan.from==origin and is_equal_approx(float(plan.radius),.95) and pose.perch_active and pose.perch_tree==perch.tree and pose.mode=="perch_spring","distinct locked circle plus actual tree pose, not a ground stab"):return
	scout.framework_perch.tree="unknown-tree";game.enemy_framework.invalidate()
	if not require(not game.enemy_framework.prepare(),"invalid saved tree identity refuses reconstructing a launch"):return
	scout.framework_perch=perch.duplicate(true);game.enemy_framework.invalidate()
	if not require(game.enemy_framework.prepare() and scout.attack==plan,"exact valid perch and captured aim reconstruct"):return
	var saved:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate();scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.framework_perch==perch and scout.attack==plan and game.encounter.token(slot)==token,"value-only perch and captured launch survive codec reconstruction"):return
	Roll.advance(game,int(scout.windup)-roundi(float(plan.presentation_windup_ms)*.38))
	art=Wicker.present(game,slot)
	if not require(art.presentation_mode=="peel" and art.progress>.55 and art.reveal>0. and art.reveal<1.,"actual committed one-arm peel and controlled reveal sample"):return
	actor.pos=Wicker.evade(game,origin,mark)
	if not require(Vector3(actor.pos).is_finite(),"actual terrain allows a sidestep from the locked landing"):return
	var hp:=Vitals.current_hp(actor)
	Roll.advance(game,int(scout.windup)-20)
	if not require(scout.pos==origin and Vitals.current_hp(actor)==hp and scout.framework_perched,"no movement or damage early in the warning"):return
	Roll.advance(game,int(scout.windup))
	if not require(scout.pos.distance_to(mark)<.01 and not scout.framework_perched and Vitals.current_hp(actor)==hp and int(scout.framework_recovery)>Clock.now(),"one committed launch reaches unchanged landing, misses evading player, and opens real recovery"):return
	art=Wicker.present(game,slot)
	if not require(art.presentation_mode=="land" and art.reveal==1. and game.stage.support_models[slot].position.distance_to(game.Stage.WILD_OFFSET+scout.pos)<.03,"accepted landing projects the real body at the endpoint"):return
	actor.pos=Wicker.near(game,scout.pos,1.05)
	var locked:bool=Vector3(actor.pos).is_finite() and Wicker.lock(game,slot,Wicker.STAB)
	if not locked:
		var sim=game.enemy_framework.sim
		print("Wicker detached diagnostic: ",{"scout":scout.pos,"player":actor.pos,"windup":scout.windup,"attack":scout.get("attack",{}),"perched":scout.framework_perched,"opening_pool":sim.pool.opening_pending[slot],"hp":Vitals.current_hp(actor),"native_point":sim.abilities._motion_position(slot),"native_visible":sim.perception.sees(slot,0),"native_line":sim.locomotion.world.line_clear(scout.pos.x,scout.pos.z,actor.pos.x,actor.pos.z,0.0),"host_line":game.battlefield.clear_line(scout.pos,actor.pos),"native_behaviour":sim.pool.behaviour[slot],"native_ready":sim.pool.ready_at[slot],"tick":sim.clock.tick,"ready":scout.ready,"now":Clock.now()})
	if not require(locked,"detached body selects its independent grounded Needle stab"):return
	var sector:Dictionary=scout.attack.framework_release.sector
	var from:Vector3=Perches.v3(sector.from)
	var forward:Vector3=Perches.v3(sector.facing)
	actor.pos=from+forward*.82
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	if not require(scout.attack.mode=="needle_stab" and scout.attack.role=="enemy_sweep" and is_equal_approx(float(sector.radius),1.65) and is_equal_approx(float(sector.span),.72),"separate real narrow sector, not another spring"):return
	Roll.advance(game,int(scout.windup))
	if not require(scout.pos==from and Vitals.current_hp(actor)<hp and not scout.framework_perched,"real grounded stab hits without moving back to its tree"):return
	art=Wicker.present(game,slot)
	if not require(art.presentation_mode=="recover" and art.thorn_tip(art.side).z>1.25,"actual accepted grounded stab is shown at full narrow reach"):return
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	var kills:int=game.encounter_kill_records.filter(func(row):return row.kind==Wicker.KIND).size()
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and kills==1 and game.encounter_kill_records.filter(func(row):return row.kind==Wicker.KIND).size()==1,"one stable Wickerthorn trophy identity and no duplicate receipt")


func exercise_blocked(game:Node,actor:Dictionary,slot:int)->bool:
	var scout:Dictionary=game.encounter.scout(slot)
	var anchor:Vector3=scout.pos
	if not require(Wicker.lock(game,slot,Wicker.OPENING),"second biome actual spring locks"):return false
	var due:int=scout.windup
	scout.rooted_until=due+900
	actor.pos=scout.attack.to
	var hp:=Vitals.current_hp(actor)
	Roll.advance(game,due)
	if not require(scout.pos==anchor and scout.framework_perched and Vitals.current_hp(actor)==hp,"a genuine rooted launch is denied at its due time, no distant damage or false detachment"):return false
	var art:=Wicker.present(game,slot)
	if not require(art.presentation_mode=="wrapped" and art.reveal==0.,"denied launch stays attached and dark instead of manufacturing a landing"):return false
	actor.pos=Wicker.approach(game,scout)
	Roll.advance(game,maxi(int(scout.ready),int(scout.rooted_until)))
	return require(Wicker.lock(game,slot,Wicker.OPENING),"after interruption/root and recovery a still-attached source can lock a fresh valid opening")
