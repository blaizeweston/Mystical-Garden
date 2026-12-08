extends RefCounted
## Host Garden command integration. Progress remains the only saved-state owner.
const Returns=preload("res://garden_return_service.gd")
const Session=preload("res://network_session.gd")
const Participation=preload("res://expedition_participation.gd")
const PlayerLifecycle=preload("res://player_lifecycle.gd")
const Water=preload("res://garden_water.gd")
const Seeds=preload("res://seed_catalog.gd")
const Parts=preload("res://weapon_parts.gd")
const Heart = preload("res://heart_catalog.gd")
const Growth = preload("res://garden_growth_service.gd")
var _world: WeakRef
func _init(world: Node) -> void:_world=weakref(world)
func _current() -> Node:
 var world: Node=_world.get_ref()
 return world if is_instance_valid(world) and world.is_inside_tree() and not world.is_queued_for_deletion() else null

func eligible(id: int) -> bool:
 var world:=_current()
 if world==null:return false
 return world.multiplayer.is_server() and world.players.has(id) and Session.ready_for(world.players[id],false) and not Participation.is_wild(world.players[id]) and not PlayerLifecycle.fallen(world.players[id])

## Use the same bank priority for the local cue and the authoritative interaction.
func water_bank(id: int) -> Vector3:
 var world:=_current()
 if world==null or not world.players.has(id):return Vector3.INF
 var player: Dictionary=world.players[id]
 if Participation.is_wild(player) or PlayerLifecycle.fallen(player) or world.cultivation.water_carried(id):
  return Vector3.INF
 var source:=Water.nearby(world.stage,player.pos)
 if source.is_empty():return Vector3.INF
 var distance: float=player.pos.distance_to(source.position)
 var occupied: Array=[world.Stage.HEART,world.stage.altar_position(),world.stage.gate_position()]+world.stage.bed_positions()
 for at: Vector3 in occupied:
  if player.pos.distance_to(at)<distance:return Vector3.INF
 return source.position

func projection(id: int) -> Dictionary:
 var world:=_current()
 if world==null:return {}
 if not world.multiplayer.is_server():
  return world.players.get(id,{}).get("garden_interactions",{}).duplicate(true)
 return {"epoch":str(world.get_instance_id()),"focus":station_focus(id),
  "cultivation":world.cultivation.projection(id),"growth":preload("res://garden_growth_service.gd").projection(world,id)}

func projection_epoch(id: int) -> String:
 var world:=_current()
 if world==null:return ""
 if world.multiplayer.is_server():return str(world.get_instance_id())
 return str(world.players.get(id,{}).get("garden_interactions",{}).get("epoch",""))

func station_focus(id: int) -> Dictionary:
 var world:=_current()
 if world==null:return {}
 var player: Dictionary=world.players.get(id,{})
 if world.multiplayer.is_server():return player.get("garden_focus",{}).duplicate(true)
 return player.get("garden_interactions",{}).get("focus",{}).duplicate(true)

func station_near(id: int) -> String:
 var world:=_current()
 if world==null or not world.players.has(id):return ""
 var player: Dictionary=world.players[id]
 var found: String="";var best:=INF
 for station in world.Stage.HEART_STATIONS:
  if not world.at_garden_station(player,station):continue
  var distance: float=player.pos.distance_to(world.stage.station_position(station))
  if distance<best:found=station;best=distance
 return found

func interact(id: int) -> bool:
 var world:=_current()
 if world==null or not eligible(id):return false
 var station:=station_near(id)
 if not station.is_empty():
  var previous: Dictionary=world.players[id].get("garden_focus",{})
  world.players[id].garden_focus={"point":station,"serial":int(previous.get("serial",0))+1}
  return true
 if not water_bank(id).is_finite():return false
 return world.cultivation.fill_water(id)

func reject(id: int,reason: String) -> Dictionary:
 var world:=_current()
 if world==null:return {}
 world.tell(id,reason)
 preload("res://diagnostic_journal.gd").event("garden","interaction_rejected",{"actor":id,"reason":reason})
 return {"changed":false,"error":reason}

static func parse_request(payload: String) -> Dictionary:
 var json:=JSON.new()
 if payload.length()>400 or json.parse(payload)!=OK:return {"error":"Invalid Garden request."}
 var request=json.data
 if not request is Dictionary:return {"error":"Invalid Garden request."}
 for field in ["point","action","request"]:
  if not request.get(field) is String or request[field].is_empty() or request[field].length()>64:return {"error":"Invalid Garden request."}
 if not request.get("revision") is float and not request.get("revision") is int:return {"error":"Invalid Garden revision."}
 if float(request.revision)!=int(request.revision):return {"error":"Invalid Garden revision."}
 return {"request":request}

func command(id: int,payload: String) -> Dictionary:
 var world:=_current()
 if world==null or not eligible(id):return {"changed":false,"error":"Garden interaction unavailable."}
 var parsed:=parse_request(payload)
 if parsed.has("error"):return reject(id,parsed.error)
 var request: Dictionary=parsed.request
 if request.point.begins_with("bed_"):return world.cultivation.command(id,request)
 return reject(id,"Unknown Garden interaction.")

func begin_returns() -> void:
 var world:=_current()
 if world!=null:preload("res://garden_return_service.gd").begin(world.progress)

func join_returns(id: int) -> void:
 var world:=_current()
 if world==null or not world.players.has(id):return
 var actor: String=world.local_character.identity if id==world.HOST else str(Session.inventory_owner(world.players[id]))
 if actor.is_empty():actor="peer:"+str(id)
 var run: String=preload("res://garden_return_service.gd").join(world.progress,actor)
 if run.is_empty():return
 world.players[id].garden_run_actor=actor;world.players[id].garden_run_id=run

func return_outcome(member: Returns.Member,status: String) -> void:
 var world:=_current()
 if world!=null:Returns.outcome(world.progress,member,status)

func handle(id: int, action: String) -> bool:
 var world:=_current()
 if world==null or not world.players.has(id):return false
 var player: Dictionary=world.players[id]
 if action.begins_with("care_"):
  var pieces:=action.split("_")
  if pieces.size() not in [3,4] or not pieces[2].is_valid_int(): return true
  var value:=int(pieces[2])
  if pieces[1]=="reclaim" and value>=0 and value<Seeds.NAMES.size() and world.progress.discoveries[value] and world.at_garden_station(player,"seed_archive"):
   if pieces.size()==4 and not pieces[3].is_valid_int():return true
   var personal:int=int(pieces[3]) if pieces.size()==4 else -1
   if pieces.size()==4 and personal<0:return true
   world.reclaim_seed(id,player,value,personal)
  elif pieces[1]=="offer" and Parts.is_monster(value) and world.at_garden_station(player,"monster_studies"):
   if world.stored_counts(player)[value]<=0:
    world.tell(id,"That trophy is no longer available.")
    return true
   var source: String=pieces[3] if pieces.size()==4 else ""
   if not source.is_empty() and source not in ["stash","shared"]:return true
   world.offer_monster(id,player,value,source)
  else:
   world.tell(id,"Move to the appropriate Garden station with an available ingredient.")
  return true
 if action.begins_with("plant_at_"):
  var fields:=action.split("_")
  if fields.size() not in [4,5] or not fields[2].is_valid_int() or not fields[3].is_valid_int(): return true
  var slot:=int(fields[2]);var species:=int(fields[3])
  var source: String=fields[4] if fields.size()==5 else "stash"
  if source not in ["stash","shared"]:return true
  if Participation.is_wild(player) or slot<0 or slot>=world.progress.plots.size() or species<0 or species>=Seeds.NAMES.size() or player.pos.distance_to(world.stage.bed_position(slot))>1.65: return true
  if world.progress.plots[slot].species>=0 or world.InventoryModel.reserve(world,player,source).stock[species]<=0:
   world.tell(id,"That bed or seed is no longer available.");world.show_planting_picker(id,slot);return true
  player.seed_choice=species
  if world.cultivation.plant_seed(id,slot,species,source):
   if id==world.HOST: world.ui.close_panels()
   else: world.close_planting_picker.rpc_id(id)
  return true
 if action.begins_with("heart_start_"):
  if id != world.HOST or world.participation.active():
   world.tell(id, "The host restores Garden technologies at the Heart between expeditions.")
   return true
  var tech := action.trim_prefix("heart_start_")
  # A valid request at the Heart is also a direct interaction with it.
  if Heart.enabled(tech) and Growth.can_awaken(world, id):
   if not Growth.awaken(world, id) or not world.persistence_session.can_write():
    return true
  if not world.at_heart(player):
   world.tell(id, "The host restores Garden technologies at the Heart between expeditions.")
   return true
  var refusal: String = world.progress.heart.requirements(world.progress, tech)
  world.tell(id, refusal if not refusal.is_empty() else world.run_heart_save(world.progress.heart.purchase.bind(world.progress, tech)))
  return true
 # Legacy Garden commands share the current crop and offering authorities.
 match action:
  "expand_plot":
   world.tell(id,"Select a planting-bed node in Heart / Knowledge to begin its research.")
   return true
  "donate":
   if not Participation.is_wild(player) and world.at_heart(player): world.donate_part(id,player)
   return true
  "select_donation":
   if world.at_heart(player):
    player.donation_choice=world.next_part(world.selected_donation(player),world.seed_reserve(player).parts,Parts.EMPTY,false)
   return true
  "flower":
   var slot: int=world.nearby_plot(player.pos)
   if slot>=0: world.cultivation.harvest_seeds(id,slot)
   return true
  "craft":
   if not Participation.is_wild(player):
    var slot: int=world.nearby_plot(player.pos)
    if slot>=0:
     if world.progress.plots[slot].species<0: world.show_planting_picker(id,slot)
     return true
 return false
