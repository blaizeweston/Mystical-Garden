extends SceneTree
## Independent ordinary peers. The host steps the real fight while guests
## inspect received state; one guest disconnects before Root Cage closes.
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Hazards=preload("res://orchard_hazards.gd")
const Lair=preload("res://boss_lair_fights.gd")
const Clock=preload("res://combat_clock.gd")
const Session=preload("res://network_session.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var game:Node
var role:String
var base:String
var count:int
var guests:Array[String]=[]
var failed:=false

func _initialize()->void:call_deferred("run")
func run()->void:
	await execute(2,"orchard_coop")
	if not failed:print("PASS: Orchard two-player ",role," synchronized phases, real dodge, parked rejoin, wall and reward")
	quit(1 if failed else 0)

func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Orchard network ",role,": ",detail)
	else:print("PASS ",detail)
	return ok

func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE);file.store_var(value)
func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()
func all_marked(key:String,absent:=false)->bool:
	for name in guests:
		if absent and name==guests[0]:continue
		if not marked(key+"-"+name):return false
	return true
func until(predicate:Callable,publish:=true)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if publish and role=="host" and is_instance_valid(game) and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()
func hints()->Array:return game.players[game.local_player_id()].get("attack_hints",[])
func peer_of(name:String)->int:
	for peer in game.players:
		if str(game.players[peer].character.name)=="Orchard "+name:return peer
	return 0

func execute(expected:int,fixture:String)->void:
	if not Case.isolated(fixture):require(false,"disposable validation profile required");return
	count=expected;guests.assign(["guest"] if count==2 else ["1","2","3"])
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/orchard-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":
		await host_run();Clock.end_stepped()
	elif role=="overflow":await overflow_run()
	else:await guest_run()
	if is_instance_valid(game):game.session_world.offline();game.free()

func overflow_run()->void:
	if not require(await until(func():return marked("full")),"ordinary four seats registered"):return
	if not require(game.session_world.join()==OK,"fifth connection attempts admission"):return
	if not require(await until(func():return game.network_session.role()!="Connecting"),"capacity response"):return
	require(game.network_session.role()=="Solo","fifth client cannot enter");mark("overflow")

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host listening"):return
	if not require(await until(func():return game.players.size()==count and game.players.values().all(func(p):return Session.ready_for(p))),"registered real guest characters"):return
	if count==4:
		mark("full")
		if not require(await until(func():return marked("overflow")) and game.players.size()==4,"fifth refusal leaves party intact"):return
	game.set_physics_process(false);Clock.begin_stepped(30000)
	if not require(Case.start(game),"ordinary boss generation and preserved Orchard identity"):return
	var primary:int=peer_of(guests[0]);var guest:Dictionary=game.players[primary];var own:Dictionary=game.players[1]
	var original_identity:String=Session.identity_for(guest)
	if count==2:
		own.pos=Case.at_range(game,game.tactics.position,12.0)
		guest.pos=Case.at_range(game,game.tactics.position,3.0)
		if not require(own.pos.is_finite() and guest.pos.is_finite(),"legal private discovery viewpoints"):return
		mark("journal")
		if not require(await until(func():return all_marked("journal")),"guest discovers the boss through the live snapshot"):return
		if not require(game.local_character.bestiary_seen.is_empty(),"guest sight does not reveal the boss for the distant host"):return
	# A legal Ranger loadout assembled for this fixture before observing
	# combat. Its accepted ranged attack uses the usual weapon queue.
	guest.frame=2;guest.weapon_kind=0;guest.weapon=0
	var max_hp:int=game.encounter_health()
	for peer in game.players:game.players[peer].pos=Case.at_range(game,game.tactics.position,3.7,Vector3.FORWARD)
	if not require(Case.lock(game,"orchard_spin",100),"normal opening circular spin"):return
	var plan:Dictionary=game.tactics.memory.lair_plan
	var axis:=Lair.direction(plan.from,plan.face)
	var hp:Dictionary={}
	for peer in game.players:
		var actor:Dictionary=game.players[peer];Case.reset_hp(actor)
		var angle:float=.16*float(Session.slot_for(actor))
		actor.pos=plan.from+axis.rotated(Vector3.UP,angle)*3.6
		if peer==1:actor.pos=plan.from-axis*5.0
	mark("sweep",{"origin":plan.from,"radius":plan.radius,"span":plan.span})
	if not require(await until(func():return all_marked("sweep")),"every guest sees matching sweep geometry and grove rig"):return
	Case.advance(game,game.tactics.strike_at)
	for name in guests:
		hp[name]=Case.hp(game.players[peer_of(name)])
		if not require(hp[name]<100,"ordinary spin hits every guest inside its circle"):return
	if not require(Case.hp(own)==100,"opposite outside player avoids the sweep"):return
	mark("sweep-hit",hp)
	if not require(await until(func():return all_marked("hit")),"each client receives authoritative HP"):return
	# Start a real opening wave. The first guest sends an actual dodge RPC.
	for peer in game.players:Case.reset_hp(game.players[peer]);game.players[peer].pos=Case.at_range(game,game.tactics.position,6.0,Vector3.FORWARD)
	if not require(Case.lock(game,"orchard_slam"),"normal opening wave windup"):return
	var start:int=game.tactics.strike_at;var origin:Vector3=game.tactics.memory.lair_plan.origin
	guest.pos=Case.at_range(game,origin,6.0,Vector3.FORWARD);Case.reset_hp(guest)
	Case.advance(game,start+350)
	var wave:=Case.wave(game,"heavy")
	if not require(not wave.is_empty(),"active sampled crest"):return
	mark("dodge",{"origin":origin,"front":wave.wave.front,"position":guest.pos})
	if not require(await until(func():return Vector3(guest.pos).distance_to(origin)<float(wave.wave.front) and all_marked("wave")),"first guest RPC crosses behind published crest"):return
	Case.advance(game,start+Rules.HEAVY_WAVE.duration+60)
	if not require(Case.hp(guest)==100,"timed remote dodge preserves HP"):return
	mark("dodge-hit",Case.hp(guest))
	if not require(await until(func():return marked("dodge-ok")),"dodge HP projected on guest"):return
	# Advance by accepted contacts into the middle sequence. The warning
	# and aftermath are inspected by every independent receiver.
	for actor in game.players.values():Case.reset_hp(actor)
	if not require(Case.hit_to(game,1,floori(float(max_hp)*.63)),"actual HP threshold"):return
	for peer in game.players:game.players[peer].pos=Case.at_range(game,game.tactics.position,7.5,Vector3.FORWARD.rotated(Vector3.UP,float(Session.slot_for(game.players[peer]))*.6))
	if not require(Case.lock(game,"orchard_slam",4000) and game.tactics.boss_phase==1,"middle phase sequence admitted"):return
	Case.advance(game,game.tactics.strike_at)
	var first:=Case.wave(game,"small")
	if not require(not first.is_empty(),"smaller wave records exist"):return
	start=int(first.activate);origin=first.point
	mark("sequence")
	if not require(await until(func():return all_marked("sequence")),"active and future wave hints synchronize"):return
	for peer in game.players:game.players[peer].pos=Case.at_range(game,origin,8.0,Vector3.RIGHT.rotated(Vector3.UP,float(Session.slot_for(game.players[peer]))*1.4))
	Case.advance(game,start+Rules.SMALL_DELAYS_MS[1]+40)
	if not require(not Case.rockfall(game).is_empty(),"independent delayed rockfall admitted during small wave sequence"):return
	mark("rocks",Case.rockfall(game).map(func(entry):return Fight.point(entry.point)))
	if not require(await until(func():return all_marked("rocks")),"every guest sees actual rock flight and landing marks"):return
	# Move away from landing marks (fixture-controlled inputs). The final
	# heavy wave and aftermath remain genuine host resolution.
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		actor.pos=Vector3(actor.pos).move_toward(origin,3.4);Case.reset_hp(actor)
	Case.advance(game,start+Rules.FINISHER_DELAY_MS+Rules.HEAVY_WAVE.duration+50)
	for actor in game.players.values():Case.reset_hp(actor)
	if not require(Case.hit_to(game,1,floori(float(max_hp)*.29)),"actual final HP threshold"):return
	# Park at the former perimeter before the terrain changes. The remaining
	# participants continue the ordinary encounter while the client is absent.
	guest.pos=Vector3(0,0,-21);guest.carried_parts[game.Parts.monster_part(0)]=2
	for peer in game.players:
		if peer==primary:continue
		var slot:int=Session.slot_for(game.players[peer])
		game.players[peer].pos=Vector3(20.0,0,0).rotated(Vector3.UP,slot*TAU/4.0)
	mark("park")
	if not require(await until(func():return not game.players.has(primary) and game.parked_explorers.has(original_identity)),"guest parks their actual expedition seat at old boundary"):return
	if not require(Case.lock(game,"orchard_cage_rise",12000),"boss returns to center and commits cage while guest absent"):return
	mark("cage-preview")
	if not require(await until(func():return all_marked("cage-preview",true)),"remaining clients see future ring before actual collision"):return
	# Host walks inward. Other connected players stay at the old sides and
	# receive the moving wall's displacement without making an input.
	var inward:Vector3=Rules.inside_final(own.pos,2.0)
	if not require(Case.walk(game,1,inward,game.tactics.strike_at),"warning leaves a real reachable path across the future boundary"):return
	Case.advance(game,game.tactics.strike_at-600)
	var moving:float=game.battlefield.orchard_cage_radius
	if not require(moving>Rules.CAGE_RADIUS and moving<18.0 and game.players.values().all(func(actor):return game.battlefield.clamp_orchard_cage(actor.pos).distance_to(actor.pos)<.002 and Case.hp(actor)==100),"host moves connected stationary guests ahead of the closing root wall without damage"):return
	mark("cage-moving",moving)
	if count==4:
		if not require(await until(func():return game.players.size()==count and not game.parked_explorers.has(original_identity) and all_marked("cage-moving")),"all guests receive matching wall radius, including rejoin during the contraction"):return
		primary=peer_of(guests[0]);guest=game.players[primary]
		if not require(game.battlefield.clamp_orchard_cage(guest.pos).distance_to(guest.pos)<.002 and Vector3(guest.pos).length()<20.0,"parked perimeter guest safely admitted before closure"):return
	Case.advance(game,game.tactics.strike_at)
	if not require(game.tactics.boss_phase==Rules.CAGED_PHASE and game.tactics.position==Vector3.ZERO and game.players.values().all(func(actor):return not game.battlefield.occupied(actor.pos,.34)) and Case.wall_slots(game).size()==count+2,"actual smaller arena, legal party placement and captured tendril budget"):return
	mark("cage-closed",{"count":count+2,"seed":game.participation.seed()})
	if not require(await until(func():return game.players.size()==count and not game.parked_explorers.has(original_identity) and all_marked("cage")),"disconnected guest rejoins same cage and all peers agree"):return
	primary=peer_of(guests[0]);guest=game.players[primary]
	if not require(Session.identity_for(guest)==original_identity and not game.battlefield.occupied(guest.pos,.34) and int(guest.carried_parts[game.Parts.monster_part(0)])==2 and int(guest.frame)==2,"rebind preserves inventory and build, safely inside shrunken terrain"):return
	var wall_slot:int=Case.wall_slots(game)[0]
	var at:Vector3=game.encounter.position(wall_slot);var token:int=game.encounter.token(wall_slot)
	own.pos=at.move_toward(Vector3.ZERO,2.5)
	if not require(Case.strike(game,1,wall_slot),"ordinary melee damages actual cage actor"):return
	var drops:int=game.wild_item_drops.size()
	Outgoing.hit_world(game,1,wall_slot,own.pos,{"affinity_hp":game.encounter.hp(wall_slot),"damage":0.0,"knockback":6.0},Clock.now(),token)
	if not require(not game.encounter.alive(wall_slot) and game.wild_item_drops.size()==drops and game.tactics.position==Vector3.ZERO,"destroyed tendril is permanent and no extra personal reward"):return
	mark("wall-dead",wall_slot)
	if not require(await until(func():return all_marked("wall-dead")),"clients remove defeated lash without altering permanent ring"):return
	# Range gives a slam, then a locked sector. Keep every guest in the
	# lane and move the host out after all receivers see the same aim.
	for actor in game.players.values():actor.pos=Vector3(5.65,0,-.75);Case.reset_hp(actor)
	if not require(Case.lock(game,"orchard_slam"),"first ranged choice is still the heavy sequence"):return
	Case.advance(game,game.tactics.strike_at+Rules.FINISHER_DELAY_MS+Rules.HEAVY_WAVE.duration+60)
	for actor in game.players.values():Case.reset_hp(actor)
	if not require(Case.lock(game,Rules.FURROW,1140),"shared ranged follow-up is the new furrow sector"):return
	mark("fan",Fight.point(game.tactics.memory.lair_plan.to))
	if not require(await until(func():return all_marked("fan")),"all guests receive the same locked fan before contact"):return
	own.pos=Vector3(0,0,-5)
	Case.advance(game,game.tactics.strike_at+60)
	if not require(Case.hp(own)==100 and guests.all(func(name):return Case.hp(game.players[peer_of(name)])<100),"only guests in the committed sector are hit"):return
	mark("fan-hit")
	if not require(await until(func():return all_marked("fan-hit")),"clients receive the same impact and recovery"):return
	# Real ranged contact with the Ranger's usual bow queue, then actual
	# boss defeat. Test-only threshold narrowing skips a prolonged DPS run.
	guest.pos=Vector3(0,0,6.5);Case.reset_hp(guest)
	if not require(Case.strike(game,primary,-1),"normal guest Ranger projectile reaches anchored body"):return
	for peer in game.players:game.players[peer].pos=Vector3(0,0,-4.0).rotated(Vector3.UP,float(Session.slot_for(game.players[peer]))*.7);Case.reset_hp(game.players[peer])
	if not require(Case.hit_to(game,1,6),"final victory contact prepared without direct defeat mutation"):return
	var catalog:Dictionary=game.Enemies.get_kind(20);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Case.strike(game,1,-1);catalog.trophy_chance=chance
	if not require(won and game.encounter.cleared() and game.tactics.boss_phase==Rules.RELEASED_PHASE,"confirmed ordinary boss victory retires all remaining threats and cage"):return
	game.flush_kill_rewards()
	mark("victory")
	if not require(await until(func():return all_marked("reward")),"every guest receives their private Orchard trophy and mystery seed"):return
	mark("done")
	# The acceptance here is the live fight and parked rejoin. Stagger the
	# independent processes' final shutdown to avoid racing simultaneous
	# transport teardown with the host's last status publication.
	for name in guests:
		var exiting:int=peer_of(name)
		mark("leave-"+name)
		if not require(await until(func():return not game.players.has(exiting),false),"guest "+name+" disconnects normally"):return
	if not require(game.players.size()==1,"all guests disconnect normally"):return
	game.session_world.leave("Orchard test complete")

func guest_run()->void:
	game.guest_character.data.name="Orchard "+role;game.guest_character.save_profile()
	if not require(game.session_world.join()==OK,"ordinary guest connects"):return
	if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()),"guest registered"):return
	var identity:String=game.guest_character.identity
	if count==2:
		if not require(await until(func():return marked("journal") and game.guest_character.bestiary_seen.has("orchard")),"local sight records the catalog boss on the guest"):return
		if not require(game.local_character.bestiary_seen.is_empty(),"guest journal leaves the solo profile alone"):return
		mark("journal-"+role)
	if not require(await until(func():return marked("sweep") and game.tactics.boss_kind==20 and game.stage.foe_model.get("orchard_presentation",false) and game.stage.terrain.has_node("TornOrchard/TornEarth") and hints().any(func(h):return h.role=="orchard_sweep" and is_equal_approx(float(h.span),float(read("sweep").span)))),"received actual wide sweep, prototype model and seeded orchard environment"):return
	mark("sweep-"+role)
	if not require(await until(func():return marked("sweep-hit") and Case.hp(game.players[game.local_player_id()])==int(read("sweep-hit")[role])),"actual guest sweep HP matches authority"):return
	mark("hit-"+role)
	if not require(await until(func():return marked("dodge") and hints().any(func(h):return h.role=="orchard_wave" and is_equal_approx(float(h.radius),float(read("dodge").front)))),"received actual front distance"):return
	if role==guests[0]:
		var direction:Vector3=read("dodge").origin-read("dodge").position
		game.request_dodge.rpc_id(1,Case.world_input(direction))
	mark("wave-"+role)
	if role==guests[0]:
		if not require(await until(func():return marked("dodge-hit") and Case.hp(game.players[game.local_player_id()])==int(read("dodge-hit"))),"remote dodge resulted in no wave HP loss"):return
		mark("dodge-ok")
	if not require(await until(func():return marked("sequence") and game.tactics.boss_phase==1 and hints().any(func(h):return h.role=="orchard_wave_pending" and h.profile=="finisher") and hints().any(func(h):return h.role=="orchard_wave" and h.profile=="small")),"middle smaller wave plus delayed finisher visible"):return
	mark("sequence-"+role)
	if not require(await until(func():return marked("rocks") and hints().any(func(h):return h.role=="orchard_rockfall" and read("rocks").has(h.to))),"rock flight and actual fixed landing arrive"):return
	mark("rocks-"+role)
	if role==guests[0]:
		if not require(await until(func():return marked("park") and game.players[game.local_player_id()].pos.length()>20.0),"old perimeter guest position received before park"):return
		game.session_world.leave("Practice reconnect fixture")
		if not require(await until(func():return marked("cage-moving" if count==4 else "cage-closed")),"party continued while this client was absent"):return
		if not require(game.session_world.join()==OK,"same character attempts ordinary rejoin"):return
		if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()) and game.guest_character.identity==identity,"same persistent guest reconnects"):return
		if count==2:
			var restored := preload("res://character_profile.gd").new()
			restored.path = game.guest_character.path
			if not require(restored.load_profile()==OK and restored.bestiary_seen.has("orchard"),"departure and rejoin retain the guest discovery"):return
	else:
		if not require(await until(func():return marked("cage-preview") and game.stage.visual_field.boss_phase==1 and hints().any(func(h):return h.role=="orchard_cage_rise" and h.radius==Rules.CAGE_RADIUS)),"old arena plus future root-cage warning synchronize"):return
		mark("cage-preview-"+role)
	if count==4:
		if not require(await until(func():return marked("cage-moving") and game.stage.visual_field.boss_phase==1 and is_equal_approx(game.stage.visual_field.orchard_cage_radius,float(read("cage-moving"))) and game.stage.terrain.has_node("TornOrchard/EmergingRoots") and is_equal_approx(float(game.stage.terrain.get_node("TornOrchard/EmergingRoots").get_meta("radius")),float(read("cage-moving"))) and game.stage.visual_field.clamp_orchard_cage(game.players[game.local_player_id()].pos).distance_to(game.players[game.local_player_id()].pos)<.004),"received actual shrinking radius, visible wood and legal guest projection"):return
		var field:RefCounted=game.stage.visual_field;var at:Vector3=game.players[game.local_player_id()].pos
		if not require(field.clamp_orchard_cage(field.dash(at,at.normalized()*24.0)).is_equal_approx(field.dash(at,at.normalized()*24.0)),"guest movement prediction cannot pass the published front"):return
		mark("cage-moving-"+role)
	if not require(await until(func():return marked("cage-closed") and game.stage.visual_field.boss_phase==Rules.CAGED_PHASE and game.tactics.boss_phase==Rules.CAGED_PHASE and game.stage.terrain.has_node("OrchardRootCage") and game.stage.terrain.has_node("TornOrchard/OldPerimeter") and not game.stage.terrain.has_node("TornOrchard/EmergingRoots") and game.stage.terrain.get_node("OrchardRootCage").get_meta("rim")==game.stage.visual_field.generated.layout.boundary.playable.outline and not game.stage.visual_field.occupied(game.players[game.local_player_id()].pos,.34) and game.stage.scout_models.filter(func(actor):return actor.get("orchard_presentation",false)).size()==int(read("cage-closed").count)),"same closed terrain, old orchard exterior and targetable wall models after transition/rejoin"):return
	mark("cage-"+role)
	if not require(await until(func():return marked("wall-dead") and game.enemy_health(int(read("wall-dead")))==0 and not game.stage.support_models[int(read("wall-dead"))].visible and game.stage.terrain.has_node("OrchardRootCage")),"wall enemy disappears while ring persists"):return
	mark("wall-dead-"+role)
	if not require(await until(func():return marked("fan") and hints().any(func(h):return h.role==Rules.FURROW and h.to==read("fan") and h.radius==Rules.FURROW_RADIUS and is_equal_approx(h.span,Rules.FURROW_SPAN) and not h.has("elapsed"))),"same furrow fan sector and direction"):return
	mark("fan-"+role)
	if not require(await until(func():return marked("fan-hit") and Case.hp(game.players[game.local_player_id()])<100 and hints().any(func(h):return h.role==Rules.FURROW and h.to==read("fan") and h.has("elapsed"))),"same furrow damage and recovery"):return
	mark("fan-hit-"+role)
	if not require(await until(func():return marked("victory") and game.tactics.boss_phase==Rules.RELEASED_PHASE and game.stage.visual_field.boss_phase==Rules.RELEASED_PHASE and game.stage.terrain.has_node("TornOrchard/TornEarth") and not game.stage.terrain.has_node("OrchardRootCage") and not game.stage.terrain.has_node("TornOrchard/EmergingRoots") and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item=="boss_mystery_seed") and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(20)))),"private boss seed and catalog trophy survive real fight; old orchard visibly reopens"):return
	mark("reward-"+role)
	if not require(await until(func():return marked("done") and marked("leave-"+role)),"host verified party victory and confirms departure"):return
	game.session_world.leave("Orchard test complete")
