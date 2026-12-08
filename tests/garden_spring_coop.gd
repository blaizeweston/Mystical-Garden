extends SceneTree

const SessionCase = preload("res://tests/support/session_case.gd")
const Water=preload("res://garden_water.gd")
var game: Node
var role: String
var base: String
var failed:=false
func check(ok: bool,message: String) -> bool:
 if not ok:failed=true;printerr("FAIL Garden spring co-op ",role,": ",message)
 return ok
func mark(key: String) -> void:
 var file=FileAccess.open(base+"-"+key,FileAccess.WRITE);file.store_string("ok")
func marked(key: String) -> bool:return FileAccess.file_exists(base+"-"+key)
func until(predicate: Callable) -> bool:
 var deadline:=Time.get_ticks_msec()+16000
 while not predicate.call() and Time.get_ticks_msec()<deadline:await process_frame
 return predicate.call()
const RETIRED_REQUEST = "garden:" + '{"point":"spring_weave","revision":0,"request":"stale","action":"observe"}'
func _initialize() -> void:call_deferred("run")
func run() -> void:
 role=OS.get_cmdline_user_args()[0];base="res://.godot/spring-net-"+OS.get_cmdline_user_args()[1]
 game=load("res://world.tscn").instantiate();game.progress.path=base+role+".cfg";game.local_character.path=base+role+".character";game.guest_character.path=base+role+".guest";root.add_child(game)
 if role=="host":await host_run()
 else:await guest_run()
 game.session_world.leave("Fixture complete")
 check(game.network_session.transport() == null and game.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "network shuts down before world removal")
 game.queue_free();await process_frame
 if not failed:print("PASS: Garden spring co-op ",role," host research, native shoreline, private vessels and stale observation rejection")
 quit(1 if failed else 0)
func host_run() -> void:
 check(game.session_world.host()==OK,"host opens")
 if not await until(func():return game.players.size()==2 and game.players.values().all(func(p):return SessionCase.Session.ready_for(p))):check(false,"admission");return
 var g=game.progress
 var id: int=game.players.keys().filter(func(peer):return peer!=1)[0]
 for tech in ["clearing_1","flowering","irrigation"]:g.heart.complete(g,tech)
 var bank:=Water.anchor(game.stage)
 var guest: Dictionary=game.players[id]
 guest.pos=bank;game.players[1].pos=bank
 if not check(bank.is_finite() and game.garden_commands.water_bank(id).is_finite(),"host has a reachable shoreline"):return
 mark("ready")
 if not await until(func():return game.cultivation.water_carried(id)):check(false,"guest interact fills a vessel");return
 check(not game.cultivation.water_carried(1),"guest fill leaves the host vessel empty")
 var saved_state: Dictionary=g.garden_interactions.duplicate(true)
 var parts: Array=g.parts.duplicate();var knowledge: int=g.knowledge
 mark("filled")
 if not await until(func():return marked("rejected")):check(false,"guest receives rejection of the retired interaction");return
 check(g.garden_interactions==saved_state and g.parts==parts and g.knowledge==knowledge and game.cultivation.water_carried(id),
  "retired request writes no records, items, or Knowledge and keeps the guest vessel")
 mark("done")
 await create_timer(.3).timeout
func guest_run() -> void:
 check(game.session_world.join()==OK,"guest joins")
 if not await until(func():
  return (marked("ready") and game.network_session.role()=="Guest" and game.stage.heart_unlocked.has("irrigation")
   and game.garden_commands.water_bank(game.local_player_id()).is_finite())):check(false,"host shoreline and research arrive");return
 check(not game.progress.heart.has("irrigation"),"guest uses the host's research instead of a local Garden")
 check(Water._features(game.stage)==game.stage.experimental_garden.state.layout.water,"guest uses the same generated water")
 var view=game.get_node("GardenInteractions")
 check(view.nearby_interaction().get("actions",[{}])[0].get("text","")=="Fill watering vessel","guest sees the shoreline prompt")
 game.send_action(false)
 if not await until(func():return marked("filled") and game.cultivation.water_carried(game.local_player_id())):check(false,"guest receives the filled vessel");return
 check(view.nearby_interaction().is_empty(),"confirmed fill removes the shoreline prompt")
 var facts: Dictionary=game.garden_commands.projection(game.local_player_id())
 check(facts.has("cultivation") and facts.has("growth") and not facts.has("observations") and not facts.has("clues"),"peer publishes only live Garden state")
 game.send_garden_action(RETIRED_REQUEST)
 if not await until(func():return game.status.contains("Unknown Garden interaction")):check(false,"old request is rejected by host");return
 mark("rejected");check(await until(func():return marked("done")),"host completes")
