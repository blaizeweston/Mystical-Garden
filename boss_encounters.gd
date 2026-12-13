extends RefCounted
# Expedition-only threats. Decisions are cached by encounter and survive combat resets.
const FIRST_FLOOR=10
const CHANCE=0.025
const Catalog=preload("res://enemy_catalog.gd")
const Lair=preload("res://boss_lair_fights.gd")
const Phases=preload("res://boss_phase_fights.gd")
const Orchard=preload("res://orchard_moves.gd")
const Bloom=preload("res://bloom_moves.gd")
const Matriarch=preload("res://matriarch_moves.gd")
const Drowned=preload("res://drowned_moves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const ExpandingWaves=preload("res://enemy_expanding_waves.gd")
const RunnerPaths=preload("res://enemy_runner_paths.gd")
static func choose(floor_number: int,seed_value: int,used: Array) -> int:
 if floor_number<FIRST_FLOOR: return -1
 var preview=preload("res://combat_balance_preview.gd")
 if preview.playtest and floor_number==preview.ORCHARD_FLOOR and not used.has(Lair.Routes.ORCHARD):
  return Lair.Routes.ORCHARD
 var random=RandomNumberGenerator.new();random.seed=seed_value+floor_number*104729
 if random.randf()>=CHANCE: return -1
 var pool: Array=[]
 for kind in Catalog.all().size():
  if Catalog.get_kind(kind).get("boss",false) and not used.has(kind): pool.append(kind)
 return -1 if pool.is_empty() else int(pool[random.randi_range(0,pool.size()-1)])
static func prepare(game: Node) -> void:
 var key=str(game.participation.floor())
 if not game.boss_floors.has(key):
  var kind=choose(game.participation.floor(),game.participation.seed(),game.used_bosses)
  game.boss_floors[key]=kind
  if kind>=0: game.used_bosses.append(kind)
 game.tactics.begin_boss(int(game.boss_floors[key]))
 if game.tactics.boss_kind==Lair.Routes.ORCHARD:preload("res://orchard_fight.gd").prepare(game)
 if game.tactics.boss_kind==Bloom.KIND:preload("res://bloom_fight.gd").prepare(game)
 if game.tactics.boss_kind==Matriarch.KIND:preload("res://matriarch_fight.gd").prepare(game)
 if game.tactics.boss_kind==Drowned.KIND:preload("res://drowned_fight.gd").prepare(game)
 game.enemy_hazards.clear()
static func phase(game: Node) -> int:
 return game.Life.Vitals.boss_phase(game.encounter.hp(-1),game.encounter_health())
static func tick(game: Node,delta: float,now: int) -> void:
 if game.encounter.hp(-1)<=0: return
 if Orchard.modern(game):
  preload("res://orchard_fight.gd").tick(game,delta,now)
  return
 if Bloom.modern(game):
  preload("res://bloom_fight.gd").tick(game,delta,now)
  return
 if Matriarch.modern(game):
  preload("res://matriarch_fight.gd").tick(game,delta,now)
  return
 if Drowned.modern(game):
  preload("res://drowned_fight.gd").tick(game,delta,now)
  return
 var lair:=Lair.Routes.supports(game.tactics.boss_kind)
 if lair and game.tactics.engaged:Lair.observe(game,now)
 if game.tactics.boss_kind==Phases.NEST:Phases.observe_brood(game,now)
 if game.tactics.winding_up:
  if now>=game.tactics.strike_at:
   game.tactics.resolve_attack_from(-1,resolve.bind(game,now))
  return
 if now<game.tactics.stagger_until: return
 var target=game.Director.target(game,game.tactics.position,game.tactics.memory,now)
 if target==0: return
 var victim: Vector3=game.players[target].pos
 if not game.tactics.engaged and game.tactics.position.distance_to(victim)>12: return
 game.tactics.engaged=true
 var definition: Dictionary=game.Enemies.get_kind(game.tactics.boss_kind)
 var next_phase=phase(game)
 if Phases.supports(game.tactics.boss_kind):
  if Phases.advance_phase(game,next_phase,now):return
 elif next_phase!=game.tactics.boss_phase:
  game.tactics.boss_phase=next_phase
  if lair:Lair.begin_phase(game,next_phase,now)
 if now<game.tactics.ready_at: return
 var next_move: String=definition.moves[game.tactics.boss_moves%definition.moves.size()]
 var reach:=float(definition.range)
 var distance: float=game.tactics.position.distance_to(victim)
 var remote_lair_cast:=lair and next_move=="grasping_pool" and Lair.adaptive(game,target,"bank")
 if game.tactics.boss_kind==Lair.Routes.ORCHARD:
  next_move=Orchard.next_move(definition.moves,game.tactics.boss_phase,game.tactics.boss_moves,int(game.tactics.memory.get("orchard_phase_start",0)))
  remote_lair_cast=next_move=="root_sweep" and Lair.adaptive(game,target,"outer")
  if not remote_lair_cast and distance>Orchard.reach(next_move,game.tactics.boss_phase):
   next_move="falling_fruit"
  reach=Orchard.reach(next_move,game.tactics.boss_phase)
 if not remote_lair_cast and distance>reach and (now>=game.tactics.rooted_until or game.tactics.boss_kind==Lair.Routes.ORCHARD):
  if now>=game.tactics.rooted_until:
   game.tactics.position=game.Director.navigate(game,game.tactics.position,victim,float(definition.speed)*delta*preload("res://frost_combat.gd").motion_scale(game.tactics.memory,now,true))
  return
 if lair:
  if not Lair.commit(game,next_move,target,now) and game.tactics.boss_kind==Lair.Routes.ORCHARD and next_move!="falling_fruit" and distance<=Orchard.reach("falling_fruit",game.tactics.boss_phase):
   Lair.commit(game,"falling_fruit",target,now)
  return
 if Phases.supports(game.tactics.boss_kind):
  Phases.commit(game,next_move,target,now)
## Committed botanical pool warnings reserve their own slots until release or
## interruption. The existing roster (including savepoints) owns reservations.
static func free_hazard_slots(game: Node) -> int:
 var reserved:=0
 if game.tactics.winding_up and game.encounter.hp(-1)>0:
  var plan: Dictionary=game.tactics.memory.get("lair_plan",game.tactics.memory.get("phase_plan",{}))
  reserved=plan.get("areas",[]).size()
 for slot in game.encounter.scout_count():
  if not game.encounter.alive(slot): continue
  var body: Dictionary=game.encounter.scout(slot)
  if int(body.get("windup",0))>0:
   var capture:Dictionary=body.get("attack",{}).get("framework_release",{})
   # Historical botanical commitments contain only hazard spot points.
   # New direct damage spots explicitly reserve no hazard capacity.
   reserved+=int(capture.get("hazard_slots",capture.get("points",PackedVector2Array()).size()))
 return maxi(0,32-reserved-game.enemy_hazards.size())

static func hazard(game: Node,point: Vector3,radius: float,now: int,duration: int,kind: String,delay: int=900,
 damage: float=1.0,boss_move: String="",commitment: Dictionary={},authored_scale: float=1.0) -> void:
 if free_hazard_slots(game)<=0: return
 game.enemy_hazard_serial+=1
 var hit: float=game.Director.Balance.hazard_hit(game,kind,damage,boss_move)*authored_scale
 var entry := {"id":game.enemy_hazard_serial,"point":point,"radius":radius,"activate":now+delay,"until":now+delay+duration,"next":now+delay,"kind":kind,"damage":hit}
 if not commitment.is_empty(): entry.source_commitment=commitment.duplicate()
 game.enemy_hazards.append(entry)
static func resolve(game: Node,now: int) -> void:
 var damage: float=game.Director.Balance.boss_hit(game,game.Enemies.get_kind(game.tactics.boss_kind),"root_sweep" if game.tactics.attack_mode=="orchard_spin" else game.tactics.attack_mode)
 game.tactics.winding_up=false
 var recovery:=maxi(900,int(game.Enemies.get_kind(game.tactics.boss_kind).recovery)-game.tactics.boss_phase*250)
 if game.tactics.boss_kind==Lair.Routes.ORCHARD:
  var orchard_plan: Dictionary=game.tactics.memory.get("lair_plan",{})
  recovery=int(orchard_plan.get("recovery",recovery)) if Orchard.modern(game) else int(orchard_plan.get("follow_ms",recovery))
 game.tactics.ready_at=now+recovery+game.tactics.recovery_bonus
 game.tactics.recovery_bonus=0
 var plan: Dictionary=game.tactics.memory.get("lair_plan",game.tactics.memory.get("phase_plan",{}))
 var epoch: int=game.participation.epoch()
 if Orchard.modern(game):
  game.tactics.memory.erase("lair_plan")
  preload("res://orchard_fight.gd").resolve(game,plan,now,damage)
 elif Lair.Routes.supports(game.tactics.boss_kind):
  game.tactics.memory.erase("lair_plan")
  Lair.resolve(game,plan,now,damage)
 elif Phases.supports(game.tactics.boss_kind):
  game.tactics.memory.erase("phase_plan")
  Phases.resolve(game,plan,now,damage)
 if epoch==game.participation.epoch():
  game.tactics.ready_at=preload("res://oracle_omens.gd").release_attack(game.tactics.memory,plan,game.tactics.ready_at)

static func tick_hazards(game: Node,now: int) -> void:
 if game.enemy_hazards.is_empty(): return
 if game.encounter.hp(-1)<=0 and game.tactics.boss_kind>=0: game.enemy_hazards.clear();return
 var floor_hits := Hits.for_world(game)
 for entry in game.enemy_hazards.duplicate():
  if not floor_hits.source_is_current(): return
  if preload("res://orchard_hazards.gd").owns(entry):
   if not ExpandingWaves.present(game,entry):continue
   if not preload("res://orchard_hazards.gd").tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  if preload("res://bloom_hazards.gd").owns(entry):
   if not ExpandingWaves.present(game,entry):continue
   if not preload("res://bloom_hazards.gd").tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  if preload("res://matriarch_hazards.gd").owns(entry):
   if not ExpandingWaves.present(game,entry):continue
   if not preload("res://matriarch_hazards.gd").tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  if preload("res://drowned_hazards.gd").owns(entry):
   if not ExpandingWaves.present(game,entry):continue
   if not preload("res://drowned_hazards.gd").tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  if entry.get("kind","")==ExpandingWaves.KIND:
   if not ExpandingWaves.present(game,entry):continue
   if not ExpandingWaves.tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  if entry.get("kind","")==RunnerPaths.KIND:
   if not ExpandingWaves.present(game,entry):continue
   if not RunnerPaths.tick(game,entry,now):ExpandingWaves.retire(game,entry)
   if game.persistence_session.is_blocked():return
   continue
  var once:bool=entry.get("impact_once",false)
  if not once and now>=int(entry.until): game.enemy_hazards.erase(entry);continue
  var commitment: Dictionary = entry.get("source_commitment",{})
  if not commitment.is_empty() and not Hits.commitment_is_current(game,commitment):
   game.enemy_hazards.erase(entry);continue
  if now<int(entry.next): continue
  if once:
   # Claim before outcome callbacks. A late frame must not skip the
   # committed arrival, and later entrants cannot replay this sample.
   game.enemy_hazards.erase(entry)
   if entry.has("lob_flight"):
    preload("res://enemy_move_feedback.gd").release(game,"spore_impact",entry.point,entry.point,float(entry.radius),Color("#d38cff"))
    game.Journal.event("combat","nightbloom_lob_impact",{"actor":int(commitment.get("token",-1)),"hazard":int(entry.id),"floor":game.participation.floor(),"scheduled_ms":int(entry.activate),"sample_ms":now})
  else:
   entry.next=now+1000
  var hits := floor_hits if commitment.is_empty() else Hits.for_commitment(game,commitment)
  hits.area(entry.point,float(entry.radius),now,float(entry.damage),700 if str(entry.kind) in ["nest","lair_pool","web"] else 0,false)
static func hints(game: Node) -> Array:
 var now:=preload("res://combat_clock.gd").now()
 var result:=preload("res://orchard_fight.gd").hints(game,now) if Orchard.modern(game) else Lair.hints(game,now)
 if Bloom.modern(game):result.append_array(preload("res://bloom_fight.gd").hints(game,now))
 elif Matriarch.modern(game):result.append_array(preload("res://matriarch_fight.gd").hints(game,now))
 elif Drowned.modern(game):result.append_array(preload("res://drowned_fight.gd").hints(game,now))
 else:result.append_array(Phases.hints(game,now))
 for entry in game.enemy_hazards:
  if preload("res://orchard_hazards.gd").owns(entry):
   if preload("res://orchard_hazards.gd").valid(entry):
    var orchard_hint:=preload("res://orchard_hazards.gd").hint(entry,now)
    if not orchard_hint.is_empty():result.append(orchard_hint)
   continue
  if preload("res://bloom_hazards.gd").owns(entry):
   if preload("res://bloom_hazards.gd").valid(entry) and preload("res://bloom_hazards.gd").current_source(game,entry):
    var bloom_hint:=preload("res://bloom_hazards.gd").hint(entry,now)
    if not bloom_hint.is_empty():result.append(bloom_hint)
   continue
  if preload("res://matriarch_hazards.gd").owns(entry):
   if preload("res://matriarch_hazards.gd").valid(entry):result.append(preload("res://matriarch_hazards.gd").hint(entry,now))
   continue
  if preload("res://drowned_hazards.gd").owns(entry):
   if preload("res://drowned_hazards.gd").valid(entry):result.append(preload("res://drowned_hazards.gd").hint(entry,now))
   continue
  if entry.get("kind","")==ExpandingWaves.KIND:
   if ExpandingWaves.valid(entry):result.append(ExpandingWaves.hint(entry,now))
   continue
  if entry.get("kind","")==RunnerPaths.KIND:
   if RunnerPaths.valid(entry):
    var runner_hint:=RunnerPaths.hint(entry,now)
    var owner:Dictionary=entry.source_commitment
    # A released ground path never follows a moving or replacement body.
    if game.encounter.alive(int(owner.slot),int(owner.token)) and game.encounter.position(int(owner.slot)).distance_to(entry.point)<.18 and int(runner_hint.runner_phase)<4:
     runner_hint.runner_actor=int(owner.slot)
    result.append(runner_hint)
   continue
  var at: Vector3=entry.point
  var hint: Dictionary={"id":-1000-int(entry.id),"role":"hazard","from":[at.x,0,at.z],"to":[at.x,0,at.z],"radius":entry.radius,"active":now>=int(entry.activate)}
  if str(entry.kind).begins_with("lair_"):
   hint.lair="water" if entry.kind in ["lair_tide","lair_pool"] else "root"
   if entry.kind==Lair.FRUIT_KIND:hint.lair="fruit"
   if not hint.active:hint.remaining=maxf(0.0,(int(entry.activate)-now)*.001)
  if entry.kind=="nest" or entry.kind=="bloom_spores":
   hint.lair="memory" if entry.kind=="bloom_spores" else "nursery"
   if not hint.active:hint.remaining=maxf(0.0,(int(entry.activate)-now)*.001)
  var regular: Dictionary=preload("res://enemy_move_feedback.gd").HAZARDS.get(entry.kind,{})
  if not regular.is_empty():
   hint.hazard_kind=entry.kind
   if not hint.active:
    hint.cue=regular.label
    hint.remaining=maxf(0.0,(int(entry.activate)-now)*.001)
  if entry.kind=="spores" and entry.has("blight_flight"):
   var flight:Dictionary=entry.blight_flight
   var mouth:Vector3=flight.from
   var age:int=now-int(entry.activate)+int(flight.ms)
   hint.blight_origin=[mouth.x,mouth.y,mouth.z]
   hint.blight_phase=clampf(float(age)/maxi(1,int(flight.ms)),0.,1.)
   var source:Dictionary=entry.get("source_commitment",{})
   var slot:int=int(source.get("slot",-2))
   if slot>=-1 and game.encounter.alive(slot,int(source.get("token",-1))):
    hint.blight_actor=slot;hint.blight_age=age*.001
  preload("res://enemy_move_feedback.gd").spore_flight_hint(entry,hint,now)
  if hint.get("hazard_kind","")=="nightbloom_lob" and entry.lob_flight.has("side"):
   var source:Dictionary=entry.get("source_commitment",{})
   var slot:int=int(source.get("slot",-2))
   if slot>=-1 and game.encounter.alive(slot,int(source.get("token",-1))):
    hint.lob_actor=slot;hint.lob_side=int(entry.lob_flight.side)
    hint.lob_age=float(hint.flight_phase)*float(entry.lob_flight.ms)*.001
  preload("res://enemy_move_feedback.gd").runner_hint(entry,hint,now)
  preload("res://cinderbole_view_hints.gd").ember_hint(game,entry,hint,now)
  result.append(hint)
 return result
static func owns_warnings(kind: int) -> bool:
 return Lair.Routes.supports(kind) or Phases.supports(kind)

static func exposed(game: Node, now: int) -> bool:
 return owns_warnings(game.tactics.boss_kind) and now<int(game.tactics.memory.get("lair_open",{}).get("until",0))

static func historical_seed_species(random: RandomNumberGenerator) -> int:
 # Roll tier first: high tiers do not get diluted when low-tier content grows.
 var roll=random.randf();var tier=3 if roll<.25 else 4 if roll<.8 else 5
 var seeds: Array=preload("res://seed_catalog.gd").DEFINITIONS
 var pool: Array=[]
 for i in seeds.size():
  if int(seeds[i].tier)==tier: pool.append(i)
 return int(pool[random.randi_range(0,pool.size()-1)]) if not pool.is_empty() else 0

static func warning_width(game: Node) -> float:
 if game.tactics.attack_mode=="memory_lance": return .8+(.7 if game.enemy_mutations&game.Enemies.REACH else 0.0)
 if game.tactics.attack_mode in ["root_sweep","remembered_rend"]: return 1.1+game.tactics.boss_phase*.2
 return 1.2
static func warning_radius(game: Node) -> float:
 if game.tactics.attack_mode=="memory_lance":return 1.4
 if game.tactics.attack_mode in ["root_sweep","remembered_rend"]:return game.tactics.active_radius*.5
 if game.tactics.attack_mode in ["orchard_march","drowned_surge","matriarch_lunge"]:return game.tactics.active_radius*.7
 return game.tactics.active_radius
