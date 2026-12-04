extends SceneTree
## Natural ordinary admission, recipient-local effect admission, real movement
## and recovery, wire presentation, bounded reconstruction and stable loot.
const Case=preload("res://tests/support/expedition_case.gd")
const Flora=preload("res://tests/support/pollenveil_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Pollen=preload("res://mob_sim/abilities/sustained_support.gd")
const Fields=preload("res://enemy_support_fields.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Catalog=preload("res://enemy_catalog.gd")
const MobClock=preload("res://mob_sim/mob_clock.gd")
var failed:=false

func _initialize()->void:call_deferred("run")

func require(ok:bool,message:String)->bool:
	print("PASS " if ok else "FAIL ordinary Pollenveil: ",message)
	if not ok:failed=true
	return ok

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="pollenveil_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/pollen-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(20000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true)
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	var selected:=Flora.generate(game,actor)
	if require(not selected.is_empty(),"ordinary generation creates a living Pollenveil and escort"):exercise(game,actor,selected)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Pollenveil support fields, movement, recovery, reconstruction and stable reward")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,selected:Dictionary)->void:
	var initial:Dictionary=game.encounter.scout(selected.flower)
	if not require(initial.get(Framework.MARKER,"")==Framework.KIT and selected.strain==Pollen.strain_for(selected.token) and Fields.active_strains(game).has(selected.flower),"stable token selects a real planted strain on generated terrain"):return
	Terrain.walls(game.battlefield,[])
	for slot in game.encounter.scout_count():game.encounter.despawn(slot)
	game.encounter.despawn(-1)
	var move:=Flora.flower(game,Pollen.Strain.MOVEMENT,Vector3(-1.1,0,0),0)
	var recover:=Flora.flower(game,Pollen.Strain.RECOVERY,Vector3(0,0,-1.5),1)
	var slow:=Flora.flower(game,Pollen.Strain.SLOW,Vector3(0,0,1.5),2)
	var escort:=Flora.fighter(game,Vector3(1.4,0,0),3)
	if not require(move==0 and recover==1 and slow==2 and escort==3,"three exact stable strains and marked fighter enter existing roster"):return
	actor.pos=Vector3(1.5,0,1.8)
	if game.enemy_framework!=null:game.enemy_framework.invalidate()
	if not require(game.prepare_resumed_enemy_framework(),"native support executor prepares ordinary roster"):return
	Roll.step(game)
	var fighter:Dictionary=game.encounter.scout(escort)
	var flower:Dictionary=game.encounter.scout(slow)
	var hp:=Vitals.current_hp(actor)
	var initial_pos:Vector3=flower.pos
	if not require(Fields.active_strains(game).size()==3 and is_equal_approx(Fields.mobility(game,0,fighter.pos),Catalog.HASTE_SPEED_SCALE) and is_equal_approx(Fields.recovery(game,0,fighter.pos),Pollen.RECOVERY_SCALE),"live independent movement and recovery fields overlap"):return
	if not require(is_equal_approx(Fields.player_scale(game,actor),.6) and actor[Conditions.STATE].movement_scale(Clock.now())==1.0,"a real player is slowed by the field, not fake damage or a lingering status timer"):return
	var start:Vector3=actor.pos
	game.move_player(1,Vector2.RIGHT,.05)
	var inside:float=actor.pos.distance_to(start)
	actor.pos=Vector3(8,0,0)
	start=actor.pos;game.move_player(1,Vector2.RIGHT,.05)
	if not require(is_equal_approx(inside/actor.pos.distance_to(start),.6) and Vitals.current_hp(actor)==hp,"actual walking uses exact field-local speed and leaves HP unchanged"):return
	actor.pos=Vector3(1.5,0,1.8)
	var codes:PackedInt32Array=game.encounter.scout_codes(Clock.now(),Fields.active_strains(game))
	if not require(Catalog.decode(codes[slow]).kind==Flora.KIND and ((codes[slow]&Catalog.BOTANICAL_POLLEN_MASK)>>Catalog.BOTANICAL_POLLEN_SHIFT)==3 and (codes[slow]&Catalog.BOTANICAL_POLLEN_ACTIVE)!=0 and game.attack_hints_snapshot().filter(func(h):return h.role=="pollen_field").size()==3,"wire payload preserves kind, strain and actual painted field membership"):return
	var status=preload("res://combat_status.gd")
	status.sync(game,Clock.now())
	if not require(game.get_meta("status_feedback",{}).values().any(func(item):return item.kind=="pollen_slow" and item.owner==1 and not item.enemy),"status feedback represents actual membership rather than a separate effect"):return
	Terrain.add_wall(game.battlefield,Rect2(.55,1.45,.5,.75))
	if not require(Fields.active_strains(game).has(slow) and Fields.player_scale(game,actor)==1.0,"occlusion blocks a recipient within the radius of a still-active field"):return
	Terrain.walls(game.battlefield,[])
	var saved:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate()
	fighter=game.encounter.scout(escort);flower=game.encounter.scout(slow)
	var token:int=game.encounter.token(slow)
	if not require(game.enemy_framework.prepare() and Fields.strain(flower)==Pollen.Strain.SLOW and Fields.active_strains(game).size()==3,"reconstruction derives field from restored roster rather than replaying timers"):return
	flower.framework_support_strain=9;game.enemy_framework.invalidate()
	if not require(not game.enemy_framework.prepare(),"invalid persisted strain is refused without legacy fallback"):return
	flower.framework_support_strain=Pollen.Strain.SLOW;game.enemy_framework.invalidate()
	if not require(game.enemy_framework.prepare(),"valid strain reconstructs after rejection"):return
	# Keep escort within the recovery field through the real attack lock.
	actor.pos=Vector3(2.5,0,0)
	if not require(Roll.lock(game,escort),"actual ordinary escort attack locks while field remains active"):return
	var remaining:int=int(fighter.windup)-Clock.now()
	var expected:int=game.Director.windup(game,int(Catalog.get_kind(0).windup))
	if not require(remaining>=expected-20,"support shorter recovery does not shorten warning"):return
	actor.pos=Vector3(3,0,3)
	Roll.advance(game,int(fighter.windup))
	var motion:=Roll.motion(fighter)
	var brake:=MobClock.from_ms(roundi(game.Director.recovery(game,1550)*Pollen.RECOVERY_SCALE))
	if not require(not motion.is_empty() and motion.brake_ticks==brake and fighter.framework_motion_committed,"real release captures the reduced recovery once"):return
	if not require(flower.pos.is_equal_approx(initial_pos) and not flower.has("attack") and not flower.has("framework_mana"),"planted support holds its position and never uses the obsolete chant"):return
	# Move every real escort well outside the last field and remove the
	# committed motion receipt first by letting it finish ordinarily.
	for _i in 180:Roll.step(game)
	game.encounter.despawn(escort)
	Roll.step(game)
	if not require(Fields.active_strains(game).is_empty() and Fields.player_scale(game,actor)==1.0,"no living escort removes all fields and recipient effects immediately"):return
	status.sync(game,Clock.now())
	if not require(not game.get_meta("status_feedback",{}).values().any(func(item):return item.kind in ["pollen_slow","pollen_movement","pollen_recovery"]),"leaving the field removes its presentation status"):return
	escort=Flora.fighter(game,Vector3(8,0,0),3)
	actor.pos=Vector3(-9,0,0)
	var before:Vector3=flower.pos
	for _i in 24:Roll.step(game)
	if not require(flower.pos.distance_to(Vector3(8,0,0))<before.distance_to(Vector3(8,0,0)),"unplanted flower travels toward real living escort"):return
	var at:Vector3=flower.pos
	preload("res://outgoing_hits.gd").hit_world(game,1,slow,at,{"damage":1000.0,"knockback":0.0},Clock.now())
	var kills:int=game.encounter_kill_records.filter(func(row):return row.kind==Flora.KIND).size()
	game.record_enemy_death(slow,at,at,token)
	require(game.encounter.hp(slow)==0 and kills==1 and game.encounter_kill_records.filter(func(row):return row.kind==Flora.KIND).size()==1,"stable trophy identity and single confirmed death")
