extends SceneTree

const SessionCase = preload("res://tests/support/session_case.gd")
const View=preload("res://garden_crop_view.gd")
const Placement=preload("res://tests/support/garden_placement_case.gd")
const Art=preload("res://assets/structures/structure_art.gd")
var game: Node
var role: String
var base: String
var failed:=false
func check(ok: bool,message: String) -> void:
 if not ok:failed=true;printerr("FAIL crop care co-op ",role,": ",message)
func mark(key: String) -> void:
 var file=FileAccess.open(base+"-"+key,FileAccess.WRITE);file.store_string("ok")
func marked(key: String) -> bool:return FileAccess.file_exists(base+"-"+key)
func until(predicate: Callable) -> bool:
 var deadline:=Time.get_ticks_msec()+16000
 while not predicate.call() and Time.get_ticks_msec()<deadline:await process_frame
 return predicate.call()
func bed() -> Dictionary:
 for entry in game.cultivation.projection(game.local_player_id()).get("beds",[]):
  if int(entry.slot)==0:return entry
 return {}
func send(request: Dictionary) -> void:game.send_garden_action("garden:"+JSON.stringify(request))
func _initialize() -> void:call_deferred("run")
func run() -> void:
 role=OS.get_cmdline_user_args()[0];base="res://.godot/care-net-"+OS.get_cmdline_user_args()[1]
 game=load("res://world.tscn").instantiate();game.progress.path=base+role+".cfg";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";root.add_child(game)
 if role=="host":await host_run()
 else:await guest_run()
 game.session_world.leave("Fixture complete")
 check(game.network_session.transport() == null and game.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "network shuts down before world removal")
 game.queue_free();await process_frame
 if not failed:print("PASS: crop care co-op ",role," competing choices, private preview, durable rejoin, one harvest and stale-cycle rejection")
 quit(1 if failed else 0)
func host_run() -> void:
 check(game.session_world.host()==OK,"host opens")
 if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):check(false,"admission");return
 var id: int=game.players.keys().filter(func(peer):return peer!=1)[0];var g=game.progress
 game.slot_claimed=true
 game.players[1].pos=game.Stage.PLOTS[0];game.players[id].pos=game.Stage.PLOTS[0];game.seed_reserve(game.players[1]).stock[0]=1;game.cultivation.plant_seed(1,0);g.advance_growth(168.75);g.save_garden()
 var request:=View.request(bed(),"preserve_bud");var before: Array=g.parts.duplicate();var cycle: String=bed().cycle
 mark("ready")
 if not await until(func():return marked("submitted")):check(false,"guest submits competing care");return
 game.garden_commands.command(1,JSON.stringify(request))
 if not await until(func():return g.plots[0].care.choice in ["preserve","leave"]):check(false,"one choice commits");return
 check(g.plots[0].care.revision==request.revision+1 and g.parts==before and game.players[1].character.plants[0]==0 and game.players[id].character.plants[0]==0,"race selects once without items or familiarity")
 mark("chosen")
 if not await until(func():return marked("rejoined")):check(false,"guest reconnects with committed choice");return
 id=game.players.keys().filter(func(peer):return peer!=1)[0];game.players[id].pos=game.Stage.PLOTS[0];game.players[1].pos=game.Stage.PLOTS[0]
 g.advance_growth(300);g.save_garden();var rare: int=game.Parts.rare_part(0);var rare_before: int=g.part_count(rare)
 request=View.request(bed(),"harvest_crop");mark("mature")
 if not await until(func():return marked("harvest_submitted")):check(false,"guest submits harvest");return
 game.garden_commands.command(1,JSON.stringify(request))
 if not await until(func():return g.plots[0].species<0):check(false,"one harvest commits");return
 check(g.parts[0]==int(before[0])+1 and g.part_count(rare)<=rare_before+1 and game.players[1].character.plants[0]+game.players[id].character.plants[0]==1,"simultaneous harvest pays one common part, at most one rare part and one personal familiarity reward")
 game.seed_reserve(game.players[1]).stock[0]+=1;game.cultivation.plant_seed(1,0);g.save_garden();check(g.plots[0].care.cycle!=cycle,"replant is a different cycle")
 mark("replanted")
 if not await until(func():return marked("stale_checked")):check(false,"guest checks stale crop");return
 check(g.plots[0].species==0 and g.plots[0].care.choice=="" and g.parts[0]==int(before[0])+1,"late old-cycle command cannot change or harvest the new crop")
 for tech in ["clearing_1","irrigation"]:g.heart.complete(g,tech)
 g.heart.sync_legacy(g);g.save_garden()
 game.players[id].pos=preload("res://garden_water.gd").anchor(game.stage)
 mark("water_ready")
 if not await until(func():return game.players[id].get("spring_water",false)):check(false,"guest fills at the physical spring");return
 game.players[id].pos=game.Stage.PLOTS[0]
 if not await until(func():return marked("water_request_ready")):check(false,"guest captured a valid dry-crop request");return
 var garden=game.stage.experimental_garden
 game.players[1].pos=Vector3(0,0,1.5)
 var intake:=Placement.deploy_irrigation(garden,"intake",garden.planar(preload("res://garden_water.gd").anchor(game.stage)))
 var sprinkler:=Placement.deploy_irrigation(garden,"sprinkler",garden.planar(game.stage.bed_position(0)))
 game.players[1].pos=game.Stage.PLOTS[0]
 if intake==0 or sprinkler==0 or not g.irrigation.watered_slots.has(0):check(false,"place real irrigation covering the crop: intake=%s sprinkler=%s status=%s"%[intake,sprinkler,game.status]);return
 mark("covered")
 if not await until(func():return marked("water_refused")):check(false,"guest receives rejection for stale manual watering");return
 check(game.players[id].spring_water and not preload("res://cultivation_growth.gd").watered(g.plots[0]) and g.plots[0].care.revision==0,"host keeps the guest vessel and unmodified crop after the covered request")
 game.players[1].pos=Vector3(0,0,1.5)
 if not garden.retire_structure(sprinkler,g.structures.revision,false):check(false,"store sprinkler to remove coverage");return
 game.players[1].pos=game.Stage.PLOTS[0]
 mark("uncovered")
 if not await until(func():return marked("water_sent") and preload("res://cultivation_growth.gd").watered(g.plots[0])):check(false,"guest waters shared crop");return
 check(g.plots[0].care.revision==1 and is_equal_approx(preload("res://cultivation_growth.gd").rate(g,g.plots[0]),1.25),"repeated guest watering stacks neither revision nor speed")
 g.heart.complete(g,"flowering");g.advance_growth(86400);g.save_garden()
 var seed_total: int=g.reserve("__shared_garden_inventory__").stock[0]
 var common_before: int=g.parts[0];rare_before=g.part_count(rare);request=View.request(bed(),"flower_crop");mark("seed_ready")
 if not await until(func():return marked("seed_sent")):check(false,"guest chooses seed harvest");return
 game.garden_commands.command(1,JSON.stringify(request))
 if not await until(func():return g.plots[0].species<0):check(false,"seed harvest commits");return
 check(g.reserve("__shared_garden_inventory__").stock[0]==seed_total+2 and g.parts[0]==common_before and g.part_count(rare)==rare_before,"competing seed choices pay only two shared seeds and no parts")
 mark("done");await create_timer(.3).timeout
func guest_run() -> void:
 check(game.session_world.join()==OK,"guest joins")
 if not await until(func():return game.network_session.role()=="Guest" and marked("ready") and bed().get("available",false)):check(false,"host crop projection");return
 var old_cycle: String=bed().cycle;var request:=View.request(bed(),"leave_bud")
 check(not bed().has("roll") and bed().preserve_chance>bed().base_chance,"guest has a usable chance preview without the frozen outcome")
 game.send_action(false)
 if not await until(func():return game.get_node("GardenInteractions/Crops").panel.visible):check(false,"guest crop inspector opens");return
 send(request);mark("submitted")
 if not await until(func():return marked("chosen") and bed().get("choice","") in ["preserve","leave"]):check(false,"shared choice arrives");return
 var choice: String=bed().choice
 game.session_world.leave("Crop-care rejoin fixture");game.ui.close_panels();check(game.session_world.join()==OK,"reconnect")
 if not await until(func():return game.network_session.role()=="Guest" and bed().get("cycle","")==old_cycle and bed().get("choice","")==choice):check(false,"saved cycle/choice returns");return
 check(game.progress.plots[0].species<0,"host care is not written into the guest's own Garden")
 mark("rejoined")
 if not await until(func():return marked("mature") and bed().get("stage",-1)==3):check(false,"mature projection arrives");return
 var harvest_request:=View.request(bed(),"harvest_crop")
 game.send_action(false)
 var crop_card: Node = game.get_node("GardenInteractions/Crops")
 if not await until(func():return crop_card.panel.visible and crop_card.harvest.visible and crop_card.flower.visible):
  check(false,"guest interaction opens the mature Crop Card");return
 check(crop_card.confirm.disabled and bed().cycle==old_cycle,"guest opens harvest choices without consuming the crop")
 crop_card.harvest.pressed.emit()
 crop_card.confirm.pressed.emit()
 mark("harvest_submitted")
 if not await until(func():return marked("replanted") and not bed().is_empty() and bed().cycle!=old_cycle):check(false,"new cycle arrives");return
 game.ui.close_panels()
 send(request);send(harvest_request)
 if not await until(func():return game.status.contains("different crop")):check(false,"stale intent rejection arrives");return
 check(bed().choice=="" and bed().stage==0,"new crop remains untouched")
 mark("stale_checked")
 if not await until(func():return marked("water_ready") and bed().get("water_available",false)):check(false,"spring watering arrives");return
 var id: int=game.local_player_id()
 var spring: Vector3=preload("res://garden_water.gd").anchor(game.stage)
 if not await until(func():return game.players[id].pos.distance_to(spring)<1.0):check(false,"guest reaches spring");return
 var ui=preload("res://tests/support/gameplay_ui_case.gd")
 var hud: Control=ui.control(game,"player_hud")
 var cue: Control=ui.control(game,"interaction_cue")
 check(not hud.garden_hud.vessel.visible,"the guest starts without a full-vessel marker")
 check(await until(func():return cue.visible and cue._actions[0].get_child(1).text=="Fill watering vessel"),
  "guest sees the cue at their reachable Garden spring")
 game.send_action(false)
 var view=game.get_node("GardenInteractions")
 if not await until(func():return game.cultivation.projection(id).get("spring_water",false) and game.players[id].pos.distance_to(game.Stage.PLOTS[0])<1.0):check(false,"water carried to crop");return
 check(not game.ui.is_overlay_open(),"guest fills without opening a menu")
 check(await until(func():return hud.garden_hud.vessel.is_visible_in_tree()),"the guest sees the host-confirmed vessel even away from the bank")
 var water_request:=View.request(bed(),"water_crop")
 var crops=view.get_node("Crops")
 crops.refresh_quick_water()
 check(crops.quick_water.visible,"guest sees the nearby Water plant button")
 mark("water_request_ready")
 if not await until(func():return marked("covered") and bed().get("sprinkler",false) and not bed().get("water_available",true)):check(false,"guest receives sprinkler coverage");return
 crops.refresh_quick_water()
 check(not crops.quick_water.visible,"guest cannot manually water a supplied plant")
 var garden=game.stage.experimental_garden
 check(await until(func():return game.stage.rendered_beds.get(0,{}).get("node")!=null and Art.is_wet(game.stage.rendered_beds[0].node)),"guest renders sprinkler watering as wet soil")
 send(water_request)
 if not await until(func():return game.status.contains("already watered")):check(false,"host rejects the previously valid water request after coverage changes");return
 check(game.cultivation.projection(id).spring_water and not bed().watered,"guest retains the vessel and receives no manual care flag")
 check(hud.garden_hud.vessel.is_visible_in_tree(),"rejected guest watering keeps the marker")
 mark("water_refused")
 if not await until(func():return marked("uncovered") and bed().get("water_available",false) and not bed().get("sprinkler",true)):check(false,"manual watering becomes available again");return
 check(await until(func():return not Art.is_wet(game.stage.rendered_beds[0].node)),"guest dry soil follows removal of coverage")
 water_request=View.request(bed(),"water_crop")
 game.app_settings.values.bindings.water_plant=[{"kind":"key","code":KEY_J}]
 game.app_settings.apply()
 crops.refresh_quick_water()
 check(await until(func():
  return (cue._actions[1].is_visible_in_tree() and cue._actions[1].get_child(0).text=="J"
   and cue._actions[1].get_child(1).text=="Water plant")),"the actual crop cue displays the guest's remapped watering key")
 var watering:=InputEventKey.new()
 watering.physical_keycode=KEY_J
 watering.pressed=true
 game._unhandled_key_input(watering)
 check(not game.ui.is_overlay_open(),"guest watering hotkey uses the crop directly")
 mark("water_sent")
 if not await until(func():return bed().get("watered",false)):check(false,"remapped hotkey reaches the host without a click");return
 send(water_request)
 if not await until(func():return marked("seed_ready") and bed().get("stage",-1)==3 and bed().get("flower_enabled",false)):check(false,"seed harvest choice arrives");return
 check(bed().watered,"committed watering is shared")
 check(await until(func():return not hud.garden_hud.vessel.visible),"the replicated debit clears the guest marker")
 check(await until(func():return game.get_node("EventAudio").last_played.has("crop_watered")),"nearby guest receives the watering cue")
 send(View.request(bed(),"flower_crop"));mark("seed_sent")
 check(await until(func():return marked("done") and bed().is_empty()),"seed harvest empties the crop without another growth cycle")
