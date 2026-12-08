extends SceneTree
const SessionCase=preload("res://tests/support/session_case.gd")
const Catalog=preload("res://garden_interaction_catalog.gd")
const Altar=preload("res://altar_service.gd")
const Recipes=preload("res://altar_recipes.gd")
const Growth=preload("res://garden_growth_state.gd")
const Returns=preload("res://garden_return_service.gd")
const Gateway=preload("res://garden_inventory_gateway.gd")
const Model=preload("res://inventory_model.gd")
var failed:=false
func check(ok: bool,message: String) -> void:
 if not ok:failed=true;printerr("FAIL Garden interactions: ",message)
func _initialize() -> void:call_deferred("run")
func run() -> void:
 check(Catalog.errors().is_empty(),"Garden zones have valid IDs, research and ambience")
 check(not Catalog.errors([{"id":"a","parent":"b"},{"id":"b","parent":"a"}]).is_empty(),"cyclic parent/child content is rejected")
 var game=load("res://world.tscn").instantiate()
 var base: String="res://.godot/garden-interactions-"+Crypto.new().generate_random_bytes(8).hex_encode()
 game.progress.path=base+".cfg";game.local_character.path=base+".character";game.guest_character.path=base+".guest"
 root.add_child(game);game.set_process(false);game.set_physics_process(false)
 var g=game.progress;var p: Dictionary=game.players[1]
 var stock: Array=g.stock.duplicate();var parts: Array=g.parts.duplicate();var knowledge: int=g.knowledge;var xp: Array=p.character.xp.duplicate()
 p.pos=Vector3(-1.8,0,4.8)
 var before: Dictionary=g.garden_interactions.duplicate(true)
 var legacy_command:=JSON.stringify({"point":"heart_root_scar","action":"observe","request":"old","revision":0})
 check(game.garden_commands.command(1,legacy_command).has("error") and g.garden_interactions==before,"a stale observation command cannot change a Garden")
 check(g.stock==stock and g.parts==parts and g.knowledge==knowledge and p.character.xp==xp,"removing observations leaves ordinary rewards untouched")
 var view=game.get_node("GardenInteractions")
 check(view.nearby_interaction().is_empty() and not game.garden_commands.interact(1),"the former Root Scar has no prompt or interaction")

 check(Growth.record_expansion(g,1,"North"),"record an actual growth recap")
 g.garden_interactions.growth.seen["viewer"]=1
 Returns.begin(g)
 var run_id:=Returns.join(g,"returning-traveler")
 Returns.outcome(g,Returns.Member.new("returning-traveler",run_id,true),"extracted")
 check(g.save_garden()==OK,"write the current records in the disposable Garden")
 var saved: Dictionary=g.garden_interactions.duplicate(true)
 var obsolete: Dictionary={"revision":4,"observations":{"old_root_scar":true},"receipts":[{"key":"viewer:old","observation":"old_root_scar","revision":4}],
  "latest":{"point":"heart_root_scar","revision":4}}
 var config:=ConfigFile.new()
 check(config.load(g.path)==OK,"read the fixture save")
 var old_state: Dictionary=saved.duplicate(true)
 old_state.merge(obsolete);old_state.future_field={"keep":9}
 config.set_value("garden_interactions","state",old_state)
 check(config.save(g.path)==OK,"write v1 data with old observations alongside current records")
 var restored=game.Progress.new();restored.path=g.path
 check(restored.load_garden()==OK,"load the old Garden")
 check(restored.garden_interactions.growth==saved.growth and restored.garden_interactions.returns==saved.returns,"growth history, acknowledgements, and expedition returns survive observation removal")
 check(restored.garden_interactions.future_field.keep==9 and obsolete.keys().all(func(key):return not restored.garden_interactions.has(key)),
  "only the retired v1 fields are discarded")
 check(restored.save_garden()==OK and config.load(g.path)==OK,"save the migrated Garden")
 var written: Dictionary=config.get_value("garden_interactions","state")
 check(obsolete.keys().all(func(key):return not written.has(key)) and written.growth==saved.growth and written.returns==saved.returns,
  "subsequent saves omit observations and keep live histories")
 old_state.version=2
 config.set_value("garden_interactions","state",old_state)
 config.save(base+"-future.cfg");restored.path=base+"-future.cfg"
 check(restored.load_garden()==OK and restored.garden_interactions==old_state,"a future schema survives untouched")
 config.erase_section("garden_interactions")
 config.save(base+"-legacy.cfg");restored.path=base+"-legacy.cfg"
 check(restored.load_garden()==OK and restored.garden_interactions.version==1 and restored.garden_interactions.growth.events.is_empty()
  and restored.garden_interactions.returns.history.is_empty(),"old saves still get empty growth and return histories")

 p.pos=game.stage.altar_position()
 for seed: String in ["lantern_moss","whispervine"]:
  var species: int=game.Seeds.index_of(seed)
  var ingredient: String=Model.Items.part_id(game.Seeds.DEFINITIONS[species].part)
  var recipe:=Recipes.find("parts",ingredient,ingredient)
  var output: String=Model.Items.part_id(game.Parts.rare_part(species))
  check(not recipe.is_empty() and recipe.output==output,seed+" refinement remains in the Altar catalog")
  Model.put(game,p,"stash",{"item":ingredient,"quantity":2})
  var offering: Array=[{"item":ingredient,"source":"stash"},{"item":ingredient,"source":"stash"}]
  var prior_knowledge: int=g.knowledge
  check(Altar.preview(game,p,offering).can_combine and Altar.combine(game,p,offering).begins_with("Discovered "),
   seed+" refinement can be discovered directly through a valid offering")
  check(g.altar_recipes.get(recipe.get("id",""),{}).get("item")==output and Model.counts(game,p,"stash").get(output,0)==1
   and g.knowledge==prior_knowledge+4,seed+" discovery records the normal item and Knowledge")
 var actor: Dictionary=game.seed_reserve(p);actor.parts[1]=1;g.parts[0]=1
 game.add_player(4242);var other: Dictionary=game.players[4242];SessionCase.set_identity(game, other, "garden-interaction-fixture-other");SessionCase.set_ready(game, other, true);other.prepared=1;other.loadout_reserving=true
 game.seed_reserve(other).parts[1]=0;p.prepared=1;p.loadout_reserving=true;p.pos=game.stage.altar_position()
 var item: String=Model.Items.part_id(1)
 var costs: Array=[{"item":item,"source":"shared","quantity":1}]
 check(not Gateway.plan(game,p,costs).ok and Gateway.available(game,p,"stash",item)==0,"offering plan respects another player's shared claim and this player's personal claim")
 check(Model.take(game,p,"shared",item,1).is_empty() and Model.take(game,p,"stash",item,1).is_empty(),"payment agrees with preview and cannot steal reserved components")
 g.parts[0]=2
 var draft: Array=[{"item":item,"source":"shared"},{"item":item,"source":"shared"}]
 check(not Altar.preview(game,p,draft).can_combine,"Altar aggregates duplicate costs against unreserved stock")
 other.loadout_reserving=false;p.loadout_reserving=false
 check(Altar.preview(game,p,draft).can_combine,"released claims become available without a second inventory ledger")
 game.queue_free();await process_frame
 if not failed:print("PASS: Garden zones, retired observation requests, legacy save migration, and reservation-aware Altar recipes")
 quit(1 if failed else 0)
