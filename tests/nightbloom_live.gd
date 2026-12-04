extends SceneTree
## A normally generated Nightbloom executes the whole base pair. Verify the
## host's real phase, geometry, arrivals, token and legacy reward identity.
const Case=preload("res://tests/support/expedition_case.gd")
const Flower=preload("res://tests/support/nightbloom_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
var failed:=false

func _initialize()->void:call_deferred("run")

func require(ok:bool,message:String)->bool:
	if not ok:failed=true;printerr("FAIL ordinary Nightbloom: ",message)
	return ok

func run()->void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="nightbloom_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/nightbloom-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(20000)
	var player:Dictionary=game.players[1]
	Case.set_membership(game,player,true)
	player[Vitals.STATE]=player[Vitals.STATE].with_hp(100)
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	var slot:=Flower.generate(game,player)
	if require(slot>=0,"ordinary generated terrain selects stable Nightbloom"):exercise(game,player,slot)
	Clock.end_stepped()
	game.free()
	if not failed:print("PASS: ordinary Nightbloom sequence, independent warnings, first impact, phase rebuild, second evade, and stable defeat reward")
	quit(1 if failed else 0)

func exercise(game:Node,player:Dictionary,slot:int)->void:
	var scout:Dictionary=game.encounter.scout(slot)
	if not require(scout.get(Framework.MARKER,"")==Framework.KIT and scout.framework_sequence==0,"real normal base marker"):return
	if not require(Flower.lock(game,slot,Flower.FIRST),"shared scripted first actual lob"):return
	var point:Vector3=scout.attack.patches[0]
	var first_due:int=scout.windup
	var token:int=game.encounter.token(slot)
	var hp:float=Vitals.current_hp(player)
	if not require(scout.framework_sequence==0 and game.enemy_hazards.is_empty(),"wind-up is an unconsumed first phase"):return
	Flower.advance(game,first_due)
	var first:=Flower.impact(game,slot)
	if not require(not first.is_empty() and scout.framework_sequence==1 and first.point==point and int(first.source_commitment.token)==token,"one accepted first launch and the next beat"):return
	player.pos=point
	# The 60 Hz clock steps in whole milliseconds and may cross a 1 ms
	# offset. Stop safely before the due simulation sample.
	Flower.advance(game,int(first.activate)-20)
	if not require(Vitals.current_hp(player)==hp,"no damage until real arrival"):return
	Flower.advance(game,int(first.activate))
	if not require(Vitals.current_hp(player)<hp and Flower.impact(game,slot).is_empty(),"actual first arrival hits and is consumed"):return
	# A real between-beat roster round trip must never reopen the first lob.
	var saved:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(saved);game.enemy_framework.invalidate()
	scout=game.encounter.scout(slot)
	if not require(game.enemy_framework.prepare() and scout.framework_sequence==1,"restores exact next-beat authority"):return
	player.pos=Flower.position_at(game,scout.pos,point)
	if not require(player.pos.is_finite() and Flower.lock(game,slot,Flower.SECOND),"second independently aims at a reachable new mark"):return
	var second_point:Vector3=scout.attack.patches[0]
	if not require(second_point.distance_to(point)>2.0 and scout.framework_sequence==1,"separate warning uses current mark"):return
	player.pos=point
	Flower.advance(game,int(scout.windup))
	var second:=Flower.impact(game,slot)
	if not require(not second.is_empty() and second.point==second_point and scout.framework_sequence==0,"accepted second launch closes sequence"):return
	hp=Vitals.current_hp(player)
	Flower.advance(game,int(second.activate))
	if not require(Vitals.current_hp(player)==hp and Flower.impact(game,slot).is_empty(),"clean evade of second and no duplicate hazard"):return
	var source:Vector3=scout.pos
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,source,{"damage":1000.0,"knockback":0.0},Clock.now())
	var kills:int=game.encounter_kill_records.filter(func(row):return row.kind==Flower.KIND).size()
	game.record_enemy_death(slot,source,source,token)
	require(game.encounter.hp(slot)==0 and kills==1 and game.encounter_kill_records.filter(func(row):return row.kind==Flower.KIND).size()==1,"single actual defeat retains stable reward species through duplicate receipt")
