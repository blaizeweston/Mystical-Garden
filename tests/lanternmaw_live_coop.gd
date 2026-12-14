extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/lanternmaw_world_case.gd")
const Lure=preload("res://enemy_lanternmaw.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Lanternmaw ",role,": ",detail)
	else:print("PASS ",detail)
	return ok
func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE);file.store_var(value)
func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()
func until(predicate:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="lanternmaw_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/lantern-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Lanternmaw ",role," actual bound guest harvest, shared reveal, distinct natural claim and contact pull")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var found:=World.generate(game,own,true,game.multiplayer.poll)
	if not require(not found.is_empty(),"actual generated concealed Lanternmaw and real flora"):return
	var slot:int=found.slot;var scout:Dictionary=game.encounter.scout(slot)
	guest.pos=found.harvest_at;own.pos=game.battlefield.entry
	var cargo:Dictionary=guest.carried_items.duplicate(true);var natural:Dictionary=game.wild_flora.savepoint()
	var stats:Dictionary=game.expedition_statistics.savepoint()
	mark("bait",found)
	if not require(await until(func():return not Lure.concealed(scout)),"actual guest RPC reveals the shared bait"):return
	if not require(guest.pos.distance_to(found.harvest_at)>.65 and Vitals.current_hp(guest)==100 and guest.carried_items==cargo and game.wild_flora.savepoint()==natural and game.expedition_statistics.savepoint()==stats,"guest receives displacement only, not loot or statistics"):return
	own.pos=found.harvest_at
	if not require(not game.harvest_wild_flora(1,found.identity),"competing host cannot claim revealed bait"):return
	mark("revealed",guest.pos)
	if not require(await until(func():return marked("revealed-seen")),"guest confirms shared reveal and exact actual position"):return
	guest.pos=found.harvest_at;Roll.step(game);guest.pos=found.contact
	var before:Vector3=guest.pos
	var expected:Vector3=game.battlefield.dash(before,before.move_toward(found.origin,Lure.TOUCH_PULL))
	Roll.step(game)
	if not require(guest.pos.is_equal_approx(expected) and guest.pos.distance_to(before)>1.2 and Vitals.current_hp(guest)==100,"authoritative actual appendage contact moves only current guest"):return
	mark("contact",guest.pos)
	if not require(await until(func():return marked("contact-seen")),"guest sees exact subsequent pull"):return
	guest.pos=found.flora.position;own.pos=found.flora.position
	mark("natural",found.flora.identity)
	if not require(await until(func():return game.wild_flora_view(1).claimed),"actual independent guest genuine specimen claim"):return
	if not require(guest.carried_items!=cargo and not game.harvest_wild_flora(1,found.flora.identity),"only real flora rewards the successful guest once"):return
	mark("natural-claimed")
	require(await until(func():return marked("natural-seen")),"guest sees actual claimed genuine flora")
func lure(peer:int,identity:String)->Dictionary:
	for v in game.lantern_lures_view(peer):
		if v.identity==identity:return v
	return {}
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():
		if not marked("bait") or not game.guest_replication.has_details():return false
		var expected:Dictionary=read("bait");var view:=lure(peer,expected.identity)
		return not view.is_empty() and view.concealed and Vector3(view.position).is_equal_approx(expected.contact) and Vector3(view.body).is_equal_approx(expected.origin) and game.stage._lantern_visuals.has(expected.identity) and game.stage._lantern_visuals[expected.identity].crop.visible
	),"guest sees actual separate mimic and ordinary botanical body"):return
	var expected:Dictionary=read("bait")
	var parts:Dictionary=game.stage._lantern_visuals[expected.identity]
	var contact:Vector3=game.stage.WILD_OFFSET+expected.contact
	if not require(parts.root.visible and not parts.bulb.visible and (parts.root.position+parts.crop.position).is_equal_approx(contact),"guest sees the crop alone at its harvest point"):return
	game.send_wild_flora_harvest(expected.identity)
	if not require(await until(func():return marked("revealed") and not lure(peer,expected.identity).get("concealed",true) and game.players[peer].pos.is_equal_approx(read("revealed")) and game.stage._lantern_visuals.has(expected.identity) and not game.stage._lantern_visuals[expected.identity].crop.visible),"guest reveal replaces crop with actual appendage"):return
	var exposed:Dictionary=game.stage._lantern_visuals[expected.identity]
	var offset:Vector3=exposed.root.position+exposed.bulb.position-contact
	if not require(exposed.root.visible and exposed.bulb.visible and Vector2(offset.x,offset.z).length()<.001,"guest sees the lamp over the same contact point"):return
	mark("revealed-seen")
	if not require(await until(func():return marked("contact") and game.players[peer].pos.is_equal_approx(read("contact")) and Vitals.current_hp(game.players[peer])==100),"guest receives actual farther contact without damage"):return
	mark("contact-seen")
	if not require(await until(func():return marked("natural") and game.wild_flora_view(peer).get("identity","")==read("natural") and game.players[peer].pos.distance_to(expected.flora.position)<.1),"guest sees independent genuine plant ready"):return
	game.send_wild_flora_harvest(str(read("natural")))
	if not require(await until(func():return marked("natural-claimed") and game.wild_flora_view(peer).claimed),"only real natural claim becomes harvested"):return
	mark("natural-seen")
