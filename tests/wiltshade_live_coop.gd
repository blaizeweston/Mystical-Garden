extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/wiltshade_world_case.gd")
const Practice=preload("res://tests/support/wiltshade_case.gd")
const Wilt=preload("res://enemy_wiltshade.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Life=preload("res://player_lifecycle.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Session=preload("res://network_session.gd")
const Outgoing=preload("res://outgoing_hits.gd")
var game:Node
var role:String
var base:String
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Wiltshade ",role,": ",detail)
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
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="wiltshade_live_coop":
		printerr("FAIL: disposable validation profile required");quit(1);return
	role=OS.get_cmdline_user_args()[0];base="user://release-fixtures/wilt-net-"+OS.get_cmdline_user_args()[1]+"/"
	DirAccess.make_dir_recursive_absolute(base)
	game=load("res://world.tscn").instantiate()
	game.progress.path=base+role+".garden";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";game.settings_path=base+role+".settings"
	root.add_child(game)
	if role=="host":await host_run();Clock.end_stepped()
	else:await guest_run()
	game.free()
	if not failed:print("PASS: Wiltshade ",role," exact real copies, link invalidation, applied damage and original identity after swap")
	quit(1 if failed else 0)
func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host"):return
	if not require(await until(func():return game.players.size()==2 and game.players.values().all(func(p):return Session.ready_for(p))),"registered guest"):return
	game.set_physics_process(false)
	for p in game.players.values():
		Case.set_membership(game,p,true);p[Life.STATE]=p[Life.STATE].clear_inactive();p[Vitals.STATE]=p[Vitals.STATE].with_hp(100);p[Cond.STATE]=p[Cond.STATE].clear_all()
	var own:Dictionary=game.players[1];var peer:int=game.players.keys().filter(func(id):return id!=1)[0];var guest:Dictionary=game.players[peer]
	Clock.begin_stepped(26000)
	var slot:=World.generate(game,own)
	if not require(slot>=0,"normal generated marked Wiltshade"):return
	var scout:Dictionary=game.encounter.scout(slot);var origin:Vector3=scout.pos;var token:int=game.encounter.token(slot)
	guest.pos=game.battlefield.entry
	if not require(Practice.lock(game,slot,Practice.BASIC) and scout.attack.framework_release.manifest.sites.size()==2,"real host ground and two copy-site commitments"):return
	mark("birth",{"slot":slot,"sites":scout.attack.framework_release.manifest.sites})
	if not require(await until(func():return marked("birth-seen")),"guest observes exact planned copy sites"):return
	own.pos=scout.attack.patches[0]
	Roll.advance(game,int(scout.windup))
	var nodes:=Wilt.nodes(game,slot)
	if not require(nodes.size()==3,"two actual damageable copies in ordinary roster"):return
	mark("nodes",nodes)
	if not require(await until(func():return marked("nodes-seen")),"guest sees actual distinct copies and original"):return
	own.pos=Practice.point_for(game,origin,nodes)
	if not require(Vector3(own.pos).is_finite() and Practice.lock(game,slot,Practice.LINK),"actual independent linked spell"):return
	var links:Array=scout.attack.framework_release.manifest.links.duplicate(true)
	if not require(links.size()==2,"two real committed nearest links"):return
	mark("links",links)
	if not require(await until(func():return marked("links-seen")),"guest sees both original link boundaries"):return
	var broken:=Practice.leaf(nodes,links)
	if not require(broken>=0,"real copy leaf"):return
	var keep:=Practice.survives(links,broken)
	var old:Vector3=game.encounter.position(broken)
	var defeats:=Practice.defeat_count(game);var kills:int=game.encounter_kill_records.size()
	Outgoing.hit_world(game,peer,broken,old,{"damage":1000.0,"knockback":0.0},Clock.now())
	if not require(not game.encounter.alive(broken) and Practice.defeat_count(game)==defeats and game.encounter_kill_records.size()==kills and Practice.warns(game).size()==1,"actual copy defeat retires only one warning without reward"):return
	var edge:Dictionary=keep[0]
	var distance:=Wilt.xz(old).distance_to(Geometry2D.get_closest_point_to_segment(Wilt.xz(old),edge.a.point,edge.b.point))
	if not require(distance>1.0,"canceled endpoint outside surviving damage band"):return
	own.pos=old;guest.pos=Wilt.v3(edge.a.point.lerp(edge.b.point,.5))
	own[Cond.STATE]=own[Cond.STATE].clear_grace();guest[Cond.STATE]=guest[Cond.STATE].clear_grace()
	mark("broken",{"slot":broken,"keep":keep})
	if not require(await until(func():return marked("broken-seen")),"guest removes just the dead copy link"):return
	var own_hp:=Vitals.current_hp(own);var guest_hp:=Vitals.current_hp(guest)
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(own)==own_hp and Vitals.current_hp(guest)<guest_hp,"actual surviving link hits guest, broken link cannot hit host"):return
	mark("hit",Vitals.current_hp(guest))
	if not require(await until(func():return marked("hit-seen")),"guest exact applied HP"):return
	nodes=Wilt.nodes(game,slot);var remaining:Dictionary=nodes[1]
	own.pos=Practice.point_for(game,origin,nodes)
	if not require(Vector3(own.pos).is_finite(),"clear actual swap spell target"):return
	guest.pos=own.pos
	if not require(Practice.lock(game,slot,Practice.BASIC),"fresh actual spell with surviving swap (got %s)"%scout.get("attack",{}).get("framework_release",{}).get("ability","none")):return
	own.pos=scout.attack.patches[0]
	Roll.advance(game,int(scout.windup))
	if not require(game.encounter.token(slot)==token and scout.pos.is_equal_approx(Wilt.v3(remaining.point)) and game.encounter.position(remaining.slot)==origin,"real same-token original swaps locations"):return
	mark("swap",{"original":slot,"copy":remaining.slot,"original_pos":scout.pos,"copy_pos":origin})
	require(await until(func():return marked("swap-seen")),"guest sees original identifying bloom at swapped position")
func hints()->Array:return game.guest_replication.details().get("attack_hints",[])
func xyz(p:Array)->Vector2:return Vector2(p[0],p[2])
func links_match(expected:Array)->bool:
	var actual:=hints().filter(func(h):return h.role=="wilt_link")
	if actual.size()!=expected.size():return false
	for edge in expected:
		if not actual.any(func(h):return xyz(h.from).is_equal_approx(edge.a.point) and xyz(h.to).is_equal_approx(edge.b.point) and is_equal_approx(float(h.width),1.0)):return false
	return true
func body(slot:int,copy:bool)->bool:
	var actor:Dictionary=game.stage.scout_models[slot]
	return actor.get("botanical",false) and actor.get("wilt_copy",false)==copy and is_instance_valid(actor.get("model")) and actor.model.get_node("TwistedTree/WiltCrown/OriginalBloom").visible!=copy
func guest_position(slot:int)->Vector3:
	var pack:PackedFloat32Array=game.guest_replication.scouts()
	var start:int=slot*game.EncounterConfig.PACK_STRIDE
	return Vector3(pack[start],0,pack[start+1]) if start+1<pack.size() else Vector3.INF
func guest_run()->void:
	if not require(game.session_world.join("127.0.0.1")==OK,"ordinary join"):return
	if not require(await until(func():
		if not marked("birth") or not game.guest_replication.has_details():return false
		var expected:Dictionary=read("birth");var sites:=hints().filter(func(h):return h.get("cue","")=="Copy bloom")
		return sites.size()==2 and Array(expected.sites).all(func(p):return sites.any(func(h):return xyz(h.to).is_equal_approx(p))) and body(expected.slot,false)
	),"guest exact initial site warnings and original model"):return
	mark("birth-seen")
	if not require(await until(func():return marked("nodes") and read("nodes").slice(1).all(func(n):return game.enemy_health(n.slot)>0 and body(n.slot,true))),"guest damageable copies with missing original bloom"):return
	mark("nodes-seen")
	if not require(await until(func():return marked("links") and links_match(read("links"))),"guest exact two link boundaries"):return
	mark("links-seen")
	if not require(await until(func():return marked("broken") and game.enemy_health(read("broken").slot)==0 and links_match(read("broken").keep)),"guest stale dead endpoint removed, surviving warning unchanged"):return
	mark("broken-seen")
	var peer:=game.multiplayer.get_unique_id()
	if not require(await until(func():return marked("hit") and Vitals.current_hp(game.players[peer])==float(read("hit"))),"guest actual surviving link HP"):return
	mark("hit-seen")
	if not require(await until(func():
		if not marked("swap"):return false
		var expected:Dictionary=read("swap")
		return body(expected.original,false) and body(expected.copy,true) and guest_position(expected.original).is_equal_approx(expected.original_pos) and guest_position(expected.copy).is_equal_approx(expected.copy_pos)
	),"guest original and copy retain distinct visual identities at actual swapped positions"):return
	mark("swap-seen")
