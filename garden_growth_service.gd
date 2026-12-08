extends RefCounted

const Session = preload("res://network_session.gd")

const Participation = preload("res://expedition_participation.gd")
const Tx=preload("res://game_transaction.gd")
const State=preload("res://garden_growth_state.gd")
static func identity(game: Node,id: int) -> String:
 return game.local_character.identity if id==game.HOST else str(Session.inventory_owner(game.players.get(id,{})))
static func register(game: Node,id: int) -> bool:
 if not game.multiplayer.is_server() or not game.players.has(id) or not Session.ready_for(game.players[id],false):return false
 # A title-screen guest has no local world to initialize or save.
 if game.network_session.joined_from_title() and not game.slot_claimed:return false
 var who:=identity(game,id)
 if who.is_empty(): return false
 var growth: Variant=game.progress.garden_interactions.get("growth")
 if growth is Dictionary and growth.get("seen") is Dictionary and growth.seen.has(who): return true
 var result=Tx.run_gameplay(game,Tx.Scope.PAIR,register_receipt.bind(game,who))
 return (result.completed or Tx.committed(result.persistence)) and result.value==true

# Registration also runs inside the host's guarded admission transaction.
static func register_receipt(game: Node,who: String) -> bool:
 var data:=State.initialize(game.progress.garden_interactions,State.snapshot(game.progress))
 if who.is_empty() or data.get("version",1)!=1 or not data.get("growth") is Dictionary or data.growth.get("version",0)!=1 or not data.growth.get("seen") is Dictionary:return false
 if not data.growth.seen.has(who): data.growth.seen[who]=int(data.growth.sequence)
 game.progress.garden_interactions=data
 return true
# The durable grant is independent of viewing. Only the initiating live peer binding
# receives the short opening scene. A restart or a new binding sees the settled layout.
static func awakening_active(game: Node,id: int) -> bool:
 var cue: Dictionary=game.get_meta("heart_awakening_view",{})
 return cue.get("peer",0)==id and cue.get("binding") == game.network_session.binding(id) and Time.get_ticks_msec()<int(cue.get("until",0))

static func can_awaken(game: Node, id: int) -> bool:
 if not game.multiplayer.is_server() or game.progress.heart.awakened or not game.players.has(id):
  return false
 var actor: Dictionary = game.players[id]
 return Session.ready_for(actor) and not Participation.is_wild(actor) and not game.PlayerLifecycle.fallen(actor) \
  and not game.participation.active() and actor.pos.distance_to(game.Stage.HEART) <= 1.7 and game.persistence_session.can_write()

static func awaken(game: Node,id: int) -> bool:
 if not can_awaken(game, id): return false
 var result:=Tx.run_gameplay(game,Tx.Scope.GARDEN,func():
  var history:=State.initialize(game.progress.garden_interactions,State.snapshot(game.progress))
  if not history.get("growth") is Dictionary or not history.growth.get("events") is Array:return false
  if not game.progress.awaken():return false
  history.growth.baseline=State.snapshot(game.progress)
  history.growth.seen[identity(game,id)]=int(history.growth.sequence)
  State._append_event(history.growth,{"kind":"awakening","name":"First Awakening"})
  if history.growth.events.size()>State.LIMIT:history.growth.events.pop_front()
  game.progress.garden_interactions=history
  return true)
 if not (result.completed or Tx.committed(result.persistence)) or result.value!=true:
  if not result.notice.is_empty():game.tell(id,result.notice)
  return false
 game.set_meta("heart_awakening_view",{"peer":id,"binding":game.network_session.binding(id),"until":Time.get_ticks_msec()+15000})
 game.stage.experimental_garden.sync_inventory()
 game.stage.update_heart_progress(game.heart_state())
 game.tell(id,Tx.feedback_text(game,"The Heart awakens. Its roots lead to the Garden beds, Altar, Archive and Wilds gate."))
 preload("res://diagnostic_journal.gd").event("garden","heart_awakened",{"actor":id,"sequence":game.progress.garden_interactions.growth.sequence})
 return true

static func projection(game: Node,id: int) -> Dictionary:
 if not game.multiplayer.is_server():return game.players.get(id,{}).get("garden_interactions",{}).get("growth",{})
 if game.progress.garden_interactions.get("version",1)!=1:return {}
 var raw=game.progress.garden_interactions.get("growth",{})
 if not raw is Dictionary or raw.get("version",0)!=1 or not raw.get("seen") is Dictionary or not raw.get("events") is Array:return {}
 var data: Dictionary=raw
 var who:=identity(game,id);var pending: Array=[];var seen: int=int(data.get("seen",{}).get(who,int(data.get("sequence",0))))
 for event in data.get("events",[]):
  # Historical return scenes are inert. Keep their original sequence/history
  # and allow later eligible events to advance the viewer watermark normally.
  if event is Dictionary and event.get("legacy_heart_settled",false):continue
  if event is Dictionary and event.get("kind")=="awakening" and not awakening_active(game,id):continue
  if event is Dictionary and event.get("kind","")!="return" and int(event.get("sequence",0))>seen:pending.append(event.duplicate(true))
 return {"version":1,"pending":pending,"history":data.get("events",[]).duplicate(true),"seen":seen,"ready":not game.participation.active() and game.participation.travel_kind().is_empty()}
static func acknowledge(game: Node,id: int,payload: String) -> bool:
 if not game.multiplayer.is_server() or not game.players.has(id) or not Session.ready_for(game.players[id],false) or Participation.is_wild(game.players[id]) or not payload.is_valid_int():return false
 var projection_data:=projection(game,id);var sequence:=int(payload)
 if sequence<=int(projection_data.get("seen",0)):return true
 if projection_data.get("pending",[]).is_empty() or int(projection_data.pending[0].sequence)!=sequence:return false
 var result:=Tx.run_gameplay(game,Tx.Scope.PAIR,func():
  game.progress.garden_interactions.growth.seen[identity(game,id)]=sequence
  return true)
 if (result.completed or Tx.committed(result.persistence)) and result.value==true and projection_data.pending[0].get("kind")=="awakening":game.remove_meta("heart_awakening_view")
 if result.completed and result.value==true:
  preload("res://diagnostic_journal.gd").event("garden","growth_acknowledged",{"actor":id,"sequence":sequence})
 elif not result.notice.is_empty():
  game.tell(id,result.notice)
 return (result.completed or Tx.committed(result.persistence)) and result.value==true
