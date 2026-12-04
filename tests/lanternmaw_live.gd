extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/lanternmaw_world_case.gd")
const Lantern=preload("res://tests/support/lanternmaw_case.gd")
const Lure=preload("res://enemy_lanternmaw.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Lanternmaw: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="lanternmaw_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/lantern-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Cond.STATE]=actor[Cond.STATE].clear_all()
	var found:=World.generate(game,actor)
	if require(not found.is_empty(),"actual generated concealed Lanternmaw and independently generated flora"):exercise(game,actor,found)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Lanternmaw concealment, harvest admission, appendage, independent genuine flora, pull and bite, trophy")
	quit(1 if failed else 0)
func exercise(game:Node,actor:Dictionary,found:Dictionary)->void:
	var slot:int=found.slot;var scout:Dictionary=game.encounter.scout(slot)
	var origin:Vector3=found.origin;var lure:Vector3=found.contact;var before:Vector3=found.harvest_at
	var cargo:Dictionary=actor.carried_items.duplicate(true);var stats:Dictionary=game.expedition_statistics.savepoint()
	var wild_before:Dictionary=game.wild_flora.savepoint()
	if not require(game.prepare_resumed_enemy_framework() and Lure.concealed(scout) and before.distance_to(lure)<=1.55,"valid active concealed body and separate lure"):return
	actor.pos=game.battlefield.entry
	if actor.pos.distance_to(lure)>1.55 and not require(not game.harvest_wild_flora(1,found.identity),"out-of-reach lure request rejected"):return
	actor.pos=before
	Roll.advance(game,Clock.now()+1200)
	if not require(Lure.concealed(scout) and scout.windup==0 and actor.pos==before and scout.pos==origin,"concealed actor does not approach or cast before interaction"):return
	if not require(not game.harvest_wild_flora(1,found.identity+"-stale"),"stale fake identity denied"):return
	var hp:=Vitals.current_hp(actor)
	var expected:Vector3=game.battlefield.dash(before,before.move_toward(origin,Lure.AMBUSH_PULL))
	game.send_action(false)
	if not require(not Lure.concealed(scout) and actor.pos.is_equal_approx(expected) and Vitals.current_hp(actor)==hp and actor.carried_items==cargo and game.wild_flora.savepoint()==wild_before and game.expedition_statistics.savepoint()==stats,"E accepts actual bait and only moves, no cargo, genuine claim or statistics"):return
	if not require(not game.harvest_wild_flora(1,found.identity),"duplicate bait harmless"):return
	actor.pos=before;Roll.step(game);actor.pos=lure
	expected=game.battlefield.dash(lure,lure.move_toward(origin,Lure.TOUCH_PULL))
	Roll.step(game)
	if not require(actor.pos.is_equal_approx(expected) and actor.pos.distance_to(lure)>1.2 and Vitals.current_hp(actor)==hp,"actual touching appendage pulls farther toward mouth, without damage"):return
	var actual_before:Vector3=actor.pos
	Roll.step(game)
	if not require(actor.pos==actual_before,"no repeated pull on the same contact"):return
	actor.pos=found.flora.position
	if not require(game.harvest_wild_flora(1,found.flora.identity) and game.wild_flora_view(1).claimed and actor.carried_items!=cargo,"real specimen remains collectible and is the only seed award"):return
	actor.pos=Lob.at_range(game,origin)
	if not require(Vector3(actor.pos).is_finite() and Wicker.lock(game,slot,"lantern_lure_pull"),"actual scripted exposed pull"):return
	var mark:Vector3=scout.attack.to
	actor.pos=mark;var due:int=scout.windup
	expected=game.battlefield.dash(mark,mark.move_toward(origin,.9))
	Roll.advance(game,due-20)
	if not require(actor.pos==mark and Vitals.current_hp(actor)==hp,"full ordinary pulse warning before displacement"):return
	Roll.advance(game,due)
	if not require(actor.pos.is_equal_approx(expected) and Vitals.current_hp(actor)==hp,"actual independent ordinary pulse"):return
	actor.pos=origin+(mark-origin).normalized()*1.10;actor[Cond.STATE]=actor[Cond.STATE].clear_grace()
	if not require(Wicker.lock(game,slot,"lantern_lure_bite"),"subsequent independent bite warning"):return
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)<hp,"only actual bite deals damage"):return
	var token:int=game.encounter.token(slot)
	Outgoing.hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(r):return r.kind==Lure.KIND).size()==1 and game.lantern_lures_view(1).is_empty(),"stable trophy once and appendage cleanup")
