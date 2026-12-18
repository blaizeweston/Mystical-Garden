extends "res://tests/orchard_coop.gd"
const BasinCase=preload("res://tests/support/drowned_case.gd")
const Basin=preload("res://drowned_moves.gd")
const BasinFight=preload("res://drowned_fight.gd")
const BasinHazards=preload("res://drowned_hazards.gd")

func run()->void:
	await execute(2,"drowned_coop")
	if not failed:print("PASS: Drowned independent pair ",role," shared life, routes, rejoin, final crest and rewards")
	quit(1 if failed else 0)
func peer_of(name:String)->int:
	for peer in game.players:
		if str(game.players[peer].character.name)=="Drowned "+name:return peer
	return 0
func fill_health(at:Vector3)->void:
	for actor in game.players.values():actor.pos=at;Case.reset_hp(actor)

func host_run()->void:
	if not require(game.session_world.host()==OK,"ordinary host listening"):return
	if not require(await until(func():return game.players.size()==count and game.players.values().all(func(p):return Session.ready_for(p))),"registered guests"):return
	if count==4:
		mark("full")
		if not require(await until(func():return marked("overflow")) and game.players.size()==4,"fifth refused"):return
	game.set_physics_process(false);Clock.begin_stepped(30000)
	if not require(BasinCase.start(game) and BasinFight.valid_saved(game),"ordinary Drowned admission"):return
	var primary:=peer_of(guests[0]);var guest:Dictionary=game.players[primary];var own:Dictionary=game.players[1];var identity:String=Session.identity_for(guest)
	guest.frame=2;guest.weapon_kind=0;guest.weapon=0
	fill_health(game.battlefield.entry)
	var discovery=preload("res://boss_discovery.gd")
	var hidden:=Case.at_range(game,game.tactics.position,9.5)
	if not require(hidden.is_finite(),"valid outside-sight position"):return
	fill_health(hidden)
	mark("entry")
	if not require(await until(func():return all_marked("entry")),"all guests see opening water, two real causeways and lobe"):return
	guest.pos=Case.at_range(game,game.tactics.position,6.0)
	if not require(Vector3(guest.pos).is_finite(),"guest approaches surfaced lobe"):return
	Case.step(game)
	if not require(discovery.revealed(game) and Vector3(own.pos).distance_to(game.tactics.position)>8.7,"guest first reveals shared life while host is outside sight"):return
	game._process(.05)
	mark("discovery",{"hp":game.enemy_health(),"maximum":game.encounter_health()})
	if not require(game.ui._player_hud.boss_panel.visible and await until(func():return all_marked("discovery")),"host and every guest show actual shared boss health"):return
	fill_health(Vector3(7.3,0,-2.2))
	if not require(BasinCase.cast(game,BasinHazards.BREACH),"actual moving swell commits next surface"):return
	var breach:=BasinCase.entry(game,BasinHazards.BREACH)
	guest.pos=Case.at_range(game,breach.point,2.75,Vector3.RIGHT)
	mark("breach",{"point":breach.point,"from":breach.origin,"hp":game.enemy_health()})
	if not require(await until(func():return all_marked("breach")),"all peers receive exact next breach and old lobe"):return
	Case.advance(game,breach.activate)
	mark("breached")
	if not require(game.tactics.position==breach.point and Case.hp(guest)<100 and await until(func():return all_marked("breached")),"shared health and authoritative hit follow new surface"):return
	for move:String in [BasinHazards.RAIN,BasinHazards.LASH,BasinHazards.SEEP]:
		BasinCase.recover(game)
		fill_health(Vector3(10.5,0,-2.2))
		if move==BasinHazards.RAIN:
			own.pos=Vector3(-10,0,-2.2)
			guest.pos=Vector3(11.25,0,-2.2)
		if not require(BasinCase.cast(game,move,primary),"actual "+move):return
		var attack:=BasinCase.entry(game,move)
		var tell:=BasinHazards.hint(attack,attack.launch)
		if move==BasinHazards.RAIN and not require(tell.marks.size()==(2 if count==2 else 3),"host and guest positions with one shared stacked mark"):return
		mark(move,{"from":tell.from,"to":tell.to,"marks":tell.get("marks",[])})
		if not require(await until(func():return all_marked(move)),"all guests see "+move):return
		for peer in game.players:
			if peer!=primary:game.players[peer].pos=Vector3(8.75,0,6.2)
		Case.advance(game,attack.activate+100)
		mark(move+"-hit")
		if not require(attack.wave.contacts.size()==1 and Case.hp(guest)<100 and Case.hp(own)==100 and await until(func():return all_marked(move+"-hit")),"one exposed guest receives "+move):return
	BasinCase.recover(game);fill_health(Vector3(10,0,0))
	if not require(BasinCase.cast(game,BasinFight.HATCH),"actual bank emergence"):return
	Case.advance(game,game.tactics.strike_at)
	var brood:=BasinFight.minion_count(game)
	if not require(brood==2 and brood<=Basin.minion_limit(count),"bounded real minion roster"):return
	mark("minions",brood)
	if not require(await until(func():return all_marked("minions")),"each guest sees marked temporary minions"):return
	BasinCase.clear_minions(game);BasinCase.recover(game)
	var crossing:=Vector3(0,0,Basin.CROSSING_Z[0]);fill_health(crossing)
	if not require(BasinCase.cast(game,BasinHazards.SURGE),"causeway surge commitment before terrain changes"):return
	var surge:=BasinCase.entry(game,BasinHazards.SURGE)
	mark("surge",{"point":crossing,"slot":surge.slot})
	if not require(await until(func():return all_marked("surge")),"all peers see exact warning and still-walkable deck"):return
	guest.carried_parts[game.Parts.monster_part(0)]=2
	mark("park")
	if not require(await until(func():return not game.players.has(primary) and game.parked_explorers.has(identity)),"guest parks on still-open causeway with existing cargo"):return
	var escape:=BasinFight.escape(game,surge,own.pos,Basin.SURGE_WINDUP)
	if not require(escape.is_finite() and Case.walk(game,1,escape,int(surge.activate)-50),"host actual movement escapes threatened route"):return
	Case.advance(game,int(surge.until)+30)
	if not require(game.tactics.boss_phase==Basin.FLOODED and game.battlefield.occupied(crossing,.34) and not game.battlefield.occupied(own.pos,.40),"host's real deck closes while guest absent"):return
	mark("rejoin",{"point":crossing,"phase":Basin.FLOODED})
	if not require(await until(func():return game.players.size()==count and not game.parked_explorers.has(identity) and all_marked("rejoin")),"all guests reconcile flooded field and supported peer rebinding"):return
	primary=peer_of(guests[0]);guest=game.players[primary]
	if not require(Session.identity_for(guest)==identity and guest.frame==2 and guest.carried_parts[game.Parts.monster_part(0)]==2 and not game.battlefield.occupied(guest.pos,.40),"rebound life/build/cargo preserved and placed on legal bank"):return
	BasinCase.recover(game);fill_health(Vector3(0,0,Basin.CROSSING_Z[1]))
	if not require(Case.hit_to(game,1,floori(game.encounter_health()*.29)) and BasinCase.lock(game,BasinFight.COLLAPSE,Basin.FLOODED),"ordinary threshold warns the collapse"):return
	mark("collapse")
	if not require(await until(func():return all_marked("collapse")),"all guests see warned future lake before it removes the crossing"):return
	var retreat:=BasinFight.escape(game,{},own.pos,Basin.COLLAPSE_WINDUP,true)
	if not require(retreat.is_finite() and Case.walk(game,1,retreat,game.tactics.strike_at-50),"host can leave future lake through actual alternate route"):return
	Case.advance(game,game.tactics.strike_at)
	mark("vortex")
	if not require(game.tactics.boss_phase==Basin.WHIRLPOOL and await until(func():return all_marked("vortex")),"actual collapsed lake and vortex consistent for all peers"):return
	Case.advance(game,game.tactics.strike_at);mark("final")
	if not require(game.tactics.boss_phase==Basin.FINAL and BasinFight.valid_saved(game) and await until(func():return all_marked("final")),"all peers see final body, reachable inner bank and legal player positions"):return
	BasinCase.recover(game);fill_health(Vector3(12.0,0,0));own.pos=Vector3(-11.7,0,0);guest.pos=own.pos
	if not require(BasinCase.cast(game,BasinHazards.SLAM,1),"actual final stretch and crest"):return
	var crest:=BasinCase.entry(game,BasinHazards.SLAM)
	own.pos=crest.point.normalized()*11.7;guest.pos=crest.point.normalized()*12.0
	for peer in game.players:
		if peer!=1 and peer!=primary:game.players[peer].pos=-crest.point.normalized()*12.0
	mark("slam",{"point":crest.point,"outer":crest.radius})
	if not require(await until(func():return all_marked("slam")),"same final warning on all peers"):return
	Case.advance(game,int(crest.activate)+100)
	if not require(Case.dodge(game,1,crest.point) and own.pos.distance_to(crest.point)<float(crest.wave.front),"actual host dodge crosses behind emitted front"):return
	Case.advance(game,int(crest.activate)+1100)
	mark("crest")
	if not require(Case.hp(own)==100 and Case.hp(guest)<100 and crest.wave.contacts.size()==1 and await until(func():return all_marked("crest")),"one real crest receipt, host dodges, guest health and active front synchronize"):return
	Case.advance(game,int(crest.until)+25);Case.reset_hp(guest);guest.pos=crest.point.normalized()*10.4
	if not require(Case.strike(game,primary,-1),"guest actual ranged projectile hits final body across water"):return
	own.pos=Vector3.LEFT*11.;guest.pos=own.pos
	if not require(BasinCase.cast(game,BasinHazards.EBB,1),"actual bank undertow"):return
	var ebb:=BasinCase.entry(game,BasinHazards.EBB)
	own.pos=own.pos.rotated(Vector3.UP,deg_to_rad(24.))
	mark("undertow",{"bearing":ebb.face})
	if not require(await until(func():return all_marked("undertow")),"party receives the same locked bearing"):return
	Case.advance(game,int(ebb.activate)+450)
	if not require(Case.hp(guest)==100 and ebb.wave.contacts.is_empty(),"no early undertow contact"):return
	Case.advance(game,int(ebb.activate)+1150)
	mark("inward")
	if not require(Case.hp(own)==100 and Case.hp(guest)<100 and ebb.wave.contacts.size()==1 and await until(func():return all_marked("inward")),"inward front reaches the exposed guest only"):return
	var caught:=Case.hp(guest);Case.advance(game,int(ebb.until)+25)
	if not require(Case.hp(guest)==caught and ebb.wave.contacts.size()==1,"no duplicate wave contact"):return
	own.pos=BasinCase.melee(game);Case.reset_hp(own)
	if not require(Case.hit_to(game,1,5),"bring final life to actual melee defeat"):return
	var catalog:Dictionary=game.Enemies.get_kind(Basin.KIND);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Case.strike(game,1,-1);catalog.trophy_chance=chance
	if not require(won and game.encounter.cleared() and BasinFight.minion_count(game)==0 and game.enemy_hazards.is_empty(),"normal melee victory retires actual hazards and minions"):return
	game.flush_kill_rewards()
	if not require(game.wild_item_drops.all(func(drop):return not game.battlefield.occupied(Vector3(drop.position[0],0,drop.position[2]),.34)),"all individually allocated boss drops remain on reachable bank"):return
	mark("victory")
	if not require(await until(func():return all_marked("reward")),"every guest receives private historical trophy and seed"):return
	mark("done")
	for name in guests:
		var exiting:=peer_of(name);mark("leave-"+name)
		if not require(await until(func():return not game.players.has(exiting),false),"guest "+name+" departs normally"):return
	game.session_world.leave("Drowned test complete")

func guest_run()->void:
	game.guest_character.data.name="Drowned "+role;game.guest_character.save_profile()
	if not require(game.session_world.join()==OK,"guest connects"):return
	if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()),"guest registered"):return
	var identity:String=game.guest_character.identity
	if not require(await until(func():return marked("entry") and game.stage.visual_field.boss_phase==Basin.OPENING and game.stage.terrain.has_node("DrownedBasin") and game.stage.visual_field.generated.layout.crossings.size()==2 and game.stage.foe_model.get("drowned_presentation",false) and not game.ui._player_hud.boss_panel.visible),"opening topology, no premature HUD"):return
	mark("entry-"+role)
	if not require(await until(func():return marked("discovery") and game.ui._player_hud.boss_panel.visible and game.ui._player_hud.boss_panel.view.hp==read("discovery").hp and game.ui._player_hud.boss_panel.view.maximum==read("discovery").maximum),"accepted shared HP/max visible after guest-first sight"):return
	mark("discovery-"+role)
	if not require(await until(func():return marked("breach") and hints().any(func(h):return h.role==BasinHazards.BREACH and h.to==Basin.pack(read("breach").point) and h.from==Basin.pack(read("breach").from)) and game.tactics.position.distance_to(read("breach").from)<.02),"next lobe tell with old surfaced origin"):return
	mark("breach-"+role)
	if not require(await until(func():return marked("breached") and game.tactics.position.distance_to(read("breach").point)<.02 and game.enemy_health()==read("breach").hp and (role!=guests[0] or Case.hp(game.players[game.local_player_id()])<100)),"shared HP, relocated lobe and actual damage received"):return
	mark("breached-"+role)
	for move:String in [BasinHazards.RAIN,BasinHazards.LASH,BasinHazards.SEEP]:
		if not require(await until(func():return marked(move) and hints().any(func(h):return h.role==move and not h.active and h.from==read(move).from and h.to==read(move).to and h.get("marks",[])==read(move).marks)),"same committed shape for "+move):return
		mark(move+"-"+role)
		if not require(await until(func():return marked(move+"-hit") and hints().any(func(h):return h.role==move and h.active) and (role!=guests[0] or Case.hp(game.players[game.local_player_id()])<100)),"guest release and health for "+move):return
		mark(move+"-hit-"+role)
	if not require(await until(func():return marked("minions") and game.living_scout_count()==int(read("minions")) and game.stage.scout_models.filter(func(a):return a.get("drowned_presentation",false)).size()==int(read("minions"))),"actual roster and two independent model instances"):return
	mark("minions-"+role)
	if not require(await until(func():return marked("surge") and hints().any(func(h):return h.role==BasinHazards.SURGE and not h.active) and not game.stage.visual_field.occupied(read("surge").point,.34)),"warned route remains walkable before surge"):return
	mark("surge-"+role)
	if role==guests[0]:
		if not require(await until(func():return marked("park")),"park before causeway closes"):return
		game.session_world.leave("Drowned reconnect")
		if not require(await until(func():return not game.ui._player_hud.boss_panel.visible),"departing active boss encounter clears the guest HUD"):return
		if not require(await until(func():return marked("rejoin")),"host changes route while absent"):return
		if not require(game.session_world.join()==OK,"same character reconnects"):return
		if not require(await until(func():return game.network_session.role()=="Guest" and game.guest_replication.has_details()) and game.guest_character.identity==identity,"same persistent identity returned"):return
	if not require(await until(func():return marked("rejoin") and game.stage.visual_field.boss_phase==Basin.FLOODED and game.stage.visual_field.generated.layout.crossings.size()==1 and game.stage.visual_field.occupied(read("rejoin").point,.34) and not game.stage.visual_field.occupied(game.players[game.local_player_id()].pos,.40) and game.stage.visual_field.connected() and game.ui._player_hud.boss_panel.visible),"real closed route, safe alternate and rejoined boss HUD agree"):return
	mark("rejoin-"+role)
	if role==guests[0] and not require(game.ui._player_hud.boss_panel.last_reveal=="restored","rejoining discovered encounter restores directly, without another awakening"):return
	if not require(await until(func():return marked("collapse") and hints().any(func(h):return h.role==BasinFight.COLLAPSE) and not game.stage.visual_field.occupied(Vector3(0,0,Basin.CROSSING_Z[1]),.34)),"actual collapse tell before second crossing disappears"):return
	mark("collapse-"+role)
	if not require(await until(func():return marked("vortex") and game.stage.visual_field.boss_phase==Basin.WHIRLPOOL and hints().any(func(h):return h.role==BasinFight.VORTEX) and game.stage.visual_field.generated.layout.crossings.is_empty() and game.stage.visual_field.occupied(Vector3(0,0,Basin.CROSSING_Z[1]),.34) and game.ui._player_hud.boss_panel.visible and game.ui._player_hud.boss_panel.view.hp==game.enemy_health()),"shared lake, vortex and unchanged shared HP HUD through submergence"):return
	mark("vortex-"+role)
	if not require(await until(func():return marked("final") and game.stage.visual_field.boss_phase==Basin.FINAL and game.stage.foe_model.model.get_node("MainCongregation").visible and game.stage.visual_field.connected() and not game.stage.visual_field.occupied(game.players[game.local_player_id()].pos,.40)),"emerged main body and preserved legal bank"):return
	mark("final-"+role)
	if not require(await until(func():return marked("slam") and hints().any(func(h):return h.role==BasinHazards.SLAM and h.to==Basin.pack(read("slam").point) and not h.active)),"same committed slam at each peer"):return
	mark("slam-"+role)
	if not require(await until(func():return marked("crest") and hints().any(func(h):return h.role==BasinHazards.SLAM and h.active and h.front>Basin.SLAM_RADIUS) and (role!=guests[0] or Case.hp(game.players[game.local_player_id()])<100)),"active traveling crest and health received"):return
	mark("crest-"+role)
	if not require(await until(func():return marked("undertow") and hints().any(func(h):return h.role==BasinHazards.EBB and not h.active and h.face==Basin.pack(read("undertow").bearing))),"same undertow lanes on each peer"):return
	mark("undertow-"+role)
	if not require(await until(func():return marked("inward") and hints().any(func(h):return h.role==BasinHazards.EBB and h.active and h.front<11.0 and h.front>Basin.INNER_WATER_RADIUS) and (role!=guests[0] or Case.hp(game.players[game.local_player_id()])<100)),"guest sees inward front and health change"):return
	mark("inward-"+role)
	if not require(await until(func():return marked("victory") and game.enemy_health()==0 and game.living_scout_count()==0 and not game.ui._player_hud.boss_panel.visible and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item=="boss_mystery_seed") and game.players[game.local_player_id()].get("ground_items",[]).any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(Basin.KIND)))),"actual clear hides boss HUD and historical private rewards remain"):return
	mark("reward-"+role)
	if not require(await until(func():return marked("done") and marked("leave-"+role)),"host confirms final departure"):return
	game.session_world.leave("Drowned test complete")
