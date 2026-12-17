extends "res://tests/orchard_coop.gd"
const NurseryCase=preload("res://tests/support/matriarch_case.gd")
const Nursery=preload("res://matriarch_moves.gd")
const NurseryFight=preload("res://matriarch_fight.gd")
const NurseryHazards=preload("res://matriarch_hazards.gd")

func run()->void:
	await execute(2,"matriarch_coop")
	if not failed:print("PASS: Matriarch independent pair ",role," consistent raised rows, brood, rejoin and victory")
	quit(1 if failed else 0)
func peer_of(name:String)->int:
	for peer in game.players:
		if str(game.players[peer].character.name)=="Matriarch "+name:return peer
	return 0

func fill_health(at:Vector3)->void:
	for actor in game.players.values():
		actor.pos=at;Case.reset_hp(actor)

func approach_for_phase_hit()->bool:
	# A center strike can leave the Matriarch standing on her own rib.
	# Keep players on open terrain until she can take an ordinary stride.
	if game.battlefield.occupied(game.tactics.position,.42):
		fill_health(Vector3.ZERO)
		NurseryCase.recover(game)
		for frame in 60:
			if not game.battlefield.occupied(game.tactics.position,.42):break
			Case.step(game)
	var approach:=Case.at_range(game,game.tactics.position,3.8)
	if not require(approach.is_finite(),"legal melee setup after crossing raised center ribs"):return false
	fill_health(approach)
	return true

func ranged_approach()->Vector3:
	# The ribs deliberately allow projectiles even when melee clearance
	# is blocked. Check the real projectile corridor and avoid the live
	# brood interceptors before asserting a hit on the primary boss.
	var origin:Vector3=game.tactics.position
	var best:=Vector3.INF;var score:=0.0
	for i in 48:
		var at:=origin+Vector3.BACK.rotated(Vector3.UP,TAU*i/48.0)*5.3
		if game.battlefield.occupied(at,.48) or not game.battlefield.combat_sight(at,origin):continue
		var free:=8.0
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot):continue
			var point:Vector3=game.encounter.position(slot)
			free=minf(free,Geometry3D.get_closest_point_to_segment(point,at,origin).distance_to(point))
		if free>score and free>1.15:score=free;best=at
	return best

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host listening"):return
	if not require(await until(func():return game.players.size()==count and game.players.values().all(func(p):return Session.ready_for(p))),"registered guests"):return
	if count==4:
		mark("full")
		if not require(await until(func():return marked("overflow")) and game.players.size()==4,"fifth refused"):return
	game.set_physics_process(false);Clock.begin_stepped(30000)
	if not require(NurseryCase.start(game),"ordinary generated nursery"):return
	var primary:=peer_of(guests[0]);var guest:Dictionary=game.players[primary]
	var identity:String=Session.identity_for(guest);var own:Dictionary=game.players[1]
	guest.frame=2;guest.weapon_kind=0;guest.weapon=0
	fill_health(Case.at_range(game,game.tactics.position,3.9))
	if not require(NurseryCase.lock(game,"matriarch_rake",Nursery.OPENING,300),"actual opening wide rake"):return
	var rake:=NurseryCase.entry(game,NurseryHazards.RAKE)
	mark("rake",{"point":rake.point,"face":rake.face,"span":Nursery.RAKE_SPAN})
	if not require(await until(func():return all_marked("rake")),"each guest sees actual sector warning and braced body"):return
	Case.advance(game,rake.activate)
	if not require(rake.wave.contacts.size()==count and game.players.values().all(func(p):return Case.hp(p)<100),"one accepted rake contact per participant"):return
	mark("rake-hit")
	if not require(await until(func():return all_marked("rake-hit")),"guest HP outcome synchronized"):return
	NurseryCase.recover(game);fill_health(Nursery.rib_center(2))
	if not require(NurseryCase.request_cast(game,"matriarch_ribs",1),"real strip committed"):return
	var rib:=NurseryCase.entry(game,NurseryHazards.RIB)
	var slot:int=rib.slot;var row:Rect2=Nursery.bases(slot,rib.pattern)[0];var at:Vector3=game.Battlefield.world(row.get_center())
	fill_health(at)
	guest.pos=NurseryCase.opening(rib,0)
	mark("rib",{"slot":slot,"at":at,"pattern":rib.pattern})
	if not require(await until(func():return all_marked("rib")),"all warning footprints agree while old floor is open"):return
	Case.advance(game,rib.activate)
	if not require(Case.hp(guest)==100 and Case.hp(own)<100 and rib.wave.contacts.size()==count-1,"guest in an omitted socket spared while active teeth hit others once"):return
	if not require(rib.raised and game.players.values().all(func(p):return not game.battlefield.occupied(p.pos,.40)) and game.battlefield.occupied(at,.34),"raised row is real collision, trapped party safely cleared"):return
	mark("raised",game.battlefield.matriarch_mask)
	if not require(await until(func():return all_marked("raised")),"each guest has same raised collision mask and model"):return
	NurseryCase.recover(game);fill_health(Vector3.ZERO)
	# Fill the initial expedition's party-scaled brood cap through real hatch
	# commitments. Host controls fixture positions, not admission or rewards.
	var cap:=Nursery.brood_limit(count)
	for group in count:
		if not require(NurseryCase.request_cast(game,"matriarch_hatch",1),"ordinary group hatch "+str(group)):return
		Case.advance(game,game.tactics.strike_at)
		fill_health(Vector3.ZERO)
	if not require(NurseryFight.count_brood(game)==cap and NurseryFight.sites(game,Nursery.OPENING).is_empty() and NurseryFight.valid_saved(game),"capture party-sized live brood and reject extra hatch"):return
	mark("brood",cap)
	if not require(await until(func():return all_marked("brood")),"each guest receives all real brood bodies"):return
	# Clear old brood while preserving their nonrewarding confirmed deaths.
	for brood_slot in game.encounter.scout_count():
		var point:Vector3=game.encounter.position(brood_slot)
		Outgoing.hit_world(game,1,brood_slot,point,{"affinity_hp":game.encounter.hp(brood_slot),"damage":0.0,"knockback":0.0},Clock.now())
	if not require(NurseryFight.count_brood(game)==0,"brood room opens before wakeup"):return
	if not approach_for_phase_hit():return
	if not require(Case.hit_to(game,1,floori(game.encounter_health()*.64)) and NurseryCase.lock(game,"matriarch_rake",Nursery.MIDDLE),"actual damage crosses middle at legal phase boundary"):return
	Case.advance(game,game.tactics.strike_at);NurseryCase.recover(game)
	var max_hp:int=game.encounter_health()
	if not approach_for_phase_hit():return
	if not require(Case.hit_to(game,1,floori(max_hp*.29)) and NurseryCase.lock(game,"matriarch_scream",Nursery.MIDDLE),"final scream commits"):return
	var hatches:Array=game.tactics.memory.phase_plan.hatches
	var brood_before_scream:=NurseryFight.count_brood(game)
	if not require(hatches.size()==4 and hatches[0].bed!=hatches[-1].bed,"final hatches from different beds within party cap"):return
	mark("scream",hatches.map(func(h):return h.bed))
	if not require(await until(func():return all_marked("scream")),"all guests see live final wake tell"):return
	Case.advance(game,game.tactics.strike_at)
	if not require(game.tactics.boss_phase==Nursery.FINAL and NurseryFight.count_brood(game)==brood_before_scream+hatches.size() and NurseryFight.count_brood(game)<=cap,"final group plus surviving middle brood respects frozen cap"):return
	# A parked guest is positioned on a future row, then returns after the
	# host has changed the actual collision. The original seat is preserved.
	NurseryCase.recover(game);fill_health(Nursery.rib_center(0))
	if not require(NurseryCase.request_cast(game,"matriarch_ribs",1),"final rib strip"):return
	rib=NurseryCase.entry(game,NurseryHazards.RIB);slot=rib.slot
	at=game.Battlefield.world(Nursery.bases(slot,rib.pattern)[0].get_center())
	guest.pos=at;guest.carried_parts[game.Parts.monster_part(0)]=2
	mark("park")
	if not require(await until(func():return not game.players.has(primary) and game.parked_explorers.has(identity)),"guest parks with carried trophy before row raises"):return
	Case.advance(game,rib.activate)
	if not require(game.battlefield.matriarch_mask&(1<<slot) and game.battlefield.occupied(at,.34),"host raises exact row while guest absent"):return
	mark("rejoin",{"slot":slot,"mask":game.battlefield.matriarch_mask,"at":at,"brood":NurseryFight.count_brood(game)})
	if not require(await until(func():return game.players.size()==count and not game.parked_explorers.has(identity) and all_marked("rejoin")),"everyone sees final nursery, active row and brood after rejoin"):return
	primary=peer_of(guests[0]);guest=game.players[primary]
	if not require(Session.identity_for(guest)==identity and guest.frame==2 and guest.carried_parts[game.Parts.monster_part(0)]==2 and not game.battlefield.occupied(guest.pos,.40),"parked guest restored to legal route with original build and loot"):return
	# Preserve the old raised strip while admitting a second final one.
	NurseryCase.recover(game)
	var next_slot:int=(slot+2)%Nursery.RIB_COUNT
	fill_health(Nursery.rib_center(next_slot))
	if not require(NurseryCase.request_cast(game,"matriarch_ribs",1),"another final rib strip committed before former sinks"):return
	var second:=NurseryCase.entry(game,NurseryHazards.RIB)
	Case.advance(game,second.activate)
	if not require(Nursery.count_bits(game.battlefield.matriarch_mask)==2 and game.battlefield.connected(),"two simultaneous raised strips retain usable routes"):return
	mark("two-rows",game.battlefield.matriarch_mask)
	if not require(await until(func():return all_marked("two-rows")),"all guests agree on overlapping active rows"):return
	# Actual queued ranged and melee weapon execution still works around rows.
	var former:=Case.at_range(game,game.tactics.position,5.3)
	var chosen:=ranged_approach()
	if not require(chosen.is_finite(),"clear actual projectile corridor with living brood and rows"):return
	print("Ranged fixture former melee-based candidate ",former," chosen ",chosen," boss ",game.tactics.position," brood ",game.encounter.living_scout_count()," row mask ",game.battlefield.matriarch_mask)
	guest.pos=chosen;Case.reset_hp(guest)
	var ranged_before:int=game.enemy_health()
	var ranged_won:=Case.strike(game,primary,-1)
	print("Ranged contact result ",ranged_before," -> ",game.enemy_health()," position ",guest.pos," boss ",game.tactics.position)
	if not require(ranged_won,"guest ranged contact through legal projectile corridor"):return
	var melee:=Case.at_range(game,game.tactics.position,3.1)
	if not melee.is_finite():
		# If a rib rose under the Matriarch, let her walk off it and
		# commit the next ordinary rake before testing the melee opening.
		fill_health(Vector3.ZERO)
		if not require(NurseryCase.lock(game,"matriarch_rake",Nursery.FINAL),"boss strides out of melee cover after snap"):return
		melee=Case.at_range(game,game.tactics.position,3.1)
	if not require(melee.is_finite(),"legal final melee approach"):return
	own.pos=melee;Case.reset_hp(own)
	if not require(Case.hit_to(game,1,5),"low final HP through accepted owner"):return
	var catalog:Dictionary=game.Enemies.get_kind(Nursery.KIND);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Case.strike(game,1,-1);catalog.trophy_chance=chance
	if not require(won and game.encounter.cleared() and game.battlefield.matriarch_mask==0,"real melee victory retires rows and remaining brood"):return
	game.flush_kill_rewards();mark("victory")
	if not require(await until(func():return all_marked("reward")),"private boss rewards to every guest"):return
	mark("done")
	for name in guests:
		var exiting:=peer_of(name);mark("leave-"+name)
		if not require(await until(func():return not game.players.has(exiting),false),"guest "+name+" disconnects normally"):return
	game.session_world.leave("Matriarch test complete")

func guest_run()->void:
	game.guest_character.data.name="Matriarch "+role;game.guest_character.save_profile()
	if not require(game.session_world.join()==OK,"guest connects"):return
	if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()),"guest registered"):return
	var identity:String=game.guest_character.identity
	if not require(await until(func():return marked("rake") and game.tactics.boss_kind==Nursery.KIND and game.stage.visual_field.boss_phase==Nursery.OPENING and NurseryCase.nursery_view(game.stage,Nursery.OPENING,0) and game.stage.foe_model.get("matriarch_presentation",false) and hints().any(func(h):return h.role=="matriarch_rake" and h.span==read("rake").span)),"actual eight aligned nursery beds and two awake beds with matching wide rake"):return
	mark("rake-"+role)
	if not require(await until(func():return marked("rake-hit") and Case.hp(game.players[game.local_player_id()])<100),"authoritative HP hit received"):return
	mark("rake-hit-"+role)
	if not require(await until(func():return marked("rib") and game.stage.visual_field.matriarch_mask==0 and hints().any(func(h):return h.role=="matriarch_ribs" and h.slot==read("rib").slot and h.pattern==read("rib").pattern and not h.active) and not game.stage.visual_field.occupied(read("rib").at,.34)),"future strip warns before changing old floor"):return
	mark("rib-"+role)
	if not require(await until(func():return marked("raised") and game.stage.visual_field.matriarch_mask==int(read("raised")) and game.stage.visual_field.occupied(read("rib").at,.34) and NurseryCase.nursery_view(game.stage,Nursery.OPENING,int(read("raised"))) and not game.stage.visual_field.occupied(game.players[game.local_player_id()].pos,.40)),"raised visual strip bases match collision and legal party positions"):return
	mark("raised-"+role)
	if not require(await until(func():return marked("brood") and game.living_scout_count()==int(read("brood")) and game.stage.scout_models.filter(func(a):return a.get("matriarch_presentation",false)).size()==int(read("brood"))),"party-scaled actual brood models and roster count"):return
	mark("brood-"+role)
	if not require(await until(func():return marked("scream") and hints().any(func(h):return h.role=="matriarch_scream") and hints().filter(func(h):return h.role=="matriarch_hatch").map(func(h):return h.bed)==read("scream")),"actual final scream and distinct bed sites"):return
	mark("scream-"+role)
	if role==guests[0]:
		if not require(await until(func():return marked("park")),"park before next rows"):return
		game.session_world.leave("Matriarch reconnect")
		if not require(await until(func():return marked("rejoin")),"host advances while absent"):return
		if not require(game.session_world.join()==OK,"same character reconnects"):return
		if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()) and game.guest_character.identity==identity,"same persistent identity returned"):return
	if not require(await until(func():return marked("rejoin") and game.tactics.boss_phase==Nursery.FINAL and game.stage.visual_field.boss_phase==Nursery.FINAL and game.stage.visual_field.matriarch_mask==read("rejoin").mask and NurseryCase.nursery_view(game.stage,Nursery.FINAL,int(read("rejoin").mask)) and game.stage.visual_field.occupied(read("rejoin").at,.34) and game.living_scout_count()==read("rejoin").brood and not game.stage.visual_field.occupied(game.players[game.local_player_id()].pos,.40)),"final eight awake beds, rows, brood and legal reconnect position agree"):return
	mark("rejoin-"+role)
	if not require(await until(func():return marked("two-rows") and game.stage.visual_field.matriarch_mask==int(read("two-rows")) and Nursery.count_bits(game.stage.visual_field.matriarch_mask)==2 and game.stage.visual_field.connected()),"two actual raised masks retain guest paths"):return
	mark("two-rows-"+role)
	if not require(await until(func():return marked("victory") and game.stage.visual_field.matriarch_mask==0 and game.enemy_health()==0 and game.living_scout_count()==0 and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item=="boss_mystery_seed") and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(Nursery.KIND)))),"victory opens routes and sends original private seed and trophy"):return
	mark("reward-"+role)
	if not require(await until(func():return marked("done") and marked("leave-"+role)),"host confirms final departure"):return
	game.session_world.leave("Matriarch test complete")
