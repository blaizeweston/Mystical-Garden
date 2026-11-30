extends RefCounted
const Catalog=preload("res://garden_growth_catalog.gd")
## Replicated event kinds and acknowledgements. Version 2 adds frontier expansion playback.
const NETWORK_VERSION := 3
const LIMIT:=64
const RETIRED_TECH := ["rift_hook","infusion","flowering","living_conduit","clearing_2","clearing_3","spore_bench","living_archive","memory_grove","memory_mire","memory_hollow"]
static func snapshot(owner: RefCounted) -> Dictionary:
 return {"tech":owner.heart.unlocked.duplicate(),"development":owner.heart.development(owner),"phase":owner.heart.phase(owner),"level":Catalog.level(owner.knowledge,int(owner.veilcap_discovered)+owner.heart.clearing_bonus())}
static func load_history(data: Dictionary,owner: RefCounted) -> Dictionary:
 var result:=initialize(data,snapshot(owner))
 if result.get("version",1)!=1 or not result.get("growth") is Dictionary or result.growth.get("version")!=1:return result
 var growth: Dictionary=result.growth
 if growth.get("baseline") is Dictionary and growth.baseline.get("tech") is Array:
  for retired in RETIRED_TECH: growth.baseline.tech.erase(retired)
 if growth.get("events") is Array:
  # Keep sequence numbers and per-viewer acknowledgements for surviving events.
  growth.events=growth.events.filter(func(event):return not (event is Dictionary and event.get("technology") in RETIRED_TECH))
 return result
# Keep legacy history and receipt numbers while closing the replaced visual milestones.
static func settle_legacy_heart(growth: Dictionary, phase: int, development: int) -> void:
 growth.baseline.phase=phase
 growth.baseline.development=development
 for event in growth.get("events",[]):
  if not event is Dictionary:continue
  if event.get("kind")=="heart":event.legacy_heart_settled=true
  if event.has("from_phase"):event.from_phase=phase
  if event.has("to_phase"):event.to_phase=phase

static func initialize(data: Dictionary,current: Dictionary) -> Dictionary:
 var result:=data.duplicate(true)
 if int(result.get("version",1))!=1:return result
 if not result.has("growth"):result.growth={"version":1,"sequence":0,"baseline":current.duplicate(true),"events":[],"seen":{}}
 return result
static func prepare(owner: RefCounted) -> Dictionary:
 var current:=snapshot(owner);var result:=initialize(owner.garden_interactions,current)
 if result.get("version",1)!=1 or not result.growth is Dictionary or result.growth.get("version",0)!=1:return result
 var state: Dictionary=result.growth
 if not state.get("baseline",current) is Dictionary:return result
 var before: Dictionary=state.get("baseline",current)
 if not before.get("tech") is Array or not before.get("phase") is int or not before.get("level") is int or not state.get("events") is Array or not state.get("seen") is Dictionary:return result
 var added: Array=[]
 var walking:=before.duplicate(true)
 for id in current.tech:
  if id!="heart" and not before.tech.has(id) and Catalog.Heart.enabled(id):
   var next:=current.duplicate(true);next.tech=walking.tech.duplicate();next.tech.append(id)
   added.append(Catalog.describe(id,walking,next));walking=next
 if added.is_empty() and int(current.phase)>int(before.phase):added.append(Catalog.describe("",before,current))
 # Return discoveries now reveal their permanent art directly from the saved
 # discovery ledger. Existing event history is retained, but no new camera
 # sequence or per-viewer acknowledgement is required.
 for event in added:
  _append_event(state,event)
 while state.events.size()>LIMIT:state.events.pop_front()
 state.baseline=current
 return result

# Called inside the same guarded transaction that saves the purchased land and root.
static func record_expansion(owner: RefCounted, number: int, direction: String) -> bool:
 var data:=prepare(owner)
 var growth: Dictionary=data.get("growth",{}) if data.get("growth") is Dictionary else {}
 if data.get("version",1)!=1 or growth.get("version")!=1 or not growth.get("events") is Array or not growth.get("seen") is Dictionary:return false
 _append_event(growth,{"kind":"expansion","expansion":number,"name":"The Garden expands · "+direction})
 if growth.events.size()>LIMIT:growth.events.pop_front()
 owner.garden_interactions=data
 return true

static func _append_event(state: Dictionary,event: Dictionary) -> void:
 state.sequence=int(state.get("sequence",0))+1
 event.sequence=state.sequence
 state.events.append(event)
