extends RefCounted
## Expedition identity and shared extraction settlement on the existing Progress owner.
const State=preload("res://garden_return_state.gd")

## A frozen receipt identity remains meaningful after its peer is released.
## This value is not another authoritative actor or participation record.
class Member extends RefCounted:
 var _actor: String
 var _run: String
 var _participating: bool
 func _init(actor_id: String, run_id: String, in_expedition: bool) -> void:
  _actor=actor_id;_run=run_id;_participating=in_expedition
 func actor() -> String:return _actor
 func run() -> String:return _run
 func participating() -> bool:return _participating

static func _state(progress: RefCounted) -> Dictionary:
 if progress.garden_interactions.get("version",1)!=1:return {}
 if not progress.garden_interactions.has("returns"):progress.garden_interactions=State.initialize(progress.garden_interactions)
 var value=progress.garden_interactions.get("returns",{})
 return value if State.usable(value) else {}
static func state(progress: RefCounted) -> Dictionary:return _state(progress).duplicate(true)
static func begin(progress: RefCounted) -> void:
 var value:=_state(progress)
 if not value.is_empty():State.begin(value)
static func join(progress: RefCounted, actor: String) -> String:
 var value:=_state(progress)
 if value.is_empty() or value.active.is_empty():return ""
 State.join(value,actor)
 return str(value.active.id)
static func extraction_reward(clears: int) -> int:
 # Count only completed blocks of six, retaining exact integer arithmetic.
 @warning_ignore("integer_division")
 var blocks := maxi(0,clears) / 6
 return 0 if blocks == 0 else 2 + 4 * (blocks - 1)

static func settle_extraction(progress: RefCounted, member: Member, clears: int, guardians: Array) -> int:
 var return_state := _state(progress)
 if return_state.is_empty() or member==null or not member.participating(): return 0
 var run: Dictionary = return_state.active
 if run.get("id","") != member.run() or run.get("closed",true): return 0
 var actor: Dictionary = run.members.get(member.actor(),{})
 if actor.is_empty() or actor.status != "": return 0
 var previous := int(run.get("extraction_knowledge",0))
 var gain := maxi(0,extraction_reward(clears) - previous)
 run.extraction_knowledge = previous + gain
 progress.knowledge += gain
 # Like Knowledge, a guardian record can come home with the first extractor.
 var recorded: Array = run.get("extracted_guardians",[0,0,0])
 for site in progress.Campaign.BIOME_COUNT:
  var count := int(guardians[site])
  if count > int(recorded[site]):
   var increment := [0,0,0]
   increment[site] = count - int(recorded[site])
   progress.campaign.record_guardian_memories(1 << site,increment)
   progress.campaign.record_clear(site)
   recorded[site] = count
 run.extracted_guardians = recorded
 return gain

static func outcome(progress: RefCounted, member: Member, status: String) -> void:
 var value:=_state(progress)
 if not value.is_empty() and member!=null:State.outcome(value,member.actor(),member.run(),status)
