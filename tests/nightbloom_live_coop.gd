extends SceneTree
## Independent ordinary host/guest play of the actual paired Nightbloom.
const Case=preload("res://tests/support/expedition_case.gd")
const Flower=preload("res://tests/support/nightbloom_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
var game:Node
var role:String
var base:String
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,message:String)->bool:
	if not ok:failed=true;printerr("FAIL paired Nightbloom ",role,": ",message)
	return ok

func mark(key:String,value:Variant=true)->void:
	var file:=FileAccess.open(base+key,FileAccess.WRITE)
	file.store_var(value)

func marked(key:String)->bool:return FileAccess.file_exists(base+key)
func read(key:String)->Variant:return FileAccess.open(base+key,FileAccess.READ).get_var()

func until(predicate:Callable)->bool:
	var deadline:=Time.get_ticks_msec()+20000
	while not predicate.call() and Time.get_ticks_msec()<deadline:
		if role=="host" and not game.is_physics_processing():game.send_expedition_state(0,true)
		await create_timer(.05).timeout
	return predicate.call()

func run()->void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="nightbloom_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0]
	base="user://release-fixtures/nightbloom-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":
		await host_run()
		Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Nightbloom ordinary pair ",role," two live warnings, authoritative delayed impacts, model and health agreement")
	quit(1 if failed else 0)

func host_run()->void:
	if not require(game.session_world.host()==OK,"host ordinary session"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true)
		p[Life.STATE]=p[Life.STATE].clear_inactive()
		p[Vitals.STATE]=p[Vitals.STATE].with_hp(100)
		p[Conditions.STATE]=p[Conditions.STATE].clear_grace()
	var host:Dictionary=game.players[1]
	var guest_peer:int=game.players.keys().filter(func(peer):return peer!=1)[0]
	var guest:Dictionary=game.players[guest_peer]
	Clock.begin_stepped(20000)
	var slot:=Flower.generate(game,host)
	if not require(slot>=0,"actual ordinary roster selects the completed kit"):return
	# The normal composition/roster path has already run. Use a controlled
	# open surface for exact multi-person overlapping hit and evade samples.
	preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO
	host.pos=Vector3(0,0,4);guest.pos=Vector3(0,0,4)
	if not require(Flower.lock(game,slot,Flower.FIRST),"first shared scripted warning"):return
	var first:Vector3=scout.attack.patches[0]
	var other:=Flower.position_at(game,scout.pos,first)
	if not require(other.is_finite() and scout.framework_sequence==0,"first phase and distinct evade mark"):return
	guest.pos=first;host.pos=other
	mark("warning1",{"slot":slot,"point":first})
	if not require(await until(func():return marked("seen1")),"guest sees first warning and model"):return
	Flower.advance(game,int(scout.windup))
	var hazard:=Flower.impact(game,slot)
	if not require(not hazard.is_empty() and scout.framework_sequence==1,"first accepted release advances phase once"):return
	mark("flight1",hazard.lob_flight.from)
	if not require(await until(func():return marked("flight-seen1")),"guest sees actual first flight"):return
	Flower.advance(game,int(hazard.activate)-20)
	if not require(Vitals.current_hp(host)==100 and Vitals.current_hp(guest)==100,"neither player damaged during flight"):return
	Flower.advance(game,int(hazard.activate))
	if not require(Vitals.current_hp(host)==100 and Vitals.current_hp(guest)<100,"only first marked guest takes actual damage"):return
	mark("health1",Vitals.current_hp(guest))
	if not require(await until(func():return marked("health-seen1")),"guest reconciles first applied damage"):return
	other=Flower.position_at(game,scout.pos,first)
	if not require(other.is_finite(),"fresh second target mark"):return
	host.pos=other;guest.pos=other
	if not require(Flower.lock(game,slot,Flower.SECOND),"second gated shared warning"):return
	var second:Vector3=scout.attack.patches[0]
	if not require(second.distance_to(first)>2.0 and scout.framework_sequence==1,"independent second aim, not first mark replay"):return
	mark("warning2",{"slot":slot,"point":second})
	if not require(await until(func():return marked("seen2")),"guest sees separately warned second mark"):return
	guest.pos=first;host.pos=second
	Flower.advance(game,int(scout.windup))
	hazard=Flower.impact(game,slot)
	if not require(not hazard.is_empty() and scout.framework_sequence==0,"second launch closes the pair"):return
	mark("flight2",hazard.lob_flight.from)
	if not require(await until(func():return marked("flight-seen2")),"guest sees actual second flight"):return
	var guest_hp:float=Vitals.current_hp(guest)
	Flower.advance(game,int(hazard.activate))
	if not require(Vitals.current_hp(host)<100 and Vitals.current_hp(guest)==guest_hp and Flower.impact(game,slot).is_empty(),"second hits host only, guest evades, impact consumed once"):return
	mark("health2",guest_hp)
	if not require(await until(func():return marked("health-seen2")),"guest reconciles unchanged health after evade"):return
	mark("done")

func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary guest join"):return
	for beat in [1,2]:
		var warning:="warning%d"%beat
		if not require(await until(func():return marked(warning) and game.guest_replication.has_details()),"host publishes warning %d"%beat):return
		var expected:Dictionary=read(warning)
		var slot:int=expected.slot
		var cue:="Spore lob" if beat==1 else "Spore lob II"
		if not require(await until(func():return matching("artillery",expected.point,cue)),"exact warning cue and geometry %d"%beat):return
		if not require(await until(func():return (game.guest_replication.campaign_word(19+slot)&game.Enemies.BOTANICAL_PRESENTATION)!=0 and game.stage.scout_models[slot].get("botanical",false)),"actual botanical model on guest"):return
		if not require(await until(func():
			var rig:Node=game.stage.scout_models[slot].model.get_node_or_null("NightbloomPresentation")
			return is_instance_valid(rig) and rig.selected_side==beat-1 and rig.orbs[2].visible),"guest renders the same selected vine and remaining orbit %d"%beat):return
		mark("seen%d"%beat)
		if not require(await until(func():return marked("flight%d"%beat) and matching("hazard",expected.point,"")),"exact actual delayed landing %d"%beat):return
		var released:Vector3=read("flight%d"%beat)
		if not require(await until(func():return game.guest_replication.details().get("attack_hints",[]).any(func(h):
			return h.get("hazard_kind","")=="nightbloom_lob" and int(h.get("lob_side",-1))==beat-1 and Vector3(h.from[0],h.from[1],h.from[2]).distance_to(released)<.002)),"guest receives exact accepted vine-tip origin %d"%beat):return
		mark("flight-seen%d"%beat)
		var health_key:="health%d"%beat
		var peer:=game.multiplayer.get_unique_id()
		if not require(await until(func():return marked(health_key) and game.players.has(peer) and is_equal_approx(Vitals.current_hp(game.players[peer]),float(read(health_key)))),"authoritative health %d"%beat):return
		mark("health-seen%d"%beat)
	require(await until(func():return marked("done")),"host completes the actual pair")

func matching(role_name:String,point:Vector3,cue:String)->bool:
	return game.guest_replication.details().get("attack_hints",[]).any(func(h):
		return h.role==role_name and (cue.is_empty() or h.get("cue","")==cue) and Vector3(float(h.to[0]),0,float(h.to[2])).is_equal_approx(point) and is_equal_approx(float(h.radius),1.45))
