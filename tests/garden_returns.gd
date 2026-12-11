extends SceneTree

const SessionCase = preload("res://tests/support/session_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerLifecycle = preload("res://player_lifecycle.gd")
const State=preload("res://garden_return_state.gd")
const Scenes=preload("res://garden_growth_service.gd")
var failed:=false
func check(ok: bool,message: String) -> void:
 if not ok:failed=true;printerr("FAIL Garden returns: ",message)
func start(game: Node) -> bool:
 var p: Dictionary=game.players[1];p.pos=game.stage.gate_position();p.prepared=0;p.prepared_secondary=0;p.prepared_catalyst=0;p.cargo_plan.fill(0);p[PlayerLifecycle.STATE] = p[PlayerLifecycle.STATE].clear_inactive()
 var tree=game.Classes.connected_tree(int(p.frame))
 if tree.focus(p.character).is_empty():game.handle_loadout_action(1,p,"learn_%d_%d"%[p.frame,tree.REQUEST_OFFSET])
 check(not tree.focus(p.character).is_empty(),"a free starting focus is selected explicitly before entry")
 game.expedition_transitions.enter(1)
 var admitted: bool=ExpeditionCase.is_wild(p) and p.has("garden_run_id")
 check(admitted,"real expedition admission establishes return provenance")
 return admitted
func extraction(game: Node) -> void:
 ExpeditionCase.set_world(game, {"encounter_number": 6});ExpeditionCase.set_world(game, {"depth": 6});game.deepest_milestone=0;game.encounter.set_hp(-1, 0);game.encounter.clear_scouts();game.players[1].pos=game.battlefield.advance
 game.expedition_transitions.checkpoint(1,false)
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var game=load("res://world.tscn").instantiate();var base: String="res://.godot/returns-"+Crypto.new().generate_random_bytes(8).hex_encode()
 game.progress.path=base+".cfg";game.local_character.path=base+".character";game.guest_character.path=base+".guest";root.add_child(game);game.set_process(false);game.set_physics_process(false)
 var g=game.progress;var p: Dictionary=game.players[1];var moss: int=game.Seeds.index_of("lantern_moss");var ghost: int=game.Seeds.index_of("ghost_fern");var reserve: Dictionary=game.seed_reserve(p)
 var scene=game.get_node("GardenInteractions/GrowthScenes");scene.set_process(false)
 g.heart.unlock_direct("clearing_1");g.heart.sync_legacy(g)
 g.discoveries[moss]=true;p.pos=game.stage.altar_position();reserve.unknown.append(moss);game.Altar.identify(game,p)
 if not start(game):quit(1);return
 var abandoned_run: String=p.garden_run_id;p.carried_seeds=[moss];game.expedition_transitions.abandon(1)
 check(not ExpeditionCase.is_wild(p) and g.garden_interactions.returns.history.size()==1,"abandonment records one outcome without banking lost loot")
 if not start(game):quit(1);return
 check(p.garden_run_id!=abandoned_run,"a new expedition has a new saved identity")
 p.carried_seeds=[moss];var history: int=g.garden_interactions.returns.history.size();var profile_path: String=game.local_character.path
 game.local_character.path=base+"-missing/profile";extraction(game)
 check(ExpeditionCase.is_wild(p) and p.carried_seeds==[moss] and game.ui.visible_expedition_result().is_empty() and g.garden_interactions.returns.history.size()==history,"failed extraction rolls loot and outcome provenance back together")
 game.local_character.path=profile_path;game.battlefield.configure(game.participation.route(),game.participation.depth(),game.participation.seed());extraction(game)
 check(not ExpeditionCase.is_wild(p) and reserve.unknown.has(moss) and g.garden_interactions.returns.history.size()==history+1,"real extraction banks the seed and seals one run summary")
 p.pos=game.stage.altar_position();var path: String=g.path;g.path=base+"-missing/identify"
 check(game.Altar.identify_all(game,p).contains("Could not save") and reserve.unknown.has(moss),"failed identify-all restores seed and discovery atomically")
 g.path=path;var knowledge: int=g.knowledge;var xp: Array=p.character.xp.duplicate();var stock: int=reserve.stock[moss];var rng_state: int=game.rng.state
 game.Altar.identify_all(game,p)
 check(reserve.stock[moss]==stock+1 and g.knowledge==knowledge and p.character.xp==xp and game.rng.state==rng_state,"known-species identification grants only the seed")
 var events: Array=g.garden_interactions.growth.events.filter(func(e):return e.get("discovery","")=="lantern_homecoming")
 check(events.is_empty() and Scenes.projection(game,1).pending.all(func(e):return e.kind!="return"),"discovery no longer queues a camera scene")
 reserve.unknown.append(moss);game.Altar.identify_all(game,p)
 check(g.garden_interactions.growth.events.filter(func(e):return e.get("discovery","")=="lantern_homecoming").is_empty(),"later identifications cannot queue a retired scene")
 var loaded=game.Progress.new();loaded.path=path
 check(loaded.load_garden()==OK and loaded.garden_interactions.returns.history==g.garden_interactions.returns.history,"expedition settlement history survives reload")
 # Replay a historical save with an outstanding return scene. Preserve the
 # historical record and discovery, but do not make either viewer watch it.
 while not Scenes.projection(game,1).pending.is_empty():
  if not Scenes.acknowledge(game,1,str(Scenes.projection(game,1).pending[0].sequence)):check(false,"earlier research acknowledgement");quit(1);return
 var growth: Dictionary=g.garden_interactions.growth
 growth.sequence+=1
 var retired: Dictionary={"sequence":growth.sequence,"kind":"return","discovery":"lantern_homecoming","point":"heart_root_scar","name":"A lantern brought home"}
 growth.events.append(retired);growth.return_receipts=["lantern_homecoming"]
 check(g.save_garden()==OK and loaded.load_garden()==OK and loaded.garden_interactions.growth.events.has(retired),"historical scene record survives save/reload")
 check(Scenes.projection(game,1).pending.is_empty() and not Scenes.acknowledge(game,1,str(retired.sequence)),"historical scene is not replayable or required for acknowledgement")
 scene.force_playback=true;scene._process(0);scene.force_playback=false
 check(not scene.is_active() and not game.stage.has_meta("garden_growth_camera"),"historical return records never restart the camera")
 for tech in ["clearing_1","irrigation"]:g.heart.unlock_direct(tech)
 g.heart.sync_legacy(g);game._process(.016)
 g.save_garden()
 var next: Array=Scenes.projection(game,1).pending
 check(not next.is_empty() and next[0].sequence>retired.sequence and Scenes.acknowledge(game,1,str(next[0].sequence)),"a later research event acknowledges normally across the historical return sequence")
 game.add_player(9090);SessionCase.set_ready(game, game.players[9090], true);SessionCase.set_identity(game, game.players[9090], "return-late-viewer");Scenes.register(game,9090)
 check(Scenes.projection(game,9090).pending.is_empty(),"late join sees no retired return scene")
 ExpeditionCase.remove_actor(game, 9090)
 if not start(game):quit(1);return
 var named:=preload("res://item_catalog.gd").seed_id(moss)
 p.carried_items[named]=2
 p.carried_seeds=[moss];p.safe_items=[{"item":"unidentified_seed","quantity":1,"seeds":[ghost]}];var unknown_before: int=reserve.unknown.size();game.expedition_transitions.finish_failed()
 check(reserve.unknown.size()==unknown_before+1 and g.garden_interactions.returns.history[-1].outcomes.has("wipe"),"wipe recovers only the safe-pouch seed")
 var receipt: Dictionary=game.expedition_statistics.result_for(game.local_character.identity)
 check(receipt.get("cargo",{})=={"backpack":{named:2,"unidentified_seed":1},"pouch":{"unidentified_seed":1}},"wipe names exact protected and lost items without exposing mystery species")
 var void_seed: int=game.Seeds.index_of("void_willow")
 if not start(game):quit(1);return
 p.safe_items=[{"item":"unidentified_seed","quantity":1,"seeds":[void_seed]}];unknown_before=reserve.unknown.size();game.expedition_transitions.abandon(1)
 check(reserve.unknown.size()==unknown_before,"abandonment loses even the pouch without banking lost loot")
 var pure: Dictionary=State.initialize({"version":1}).returns
 State.begin(pure)
 for actor in ["a","b","c","d"]:State.join(pure,actor)
 for actor in ["a","b","c","d"]:
  State.outcome(pure,actor,pure.active.id,"extracted")
 check(pure.history.size()==1 and pure.history[0].outcomes.extracted==4,"four members produce one settlement summary")
 pure=State.initialize({"version":1}).returns
 for index in 40:State.begin(pure);State.join(pure,"actor");State.outcome(pure,"actor",pure.active.id,"abandoned");State.outcome(pure,"actor",pure.active.id,"abandoned")
 check(pure.history.size()==32 and pure.sequence==40,"run history is bounded and repeated closure cannot duplicate summaries")
 var future: Dictionary={"version":9,"future":{"keep":true}};g.garden_interactions.returns=future.duplicate(true);g.save_garden();loaded.load_garden()
 check(loaded.garden_interactions.returns==future and not State.usable(future),"future return schemas are retained without execution")
 var legacy: Dictionary=State.initialize({"version":1}).returns
 legacy.credits={"lantern_moss":{"run":"old"}}
 legacy.discoveries={"lantern_homecoming":{"run":"old"}}
 g.garden_interactions.returns=legacy
 check(g.save_garden()==OK and loaded.load_garden()==OK and loaded.garden_interactions.returns==legacy,
  "historical story data stays readable while settlement accepts the old record")
 check(State.usable(loaded.garden_interactions.returns) and not game.get_node("GardenInteractions").has_node("ReturnLife"),
  "historical story data is inert and compatible with current settlement")
 game.queue_free();await process_frame
 if not failed:print("PASS: expedition settlement, extraction/abandon/wipe, identification rollback, historical saves and late join")
 quit(1 if failed else 0)
