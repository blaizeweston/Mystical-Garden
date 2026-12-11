extends SceneTree

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
const Scenes=preload("res://garden_growth_service.gd")
var game: Node
var role: String
var base: String
var failed:=false
func check(ok: bool,message: String) -> void:
 if not ok:failed=true;printerr("FAIL Garden returns co-op ",role,": ",message)
func mark(key: String) -> void:
 var file=FileAccess.open(base+"-"+key,FileAccess.WRITE);file.store_string("ok")
func marked(key: String) -> bool:return FileAccess.file_exists(base+"-"+key)
func until(predicate: Callable) -> bool:
 var deadline:=Time.get_ticks_msec()+16000
 while not predicate.call() and Time.get_ticks_msec()<deadline:await process_frame
 return predicate.call()
func _initialize() -> void:call_deferred("run")
func run() -> void:
 role=OS.get_cmdline_user_args()[0];base="res://.godot/returns-net-"+OS.get_cmdline_user_args()[1]
 game=load("res://world.tscn").instantiate();game.progress.path=base+role+".cfg";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";root.add_child(game)
 game.get_node("GardenInteractions/GrowthScenes").set_process(false)
 if role=="host":await host_run()
 else:await guest_run()
 game.session_world.leave("Garden returns fixture complete")
 var offline := game.network_session.transport() == null and game.multiplayer.multiplayer_peer is OfflineMultiplayerPeer
 check(offline,"offline peer is installed before world removal")
 if offline:
  if role=="guest":mark("guest-offline")
  game.queue_free()
  check(await until(func():return not is_instance_valid(game)),"world is removed after network shutdown")
 if not failed:print("PASS: Garden returns co-op ",role," real banking/identification, no return cutscene, and reconnect")
 quit(1 if failed else 0)
func host_run() -> void:
 # The scar's existing Reaching Roots prerequisite is independent of the
 # discovery. Establish the accessible point before guests join this fixture.
 game.progress.heart.unlock_direct("clearing_1")
 game.progress.heart.sync_legacy(game.progress)
 if game.progress.save_garden()!=OK:check(false,"revealed scar fixture save");return
 while not Scenes.projection(game,1).pending.is_empty():
  if not Scenes.acknowledge(game,1,str(Scenes.projection(game,1).pending[0].sequence)):check(false,"earlier research acknowledgement");return
 check(game.session_world.host()==OK,"host opens")
 if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):check(false,"admission");return
 var id: int=game.players.keys().filter(func(peer):return peer!=1)[0];var moss: int=game.Seeds.index_of("lantern_moss")
 game.progress.discoveries[moss]=true
 for peer in [1,id]:
  var p: Dictionary=game.players[peer];p.pos=game.stage.gate_position();p.prepared=0;p.prepared_secondary=0;p.prepared_catalyst=0;p.cargo_plan.fill(0)
  var tree=game.Classes.connected_tree(int(p.frame))
  game.handle_loadout_action(peer,p,"learn_%d_%d"%[p.frame,tree.REQUEST_OFFSET])
  check(not tree.focus(p.character).is_empty(),"host validates the explicit free starting focus")
 check(game.Transactions.run(game,func():
  if not game.expedition_transitions.admit(1):return false
  return game.expedition_transitions.admit(id))==true,"shared run starts")
 if not ExpeditionCase.is_wild(game.players[1]) or not ExpeditionCase.is_wild(game.players[id]):
  check(false,"both members must be admitted before inspecting run provenance");return
 check(game.players[1].garden_run_id==game.players[id].garden_run_id and game.progress.garden_interactions.returns.active.members.size()==2,"both members use one expedition identity")
 ExpeditionCase.set_world(game, {"depth": 6});ExpeditionCase.set_world(game, {"encounter_number": 6});game.deepest_milestone=0;game.encounter.set_hp(-1, 0);game.encounter.clear_scouts()
 var named:=preload("res://item_catalog.gd").seed_id(moss)
 game.InventoryModel.put(game,game.players[id],"carry",{"item":named,"quantity":1})
 mark("protect-seed")
 if not await until(func():return game.players[id].safe_items.size()==1 and game.players[id].safe_items[0].item==named):
  check(false,"real guest pouch command protects their named seed on the host");return
 check(game.players[1].safe_items.is_empty() and not game.players[id].carried_items.has(named),"private guest transfer spends only their backpack")
 for peer in [1,id]:game.players[peer].pos=game.battlefield.advance;game.players[peer].carried_seeds=[moss]
 game.encounter_rewarded=true
 game.expedition_transitions.checkpoint(1,false)
 var vote: int=game.participation.travel_epoch()
 game.garden_action(id,"travel_ready:"+str(vote))
 if game.participation.active():check(false,"party banks a cleared checkpoint after both votes: "+game.status);return
 check(game.progress.garden_interactions.returns.history.size()==1 and game.progress.garden_interactions.returns.history[0].outcomes.get("extracted",0)==2,"one closed run records both outcomes")
 var host_receipt: Dictionary=game.ui.visible_expedition_result()
 check(host_receipt.get("cargo",{}).get("backpack",{}).get("unidentified_seed",0)==1 and named not in str(host_receipt),"host result shows their own backpack and keeps the guest's named seed private")
 for peer in [1,id]:game.players[peer].pos=game.stage.altar_position()
 mark("banked")
 if not await until(func():return marked("submitted")):check(false,"guest receives private inventory");return
 game.Altar.identify_all(game,game.players[1])
 if not await until(func():return game.players.has(id) and game.seed_reserve(game.players[id]).unknown.is_empty()):check(false,"both identify");return
 mark("identified")
 if not await until(func():return marked("viewed") and Scenes.projection(game,id).pending.is_empty()):check(false,"guest sees trace without acknowledgement");return
 check(Scenes.projection(game,1).pending.is_empty() and not game.ui.cinematic_active(),"neither host nor guest requires playback")
 mark("rejoin")
 if not await until(func():return marked("rejoined")):check(false,"guest reconnect");return
 check(game.progress.garden_interactions.returns.history.size()==1,"reconnect cannot duplicate banking")
 mark("done")
 check(await until(func():return marked("guest-offline") and game.multiplayer.get_peers().is_empty()),"host observes guest disconnect before teardown")
func guest_run() -> void:
 check(game.session_world.join()==OK,"guest joins")
 if not await until(func():return marked("protect-seed") and game.network_session.role()=="Guest" and game.players.has(game.local_player_id())):
  check(false,"guest can request the safe pouch in this expedition");return
 game.send_garden_action("pouch")
 if not await until(func():return marked("banked") and game.network_session.role()=="Guest" and game.players.has(game.local_player_id()) and game.at_garden_altar(game.players[game.local_player_id()]) and game.guest_replication.inventory().size()>6 and game.guest_replication.inventory()[0]==1):check(false,"banked private inventory and altar position arrive");return
 if not await until(func():return not game.ui.visible_expedition_result().is_empty()):check(false,"guest receives their personal return card");return
 var receipt: Dictionary=game.ui.visible_expedition_result()
 var named:=preload("res://item_catalog.gd").seed_id(game.Seeds.index_of("lantern_moss"))
 check(receipt.get("cargo",{}).get("pouch",{}).get(named,0)==1 and named not in str(receipt.players),"real return card delivers protected cargo only to the guest who carried it")
 game.send_altar_action("identify_all",[],1);mark("submitted")
 if not await until(func():return marked("identified") and Scenes.projection(game,game.local_player_id()).get("pending",[]).is_empty()):check(false,"identification completes without playback");return
 var scene=game.get_node("GardenInteractions/GrowthScenes")
 scene.force_playback=true;scene._process(0)
 check(not scene.is_active() and not game.stage.has_meta("garden_growth_camera"),"identification does not interrupt the guest camera")
 mark("viewed")
 if not await until(func():return marked("rejoin")):check(false,"rejoin allowed");return
 game.session_world.leave("Garden return reconnect fixture");game.ui.close_panels();check(game.session_world.join()==OK,"reconnect starts")
 if not await until(func():return game.network_session.role()=="Guest"):check(false,"reconnect reaches the Garden");return
 check(Scenes.projection(game,game.local_player_id()).get("pending",[]).is_empty() and not game.ui.cinematic_active(),"rejoin never queues a return scene")
 mark("rejoined");check(await until(func():return marked("done")),"host completes")
