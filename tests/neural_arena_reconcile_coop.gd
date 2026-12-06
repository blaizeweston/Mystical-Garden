extends SceneTree
## Independent scripted arena host and guest; no neural policy dependency.
const Isolation=preload("res://tests/support/orchard_case.gd")
const Entry=preload("res://neural_arena/arena_entry.gd")
const Config=preload("res://neural_arena/arena_config.gd")
const Session=preload("res://network_session.gd")
const Participation=preload("res://expedition_participation.gd")
const SaveBatch=preload("res://save_batch.gd")
var world:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->bool:
	if not ok:failed=true;printerr("FAIL arena reconciliation ",role,": ",label)
	else:print("PASS ",label)
	return ok
func mark(label:String)->void:
	var file:=FileAccess.open(base.path_join(label),FileAccess.WRITE);file.store_string("ok")
func marked(label:String)->bool:return FileAccess.file_exists(base.path_join(label))
func until(condition:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not condition.call() and Time.get_ticks_msec()<deadline:await process_frame
	return condition.call()
func guest_peer()->int:
	for peer:int in world.players:
		if peer!=world.HOST and not world.bots.has(peer) and Session.ready_for(world.players[peer],false) and world.participation.contains(peer):return peer
	return 0
func ready_guest()->bool:
	return world.network_session.role()=="Guest" and world.guest_replication.has_details() and Participation.is_wild(world.players.get(world.multiplayer.get_unique_id(),{}))

func run()->void:
	if not Isolation.isolated("neural_arena_reconcile_coop"):
		printerr("FAIL isolated fixture root required");quit(1);return
	var args:=OS.get_cmdline_user_args();role=args[0];base="user://release-fixtures/neural-reconcile-"+args[1]
	DirAccess.make_dir_recursive_absolute(base)
	var config:=Config.new();config.mode=Config.Mode.PLAY;config.brain=Config.SCRIPTED_BRAIN;config.bots=0
	config.enemies={"rootbound":1,"nightbloom":1};config.floor_number=6;config.round_seconds=120;config.auto_restart=false
	config.port=int(OS.get_environment("MYSTICAL_GARDEN_TEST_PORT"))
	config.session=Config.SessionKind.HOST if role=="host" else Config.SessionKind.JOIN
	if role=="guest":
		if not check(await until(func():return marked("listening")),"host listening"):quit(1);return
	world=Entry.launch(self,config,true)
	if role=="host":await host_run()
	else:await guest_run()
	if is_instance_valid(world):
		world.returning_to_title=true;world.session_world.offline();world.queue_free();await process_frame;await process_frame
	if not failed:print("PASS: independent temporary Neural Arena admission, leave and rejoin without persistence")
	quit(1 if failed else 0)

func host_run()->void:
	if not check(world.network_session.role()=="Host" and world.round_running,"arena listening during actual round"):return
	mark("listening")
	if not check(await until(func():return guest_peer()>0 and marked("first-guest")),"first guest accepted into active round"):return
	var peer:=guest_peer()
	if not check(world.players[peer].get("rejoin_digest","").is_empty() and world.parked_explorers.is_empty(),"no persistent expedition ticket admitted"):return
	mark("first-host")
	if not check(await until(func():return marked("left-guest") and guest_peer()==0 and world.players.size()==1),"disconnected guest frees seat"):return
	if not check(world.parked_explorers.is_empty() and world.departure_settlement.is_empty() and SaveBatch.active and not FileAccess.file_exists(world.progress.path),"no parked seat, durable departure, or persisted Garden"):return
	mark("left-host")
	if not check(await until(func():return guest_peer()>0 and marked("second-guest")),"same guest can enter again"):return
	if not check(world.players[guest_peer()].get("rejoin_digest","").is_empty() and world.parked_explorers.is_empty(),"second admission remains temporary"):return
	mark("second-host")
	check(await until(func():return marked("done") and world.players.size()==1),"second guest leaves normally")
	check(world.departure_settlement.is_empty() and world.parked_explorers.is_empty(),"repeated departure leaves no permanent settlement or seat")

func guest_run()->void:
	if not check(await until(ready_guest),"guest receives actual round and character"):return
	if not check(SaveBatch.active and not FileAccess.file_exists(world.guest_character.path),"in-memory guest ticket does not write character"):return
	var identity:String=world.guest_character.identity
	var config:Config=world.config.duplicate_config()
	mark("first-guest")
	if not check(await until(func():return marked("first-host")),"host confirmed first admission"):return
	# Production arena sessions are recreated on entry/relaunch, not
	# restarted on a retired guest world containing replicated actors.
	world.returning_to_title=true;world.session_world.offline();world.queue_free()
	await process_frame;await process_frame
	mark("left-guest")
	if not check(await until(func():return marked("left-host")),"host released seat"):return
	world=Entry.launch(self,config,false)
	world.guest_character.identity=identity
	world.begin_session()
	if not check(world.network_session.role()=="Connecting","same temporary identity opens a fresh arena connection"):return
	if not check(await until(ready_guest) and world.guest_character.identity==identity,"same guest receives fresh active round"):return
	if not check(not FileAccess.file_exists(world.guest_character.path),"rejoin does not write profile"):return
	mark("second-guest")
	if not check(await until(func():return marked("second-host")),"host confirms second admission"):return
	world.session_world.offline();mark("done")
