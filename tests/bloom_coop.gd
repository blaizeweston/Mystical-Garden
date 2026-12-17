extends "res://tests/orchard_coop.gd"
## Reuse the independent-process registration, clock and acknowledgement
## fixture. These checks exercise the actual new ordinary boss on host.
const BloomCase=preload("res://tests/support/bloom_case.gd")
const Bloom=preload("res://bloom_moves.gd")
const BloomFight=preload("res://bloom_fight.gd")
const BloomHazards=preload("res://bloom_hazards.gd")

func run()->void:
	await execute(2,"bloom_coop")
	if not failed:print("PASS: Bloom two-player ",role," actual rings, cones, guardian cancellation, parked rejoin and final rewards")
	quit(1 if failed else 0)

func peer_of(name:String)->int:
	for peer in game.players:
		if str(game.players[peer].character.name)=="Bloom "+name:return peer
	return 0

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host listening"):return
	if not require(await until(func():return game.players.size()==count and game.players.values().all(func(p):return Session.ready_for(p))),"registered real guests"):return
	if count==4:
		mark("full")
		if not require(await until(func():return marked("overflow")) and game.players.size()==4,"fifth refusal leaves existing party intact"):return
	game.set_physics_process(false);Clock.begin_stepped(30000)
	if not require(BloomCase.start(game),"ordinary seeded Bloom encounter, six fixed living guardians"):return
	var own:Dictionary=game.players[1];var primary:=peer_of(guests[0]);var guest:Dictionary=game.players[primary]
	var original_identity:String=Session.identity_for(guest)
	guest.frame=2;guest.weapon_kind=0;guest.weapon=0
	var max_hp:int=game.encounter_health()
	for peer in game.players:
		var actor:Dictionary=game.players[peer];Case.reset_hp(actor)
		actor.pos=Vector3(0,0,-3.5).rotated(Vector3.UP,float(Session.slot_for(actor))*.27) if peer!=1 else Vector3(0,0,-5.7)
	if not require(BloomCase.lock_phase(game,"bloom_rings",Bloom.OPENING,100),"actual first ring commits"):return
	var first:=BloomCase.ring(game,0);var second:=BloomCase.ring(game,1)
	mark("ring",{"inner":first.inner,"radius":first.radius,"seed":game.participation.seed()})
	if not require(await until(func():return all_marked("ring")),"all guests see exact ring, small field and six flower models"):return
	Case.advance(game,first.activate)
	var hp:Dictionary={}
	for name in guests:
		hp[name]=Case.hp(game.players[peer_of(name)])
		if not require(hp[name]<100,"one inner band resolves for guest "+name):return
	if not require(Case.hp(own)==100,"host outside first band takes no contact"):return
	mark("ring-hit",hp)
	if not require(await until(func():return all_marked("ring-hit")),"each receiver observes authoritative HP"):return
	for peer in game.players:
		if peer!=1:Case.reset_hp(game.players[peer])
	Case.advance(game,second.activate)
	if not require(Case.hp(own)<100 and second.wave.contacts.size()==1 and game.players.values().filter(func(actor):return actor!=own).all(func(actor):return Case.hp(actor)==100),"second band hits host once, guests on retired inner band are safe"):return
	mark("second",Case.hp(own))
	for peer in game.players:Case.reset_hp(game.players[peer]);game.players[peer].pos=Vector3(0,0,-3.1)
	Case.advance(game,game.tactics.strike_at+300)
	if not require(BloomCase.lock_phase(game,"bloom_cones",Bloom.OPENING),"ordinary opening cone beat"):return
	var lane:Dictionary=BloomCase.lanes(game)[0];var mid:=BloomCase.midpoint(lane)
	for peer in game.players:game.players[peer].pos=mid;Case.reset_hp(game.players[peer])
	var retreat:=BloomFight.safe_from(game,mid,[lane],Bloom.LANE_WINDUP_MS)
	mark("cone",{"slot":lane.source_commitment.slot,"meet":lane.shape.meet,"width":lane.shape.width,"position":mid,"retreat":retreat})
	if not require(await until(func():return all_marked("cone") and not BloomHazards.covers(lane,guest.pos)),"guests observe meeting geometry and primary sends ordinary dodge out of lane"):return
	Case.advance(game,lane.activate)
	if not require(Case.hp(guest)==100 and Case.hp(own)<100,"real remote dodge escapes, host in lane takes contact"):return
	for name in guests:
		if name!=guests[0] and not require(Case.hp(game.players[peer_of(name)])<100,"remaining guest in lane takes contact"):return
	mark("cone-hit",Case.hp(guest))
	if not require(await until(func():return all_marked("cone-hit")),"guest receives dodge outcome"):return
	if not require(BloomCase.lock_phase(game,"bloom_petals",Bloom.OPENING),"alternating petals lock once"):return
	var petals:Array=game.enemy_hazards.filter(func(h):return h.kind==BloomHazards.PETAL_KIND)
	if not require(petals.size()==2,"two distinct contact receipts"):return
	for peer in game.players:
		Case.reset_hp(game.players[peer])
		game.players[peer].pos=Vector3(cos(petals[0].axis),0,sin(petals[0].axis))*4.
	for half in 2:
		mark("petals"+str(half),petals[half].axis)
		if not require(await until(func():return all_marked("petals"+str(half))),"party sees committed petal half "+str(half)):return
		Case.advance(game,petals[half].activate)
		var contacts:int=petals[half].wave.contacts.size()
		if not require(contacts==(game.players.size() if half==0 else 0),"party hit only in occupied half"):return
	for peer in game.players:Case.reset_hp(game.players[peer]);game.players[peer].pos=Vector3(0,0,-4.0)
	if not require(Case.hit_to(game,1,floori(float(max_hp)*.64)) and BloomCase.lock_phase(game,"bloom_cones",Bloom.MIDDLE),"middle opposing pair locks"):return
	var pair:=BloomCase.lanes(game);var slot:int=pair[0].source_commitment.slot;var other:int=pair[1].source_commitment.slot
	mark("pair",[slot,other])
	if not require(await until(func():return all_marked("pair")),"both opposite lanes synchronized"):return
	var token:int=game.encounter.token(slot);var drops:int=game.wild_item_drops.size()
	if not require(BloomCase.cut(game,1,slot) and BloomCase.lanes(game).size()==1 and game.wild_item_drops.size()==drops,"guardian cut during windup retains only opposite lane and no collectible reward"):return
	mark("cut",{"slot":slot,"other":other})
	if not require(await until(func():return all_marked("cut")),"all guests see exact guardian and warning removed"):return
	for peer in game.players:Case.reset_hp(game.players[peer]);game.players[peer].pos=Vector3(0,0,-4.5)
	guest.carried_parts[game.Parts.monster_part(0)]=2
	mark("park")
	if not require(await until(func():return not game.players.has(primary) and game.parked_explorers.has(original_identity)),"guest parks durable expedition identity"):return
	if not require(Case.hit_to(game,1,floori(float(max_hp)*.29)) and BloomCase.lock_phase(game,"bloom_restore",Bloom.MIDDLE),"actual final pulse commits while guest absent"):return
	mark("restore")
	if not require(await until(func():return all_marked("restore",true)),"remaining peers see non-damaging network pulse tell"):return
	Case.advance(game,game.tactics.strike_at)
	if not require(game.tactics.boss_phase==Bloom.FINAL and game.encounter.living_scout_count()==6 and game.encounter.token(slot)!=token and BloomFight.valid_saved(game),"pulse restores cut guardian as new life and enhances every anchor"):return
	mark("restored",{"hp":BloomFight.max_guardian_hp(game,true),"slot":slot})
	if not require(await until(func():return game.players.size()==count and not game.parked_explorers.has(original_identity) and all_marked("restored")),"all guests agree on enhanced six guardians after rejoin"):return
	primary=peer_of(guests[0]);guest=game.players[primary]
	if not require(Session.identity_for(guest)==original_identity and guest.frame==2 and guest.carried_parts[game.Parts.monster_part(0)]==2,"rebind preserves character, Ranger build and carried trophy"):return
	for peer in game.players:Case.reset_hp(game.players[peer]);game.players[peer].pos=Vector3(0,0,-4.0)
	if not require(BloomCase.lock_phase(game,"bloom_cones",Bloom.FINAL),"final enhanced trio locks"):return
	var trio:=BloomCase.lanes(game);var repeats:=BloomCase.lanes(game,true)
	mark("trio",trio.map(func(entry):return {"slot":entry.source_commitment.slot,"enhancement":entry.enhancement,"meet":entry.shape.meet,"width":entry.shape.width}))
	if not require(await until(func():return all_marked("trio")),"three lanes with distinct actual enhancement geometry synchronize"):return
	Case.advance(game,int(repeats[0].launch)+40);mark("echo",repeats[0].source_commitment.slot)
	if not require(await until(func():return all_marked("echo")),"independent delayed echo warning is delivered"):return
	guest.pos=Vector3(0,0,6.3);Case.reset_hp(guest)
	if not require(Case.strike(game,primary,-1),"guest Ranger's accepted projectile reaches anchored flower from range"):return
	for peer in game.players:game.players[peer].pos=Vector3(0,0,-4.0);Case.reset_hp(game.players[peer])
	if not require(Case.hit_to(game,1,6),"final HP prepared through ordinary hit owner"):return
	var catalog:Dictionary=game.Enemies.get_kind(Bloom.KIND);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Case.strike(game,1,-1);catalog.trophy_chance=chance
	if not require(won and game.encounter.cleared() and game.enemy_hazards.is_empty(),"real spear confirms boss victory and guardian cleanup"):return
	game.flush_kill_rewards();mark("victory")
	if not require(await until(func():return all_marked("reward")),"all guests receive private original boss reward"):return
	mark("done")
	for name in guests:
		var exiting:=peer_of(name);mark("leave-"+name)
		if not require(await until(func():return not game.players.has(exiting),false),"guest "+name+" disconnects normally"):return
	game.session_world.leave("Bloom test complete")

func guest_run()->void:
	game.guest_character.data.name="Bloom "+role;game.guest_character.save_profile()
	if not require(game.session_world.join()==OK,"ordinary guest connects"):return
	if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()),"guest registered"):return
	var identity:String=game.guest_character.identity
	if not require(await until(func():return marked("ring") and game.tactics.boss_kind==Bloom.KIND and game.stage.foe_model.get("bloom_presentation",false) and game.stage.visual_field.boss_phase==Bloom.OPENING and BloomCase.garden_view(game.stage,Bloom.OPENING) and range(6).all(func(slot):return BloomCase.bed_state(game.stage,slot,1)) and game.stage.scout_models.filter(func(actor):return actor.get("bloom_presentation",false)).size()==6 and hints().any(func(h):return h.role=="bloom_ring" and h.inner==read("ring").inner and h.radius==read("ring").radius)),"actual planted arena, six aligned living beds and exact annular warning received"):return
	mark("ring-"+role)
	if not require(await until(func():return marked("ring-hit") and Case.hp(game.players[game.local_player_id()])==int(read("ring-hit")[role])),"reported HP after actual ring"):return
	mark("ring-hit-"+role)
	if not require(await until(func():return marked("cone") and hints().any(func(h):return h.role=="bloom_lane" and h.slot==read("cone").slot and h.meet==read("cone").meet and h.width==read("cone").width)),"paired cone warning with exact host geometry"):return
	if role==guests[0]:game.request_dodge.rpc_id(1,Case.world_input(Vector3(read("cone").retreat)-Vector3(read("cone").position)))
	mark("cone-"+role)
	if not require(await until(func():return marked("cone-hit") and ((Case.hp(game.players[game.local_player_id()])==int(read("cone-hit"))) if role==guests[0] else Case.hp(game.players[game.local_player_id()])<100)),"guest sees actual dodge or contact"):return
	mark("cone-hit-"+role)
	for half in 2:
		var key:="petals"+str(half)
		if not require(await until(func():return marked(key) and hints().any(func(h):return h.role=="bloom_petal" and not h.active and h.half==half and is_equal_approx(h.axis,read(key)) and is_equal_approx(h.radius,Bloom.ARENA_RADIUS))),"host petal axis, radius and half "+str(half)):return
		mark(key+"-"+role)
	if not require(await until(func():return marked("pair") and game.tactics.boss_phase==Bloom.MIDDLE and hints().filter(func(h):return h.role=="bloom_lane").map(func(h):return h.slot)==read("pair")),"opposing middle lane pair arrives"):return
	mark("pair-"+role)
	if not require(await until(func():return marked("cut") and game.enemy_health(int(read("cut").slot))==0 and not game.stage.support_models[int(read("cut").slot)].visible and BloomCase.bed_state(game.stage,int(read("cut").slot),0) and not hints().any(func(h):return h.role=="bloom_lane" and h.slot==read("cut").slot) and hints().any(func(h):return h.role=="bloom_lane" and h.slot==read("cut").other)),"guardian death opens the same bed and clears only its matching warned lane"):return
	mark("cut-"+role)
	if role==guests[0]:
		if not require(await until(func():return marked("park")),"guest leaves during middle for rejoin"):return
		game.session_world.leave("Bloom reconnect fixture")
		if not require(await until(func():return marked("restored")),"party completes pulse while guest absent"):return
		if not require(game.session_world.join()==OK,"same character rejoin request"):return
		if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()) and game.guest_character.identity==identity,"same durable guest reconnects"):return
	else:
		if not require(await until(func():return marked("restore") and hints().any(func(h):return h.role=="bloom_restore" and not h.active)),"actual final restoration tell received"):return
		mark("restore-"+role)
	if not require(await until(func():return marked("restored") and game.tactics.boss_phase==Bloom.FINAL and game.stage.visual_field.boss_phase==Bloom.FINAL and BloomCase.garden_view(game.stage,Bloom.FINAL) and range(6).all(func(slot):return game.enemy_health(slot)==int(read("restored").hp) and game.stage.scout_models[slot].get("bloom_phase",0)==Bloom.FINAL and BloomCase.bed_state(game.stage,slot,2))),"six restored enhanced bodies and bed sockets agree after pulse/rebind"):return
	mark("restored-"+role)
	if not require(await until(func():return marked("trio") and hints().filter(func(h):return h.role=="bloom_lane").map(func(h):return {"slot":h.slot,"enhancement":h.enhancement,"meet":h.meet,"width":h.width})==read("trio")),"all exact final mixed lane shapes arrive"):return
	mark("trio-"+role)
	if not require(await until(func():return marked("echo") and hints().any(func(h):return h.role=="bloom_lane" and h.enhancement=="repeat_hit" and h.slot==read("echo") and h.width==Bloom.REPEAT_WIDTH)),"delayed echo warning retains actual narrower width"):return
	mark("echo-"+role)
	if not require(await until(func():return marked("victory") and game.enemy_health()==0 and game.living_scout_count()==0 and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item=="boss_mystery_seed") and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(Bloom.KIND)))),"private original boss trophy and seed after actual defeat"):return
	mark("reward-"+role)
	if not require(await until(func():return marked("done") and marked("leave-"+role)),"host confirms final departure"):return
	game.session_world.leave("Bloom test complete")
