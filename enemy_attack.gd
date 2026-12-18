extends RefCounted
## A host-owned move locks the same geometry used by resolution and warning projection.
const Catalog = preload("res://enemy_catalog.gd")
const Variants = preload("res://enemy_variants.gd")
const Support = preload("res://enemy_support.gd")
const SkillResponses = preload("res://enemy_skill_responses.gd")
const PILGRIM_SWEEP := 2.25
const VAULT_ID := "cover_vault"
const VAULT_ROLES := ["swipe", "charge", "pounce", "skirmish"]
const VAULT_WINDUP := 1000
const CONTACT_PADDING := preload("res://enemy_attack_hits.gd").CONTACT_PADDING
const SCOUT_COMMIT := &"scout_commit"
const REQUIRES_SCOUT_COMMIT := &"requires_scout_commit"

static func vault_target(game: Node, actor: Dictionary, target: Vector3) -> Vector3:
 var role: String = Catalog.get_kind(actor.kind).role
 if game.participation.floor() < 3 or not (int(actor.mutations) & Catalog.MOBILITY) or role not in VAULT_ROLES:
  return Vector3.INF
 # A mobile gate elite can still cross actual cover when its signature lacks a clear approach.
 if not actor.get("gate_elite",false) and not str(actor.get("variant","")).is_empty():
  return Vector3.INF
 var origin: Vector3 = actor.pos
 var distance := origin.distance_to(target)
 var landing := origin.move_toward(target, minf(3.0, distance))
 return landing if distance > 1.5 and game.can_vault(origin, landing) else Vector3.INF


static func attack_sight(field: RefCounted, from: Vector3, to: Vector3, mode: String) -> bool:
 return field.combat_sight(from,to) if mode=="volley" else field.clear_line(from,to)

static func aim(game: Node, actor: Dictionary, role: String, player: int) -> Vector3:
 var kind:=int(actor.kind)
 var variant: String=actor.get("variant","")
 if role in ["charge","pounce","volley","artillery","snare","lure","swipe"] or kind in [7,11,19]:
  var lead:=.28 if role in ["volley","artillery","snare"] else .18
  if kind==14:lead=.25
  if kind==4:lead=.35 if variant=="leading_pounce" else .12
  return game.Director.predict(game,player,lead)
 return actor.pos

static func plan(game: Node, actor: Dictionary, mode: String, target: Vector3) -> Dictionary:
 var origin: Vector3 = actor.pos
 var landing := target
 var kind := int(actor.kind)
 var variant: String=actor.get("variant","")
 var via:=Vector3.INF
 var role:=mode
 var span_value:=0.0
 var recovery_bonus:=0
 if variant in ["angled_charge","wide_flank"] and not actor.get("approach_used",false):
  variant=""
 if mode=="charge" and variant=="cutoff_charge":
  var cutoff:=Variants.cutoff(game,origin,target,int(actor.route))
  if cutoff.is_equal_approx(target):variant=""
  else:landing=cutoff
 var radius := 0.95 if mode == "desperate" else Catalog.radius(kind, int(actor.mutations))
 var width := maxf(0.75, radius * 0.65)
 if mode in ["charge", "pounce"]:
  landing = game.battlefield.dash(origin, landing)
 if kind==0 and mode=="swipe":
  role="enemy_sweep";span_value=PILGRIM_SWEEP+(.24 if actor.get("gate_elite",false) else 0.0)
 if kind==1 and mode=="volley" and actor.get("gate_elite",false):
  radius+=.16
 if kind==2 and mode=="charge":recovery_bonus=300
 if kind==4 and mode=="pounce":recovery_bonus=280
 if kind==13 and mode=="charge":
  role="burrow";recovery_bonus=500
  if variant=="bent_seam":
   via=Variants.seam(game,origin,target,int(actor.route))
   if via.is_finite():landing=target
   else:variant=""
 if mode == "charge" and kind in [13, 17]:
  width = 0.8 if kind == 13 else 0.85
  radius = 1.0 if kind == 13 else 1.25
 if mode in ["swipe", "stomp", "skirmish", "chant", "shepherd", "brood", "desperate"]:
  landing = origin
 if kind == 19 and mode == "shepherd":
  radius = 4.6;role="stomp"
 var spots: Array[Vector3]=[]
 var spot_radius:=.7
 var patches: Array[Vector3]=[]
 if kind==14 and mode=="snare":
  if variant=="split_web" and origin.distance_to(landing)>=3.7:
   spots=Variants.spread(game,origin,origin.lerp(landing,.57),[Vector2(-1.6,-.65),Vector2(-1.6,.65),Vector2(1.6,-.65),Vector2(1.6,.65)],.7)
  if spots.is_empty():
   variant=""
   for index in 4:spots.append(origin.lerp(landing,index/3.0))
 if kind==5 and mode=="snare" and variant=="root_line":
  spot_radius=.94
  spots=Variants.spread(game,origin,landing,[Vector2(-.95,0),Vector2(.95,0)],spot_radius)
  if spots.is_empty():variant=""
 if kind==6 and mode=="artillery":
  radius=1.28
  patches.assign([landing])
  if variant=="offset_spores":
   var side:=1.0 if int(actor.route)%2==0 else -1.0
   var extra:=Variants.spread(game,origin,landing,[Vector2(side*3.2,.25)],radius)
   if extra.is_empty():variant=""
   else:patches.append_array(extra)
 var trail: Array[Vector3]=[]
 if kind==17 and mode=="charge":
  var length:=origin.distance_to(landing)
  var count:=clampi(floori(length/2.1)+1,1,3)
  for index in count:
   trail.append(origin.lerp(landing,float(index)/maxi(1,count-1)))
 var attack: Dictionary={"mode":mode,"variant":VAULT_ID if mode=="vault" else variant,"from":origin,"face":target,
  "to":landing,"via":via,"radius":radius,"width":width,"spots":spots,"spot_radius":spot_radius,"trail":trail,"patches":patches,
  "role":role,"span":span_value,"recovery_bonus":recovery_bonus,"cue":Variants.cue(variant,kind),
  "pulse":1 if kind==1 and mode=="volley" else 0}
 Support.decorate_plan(game,actor,attack,target)
 return attack

static func try_skill_approach(game: Node, actor: Dictionary, target: Vector3, now: int) -> bool:
 var mode: String = SkillResponses.APPROACH.get(actor.kind,"")
 if mode.is_empty():return false
 var profile := SkillResponses.ready_profile(game,actor)
 if profile.is_empty():return false
 var move := plan(game,actor,mode,target)
 if not SkillResponses.approach(game,actor,move,target,profile):return false
 lock(game,actor,mode,target,now+SkillResponses.MIN_WINDUP,move)
 return true

static func lock(game: Node, actor: Dictionary, mode: String, target: Vector3, until: int,
  prepared: Dictionary = {}, intent: Dictionary = {}) -> void:
 actor.mode = mode
 actor.attack = prepared if not prepared.is_empty() else plan(game, actor, mode, target)
 if prepared.is_empty():SkillResponses.decorate(game,actor,actor.attack,target)
 actor.blast = actor.attack.to
 actor.windup = maxi(until,preload("res://combat_clock.gd").now()+SkillResponses.MIN_WINDUP) if actor.attack.get("learned",false) else until
 if intent.is_empty():
  actor.erase(REQUIRES_SCOUT_COMMIT)
 else:
  actor[REQUIRES_SCOUT_COMMIT] = true
  actor.attack[SCOUT_COMMIT] = {
   "epoch": int(intent.epoch), "slot": int(intent.slot), "token": int(intent.token),
   "target": int(intent.target), "target_life": int(intent.target_life),
  }
 preload("res://oracle_omens.gd").begin_attack(game,actor,actor.attack,preload("res://combat_clock.gd").now())
 preload("res://wilds_skill_tactics.gd").lock_response(game,actor,actor.attack)
 preload("res://event_audio.gd").enemy(game,actor.attack,false)

## A committed plan is still associated with the same roster member. After contact,
## the source can be defeated by defense effects without redirecting the attack.
static func scout_source_current(roster: RefCounted, attack: Dictionary, epoch: int, require_living: bool = false) -> bool:
 var commit: Dictionary = attack.get(SCOUT_COMMIT, {})
 if commit.is_empty():
  return true
 var slot := int(commit.slot)
 var token := int(commit.token)
 return int(commit.epoch) == epoch and slot >= -1 and token > 0 and roster.spawn_identity(slot) == token \
  and (not require_living or roster.alive(slot, token))

## Claim the original locked geometry before calling any effects. Keep the route
## marker after consumption so that a retry cannot rebuild a synthetic attack.
static func claim_scout_attack(roster: RefCounted, actor: Dictionary, epoch: int, now: int,
  expected_plan: Dictionary = {}, expected_due: int = -1) -> Dictionary:
 var due := int(actor.get("windup", 0))
 if due <= 0 or now < due or (expected_due >= 0 and due != expected_due):
  return {}
 var attack: Dictionary = actor.get("attack", {})
 if not expected_plan.is_empty() and not is_same(attack, expected_plan):
  return {}
 var commit: Dictionary = attack.get(SCOUT_COMMIT, {})
 actor.windup = 0
 actor.erase("attack")
 if commit.is_empty() or attack.get("mode") != actor.mode:
  return {}
 if not scout_source_current(roster, attack, epoch, true) or not is_same(roster.combat_body(int(commit.slot)), actor):
  return {}
 return attack

## Nightbloom reuses the original locked point and source. Its new due time
## belongs to the next pulse, so a callback for the first pulse cannot claim it.
static func rearm_scout_attack(roster: RefCounted, actor: Dictionary, attack: Dictionary,
  epoch: int, due: int) -> bool:
 var commit: Dictionary = attack.get(SCOUT_COMMIT, {})
 if not commit.is_empty():
  if not scout_source_current(roster, attack, epoch, true) or not is_same(roster.combat_body(int(commit.slot)), actor):
   return false
  if int(actor.get("windup", 0)) > 0 or actor.has("attack"):
   return false
 actor.attack = attack
 actor.windup = due
 return true

static func current(game: Node, actor: Dictionary) -> Dictionary:
 var saved: Dictionary = actor.get("attack", {})
 if not saved.is_empty() and saved.mode == actor.mode:
  return saved
 # Synthetic fixtures and legacy direct calls may supply a mode and target.
 return plan(game, actor, str(actor.mode), actor.blast)

## Use the same locked plan for release and warning projection. Scripted
## moves can still supply their own authored geometry through the fallback.
static func scout_hints(roster: RefCounted, epoch: int, now: int, fallback: Callable) -> Array:
 var result: Array = []
 for slot in roster.scout_count():
  if not roster.alive(slot):
   continue
  var actor: Dictionary = roster.scout(slot)
  if actor.has("orchard_wall"):continue
  var due := int(actor.windup)
  if due <= 0:
   continue
  var attack: Dictionary
  if actor.get(REQUIRES_SCOUT_COMMIT, false):
   attack = actor.get("attack", {})
   if attack.get(SCOUT_COMMIT, {}).is_empty() or attack.get("mode") != actor.mode \
     or not scout_source_current(roster, attack, epoch, true):
    continue
  else:
   attack = fallback.call(actor)
  if attack.has("revival"):
   var corpse:Dictionary=attack.revival
   if not roster.can_reanimate(int(corpse.slot),int(corpse.token)) or not roster.position(int(corpse.slot)).is_equal_approx(corpse.point):continue
  if attack.has("manifest_links"):
   # A destroyed or displaced end erases only its own visible warning.
   # Keep the authoritative original capture intact for release/recovery.
   attack=attack.duplicate()
   attack.manifest_links=attack.manifest_links.filter(func(edge):return manifest_end_current(roster,edge.a) and manifest_end_current(roster,edge.b))
  result.append_array(hints(attack, slot, maxf(0, (due-now)/1000.0)))
 return result

static func manifest_end_current(roster:RefCounted,node:Dictionary)->bool:
 var slot:int=roster.framework_game_slot(int(node.slot))
 if not roster.alive(slot,int(node.token)):return false
 var point:Vector3=roster.position(slot)
 return Vector2(point.x,point.z).distance_to(node.point)<=preload("res://mob_sim/abilities/manifestations.gd").EPS

static func hints(attack: Dictionary, id: int, remaining: float) -> Array:
 var from: Vector3 = attack.from
 var to: Vector3 = attack.to
 if attack.mode=="mantle_plant":
  const Screen=preload("res://mob_sim/abilities/directional_screen.gd")
  var direction:=Screen.xz(Vector3(attack.face)-from).normalized()
  var ends:=Screen.endpoints(Screen.xz(from),direction)
  var left:=Vector3(ends[0].x,0,ends[0].y);var right:=Vector3(ends[1].x,0,ends[1].y)
  var curtain:=warning(id,"rally_link",left,right,Screen.THICKNESS*2,Screen.THICKNESS*2,remaining)
  curtain.actor=id;curtain.pose="mantle_plant";curtain.cue=attack.cue;curtain.face=[attack.face.x,0,attack.face.z]
  return [curtain]
 if attack.mode=="mould_rush":
  var width:=float(attack.width)+CONTACT_PADDING
  var rush:=warning(id,"mould_rush",from,to,width,width,remaining)
  rush.actor=id;rush.pose=attack.mode;rush.cue=attack.cue
  rush.front_depth=float(attack.front_depth);rush.face=[to.x,0,to.z]
  return [rush]
 if attack.has("runner_points"):
  const Paths=preload("res://enemy_runner_paths.gd")
  const Runner=preload("res://mob_sim/abilities/runner_path.gd")
  var path:=PackedVector2Array()
  for point in attack.runner_points:path.append(Paths.xz(point))
  var pattern:int=attack.runner_pattern
  var trace:=warning(id,"runner_path",from,to,float(attack.width),float(attack.width),remaining)
  trace.actor=id;trace.pose="runner";trace.face=[path[1].x,0,path[1].y]
  trace.runner_points=Paths.transport(path);trace.runner_pattern=pattern;trace.runner_phase=0;trace.runner_length=Runner.length(path)
  trace.total=maxf(remaining,float(attack.get("presentation_windup_ms",Catalog.get_kind(14).windup))*.001)
  trace.runner_progress=1.0-clampf(remaining/maxf(.001,float(trace.total)),0.,1.)
  trace.cue="Thorn runners · "+Runner.PATTERNS[pattern].capitalize()
  return [trace]
 if attack.has("manifest_links"):
  var links:Array=[]
  for index in attack.manifest_links.size():
   var edge:Dictionary=attack.manifest_links[index]
   var a:=Vector3(edge.a.point.x,0,edge.a.point.y);var b:=Vector3(edge.b.point.x,0,edge.b.point.y)
   var width:=float(attack.width)+CONTACT_PADDING
   var link:=warning(3600+(id+1)*8+index,"wilt_link",a,b,width,width,remaining)
   if index==0:link.actor=id;link.pose="wilt_link";link.face=[attack.face.x,0,attack.face.z];link.cue=attack.cue
   links.append(link)
  return links
 var zones: Array=attack.spots if not attack.spots.is_empty() else attack.patches
 if attack.mode=="husk_ring" and zones.size()==8:
  # The actual overlapping circles form a single ring, not eight damage
  # events or one filled disk. Preserve the real safe middle.
  var ring_radius:=float(attack.radius)
  var ring:=warning(id,"shell_ring",from,from,from.distance_to(zones[0])+ring_radius,ring_radius,remaining)
  ring.actor=id;ring.pose=attack.mode;ring.cue=attack.cue
  ring.face=[attack.face.x,0,attack.face.z]
  ring.total=maxf(remaining,float(attack.get("presentation_windup_ms",850))*.001)
  var direction:Vector3=(Vector3(zones[0])-from).normalized()
  ring.husk_heading=atan2(direction.x,direction.z)
  ring.ring_points=[]
  for at in zones:ring.ring_points.append([at.x,0,at.z])
  return [ring]
 if not zones.is_empty():
  var command_result: Array=[]
  var zone_role: String="volley" if attack.mode=="snare" else "artillery"
  var zone_radius: float=attack.spot_radius if attack.mode=="snare" else attack.radius
  for index in zones.size():
   var affinity_hint:=warning(200+(id+1)*4+index,zone_role,from,zones[index],zone_radius,0.0,remaining)
   var facing_direction: Vector3=attack.face
   affinity_hint.actor=id;affinity_hint.pose=attack.mode;affinity_hint.face=[facing_direction.x,0,facing_direction.z]
   if not attack.patches.is_empty():affinity_hint.field=true
   if index==0:affinity_hint.cue=attack.cue
   if attack.get("framework_release",{}).get("ability","") in ["orchid_artillery","orchid_offset_spores","orchid_spore_fan"]:
    affinity_hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",1600))*.001)
   if attack.cue in ["Spore lob","Spore lob II","Echo bud"]:
    affinity_hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",1100))*.001)
   if index==0 and attack.has("manifest_sites"):affinity_hint.pose="wilt_manifest"
   if attack.mode=="runner":
    affinity_hint.role="hazard";affinity_hint.hazard_kind="thornweft_runner";affinity_hint.active=false
    affinity_hint.from=affinity_hint.to.duplicate()
    affinity_hint.erase("field")
   command_result.append(affinity_hint)
  if attack.has("manifest_sites"):
   for index in attack.manifest_sites.size():
    var at:Vector3=attack.manifest_sites[index]
    var bloom:=warning(3800+(id+1)*8+index,"hatch",from,at,.48,0.0,remaining)
    bloom.cue="Copy bloom"
    command_result.append(bloom)
  return command_result
 var padding := CONTACT_PADDING if attack.role == "charge" else 0.0
 var display_radius:=.54 if attack.role in ["corpse_tether","trophy_grab"] else float(attack.radius)+padding
 var rite_anchor: Dictionary=attack.get("rite_anchor",{})
 var center: Vector3=rite_anchor.get("point",from)
 var warning_to: Vector3=to if rite_anchor.is_empty() else center
 var bent_charge: bool=attack.get("variant")=="antler_hook"
 if bent_charge:warning_to=attack.via
 var display_width:=float(attack.width)+padding
 var hint := warning(id,attack.role,center,warning_to,display_width if bent_charge else display_radius,display_width,remaining)
 hint.actor=id
 if bent_charge:hint.face=[to.x,0,to.z]
 if attack.pulse>0:hint.pulse=attack.pulse
 if attack.cue in ["Stalkling hatch","Split hatch","Scattered hatch","Stalkling lunge"]:
  hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",850 if attack.cue=="Stalkling lunge" else 1500))*.001)
 # Publish the committed beat for observers who missed an earlier warning.
 if attack.mode=="choir_chain":
  var before:=int(attack.get("framework_release",{}).get("chain_before",0))
  hint.pulse=1 if before==0 else 4-before
 hint.pose=attack.role if attack.role in ["burrow","slam"] else attack.mode
 if attack.mode=="bramble_roll":
  hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",750))*.001)
 if attack.mode=="husk_drop":hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",1050))*.001)
 if attack.cue in ["Burning bough","Bark rupture"]:hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",1500))*.001)
 var face: Vector3=attack.face
 if attack.span>0 or attack.mode in ["stomp","shepherd"]:
  hint.face=[face.x,0,face.z]
  hint.span=attack.span
 if attack.via.is_finite():
  var via: Vector3=attack.via
  hint.via=[via.x,0,via.z]
 if attack.variant!="bark_guard":hint.cue=attack.cue
 if attack.mode in ["perch_spring","needle_stab"]:
  hint.total=maxf(remaining,float(attack.get("presentation_windup_ms",880 if attack.mode=="perch_spring" else 620))*.001)
  hint.wicker_side=clampi(int(attack.get("wicker_side",0)),0,1)
  hint.wicker_leap=attack.role=="pounce" and attack.mode!="perch_spring"
 var result: Array=[hint]
 var base:=2000+(id+1)*16
 if attack.has("relay_path"):
  var leg:Dictionary=attack.relay_path
  var branch:=warning(base+14,"enemy_sweep",leg.point,leg.point,float(leg.radius),0.0,remaining)
  branch.face=[leg.face.x,0,leg.face.z];branch.span=float(leg.span);branch.cue="Relay"
  result.append(branch)
  result.append(warning(base+13,"rally_link",from,leg.point,.22,0.0,remaining))
 if attack.has("outer_radius") and attack.role=="slam":
  var outer:=warning(base+15,"rootwrought_wave_preview",to,to,float(attack.outer_radius),0.0,remaining)
  outer.inner=display_radius
  result.append(outer)
 if bent_charge:result.append(warning(base+14,"charge",attack.via,to,display_radius,display_width,remaining))
 if attack.mode=="canopy_shift":result.append(warning(base+13,"rally_link",from,to,.24,0.0,remaining))
 for index in attack.trail.size():
  result.append(warning(400+(id+1)*4+index,"ember_preview",from,attack.trail[index],.85,0.0,remaining))
 if attack.has("follow"):
  result.append(warning(base,"aftershock",from,attack.follow.point,attack.follow.radius,0.0,remaining))
 if not rite_anchor.is_empty():
  result.append(warning(base+13,"rally_link",from,center,.34,0.0,remaining))
 for at in attack.get("hatch",[]):
  result.append(warning(base+result.size(),"hatch",from,at,.72,0.0,remaining))
 if attack.has("flank"):
  result.append(warning(base+4,"rally_link",attack.flank.escort.point,attack.flank.via,.34,0.0,remaining))
 for ally in attack.get("escorts",[]).slice(0,8):
  result.append(warning(base+result.size()+4,"rally_link",from,ally.point,.25,0.0,remaining))
 if attack.has("anchor"):
  var anchor: Vector3=attack.anchor
  hint.anchor=[anchor.x,0,anchor.z]
 if attack.variant=="planted_canopy" and attack.mode=="stomp":
  var canopy:=warning(base+12,"canopy_sector",from,from,float(Catalog.get_kind(11).shelter_radius),0.0,remaining)
  canopy.face=[face.x,0,face.z];canopy.span=Support.CANOPY_SPAN
  result.append(canopy)
 return result

static func poses(warnings: Array) -> Dictionary:
 var result := {}
 for hint in warnings:
  if not hint.has("actor") or hint.role in ["perch_pose","mantle_screen_pose","nightbloom_aim"]: continue
  var at: Array=hint.get("face",hint.to)
  var entry: Dictionary={"mode":hint.pose,"target":Vector3(at[0],0.0,at[2]),"remaining":hint.remaining}
  if hint.has("via"):entry.via=Vector3(hint.via[0],0.0,hint.via[2])
  if hint.has("pulse"):entry.pulse=hint.pulse
  if hint.has("elapsed"):entry.elapsed=hint.elapsed
  if hint.has("total"):entry.total=hint.total
  if hint.pose=="burrow" or (hint.pose=="lash" and hint.has("span")):
   entry.seam_origin=Vector3(hint.from[0],0.,hint.from[2])
   if hint.pose=="lash":entry.seam_sector=Vector2(hint.radius,hint.span)
  if hint.pose in ["coil_lash_left","coil_lash_right"] and hint.has("span"):
   entry.coil_sector=Vector2(hint.radius,hint.span)
   entry.coil_origin=Vector3(hint.from[0],0.,hint.from[2])
  if hint.role=="bramble_pose":
   entry.origin=Vector3(hint.from[0],0,hint.from[2])
   entry.point=Vector3(hint.to[0],0,hint.to[2])
  if hint.role=="runner_path":
   entry.runner_phase=hint.runner_phase;entry.runner_progress=hint.get("runner_progress",1.-clampf(float(hint.remaining)/maxf(.001,float(hint.get("total",1.35))),0.,1.))
   entry.runner_points=hint.runner_points
   entry.runner_heading=Vector3(hint.runner_points[1][0]-hint.runner_points[0][0],0,hint.runner_points[1][2]-hint.runner_points[0][2]).normalized()
  for key in ["wicker_side","wicker_leap"]:
   if hint.has(key):entry[key]=hint[key]
  if hint.has("husk_heading"):entry.husk_heading=float(hint.husk_heading)
  if hint.role=="husk_pose":
   entry.husk_origin=Vector3(hint.from[0],0,hint.from[2])
   entry.husk_point=Vector3(hint.to[0],0,hint.to[2])
  if hint.get("cue","") in ["Spore lob","Spore lob II","Echo bud","Delayed pulse"]:entry.cue=hint.cue
  if hint.role=="orchard_pose":entry.origin=Vector3(hint.from[0],0.0,hint.from[2])
  result[hint.actor]=entry
 for hint in warnings:
  if hint.role in ["mould_trail","mould_edge"] and hint.has("actor"):
   var pose:Dictionary=result[hint.actor]
   pose.mould_width=float(hint.width)
   var start:=Vector3(hint.from[0],0.,hint.from[2])
   if hint.role=="mould_trail":
    pose.mould_tail=start
   else:
    pose.mould_back=start
    pose.mould_head=Vector3(hint.to[0],0.,hint.to[2])
  if hint.role=="nightbloom_aim":
   if not result.has(hint.actor):result[hint.actor]={}
   result[hint.actor].aim=Vector3(hint.to[0],0,hint.to[2])
  if hint.has("blight_actor"):
   var slot:int=hint.blight_actor
   if not result.has(slot):result[slot]={}
   result[slot].blight_age=minf(float(result[slot].get("blight_age",INF)),float(hint.blight_age))
  if hint.has("lob_actor") and hint.has("lob_side"):
   if not result.has(hint.lob_actor):result[hint.lob_actor]={}
   result[hint.lob_actor].lob_side=hint.lob_side
   result[hint.lob_actor].lob_age=float(hint.lob_age)
   result[hint.lob_actor].lob_target=Vector3(hint.to[0],0,hint.to[2])
  if hint.role=="drowned_tidal_lash" and result.has(-1):
   # The settle cue points home. Keep the committed lane through impact and recoil.
   result[-1].lash=Vector3(hint.to[0]-hint.from[0],0,hint.to[2]-hint.from[2])
   result[-1].recoil=hint.decay if hint.active else 0.0
  if hint.role=="runner_path" and hint.has("runner_actor") and not result.has(hint.runner_actor):
   result[hint.runner_actor]={"runner_phase":hint.runner_phase,"runner_progress":hint.runner_progress,"runner_points":hint.runner_points,"runner_heading":Vector3(hint.runner_points[1][0]-hint.runner_points[0][0],0,hint.runner_points[1][2]-hint.runner_points[0][2]).normalized()}
 for hint in warnings:
  if hint.role!="perch_pose" or not hint.has("actor"):continue
  var trunk:=Vector3(hint.to[0],0,hint.to[2])
  if not result.has(hint.actor):result[hint.actor]={"mode":hint.pose,"target":trunk,"remaining":0.0}
  var entry:Dictionary=result[hint.actor]
  entry.perch_trunk=trunk;entry.perch_height=hint.perch_height;entry.perch_active=hint.perch_active
  entry.perch_radius=hint.get("perch_radius",.4)
  for key in ["perch_tree","perch_family","perch_variant","perch_tone"]:entry[key]=hint[key]
 for hint in warnings:
  if hint.role!="mantle_screen_pose" or not hint.has("actor"):continue
  var direction:=Vector3(hint.to[0]-hint.from[0],0,hint.to[2]-hint.from[2]).normalized()
  if not result.has(hint.actor):result[hint.actor]={"mode":hint.pose,"target":Vector3(hint.to[0],0,hint.to[2]),"remaining":0.0}
  result[hint.actor].screen_direction=direction
  result[hint.actor].screen_origin=Vector3(hint.from[0],0,hint.from[2])
 for hint in warnings:
  if not hint.has("growth"):continue
  if not result.has(-1):result[-1]={}
  result[-1].growth=hint.growth
  result[-1].growth_phase=hint.phase
 return result

static func warning(id: int, mode: String, origin: Vector3, target: Vector3, radius: float, width: float, remaining: float) -> Dictionary:
 return {"id": id, "role": mode, "from": [origin.x, 0, origin.z], "to": [target.x, 0, target.z],
  "radius": radius, "width": width, "remaining": remaining}

static func landing_is_clear(game: Node, actor: Dictionary, attack: Dictionary, now: int = 0) -> bool:
 if attack.get("learned_move",false):
  if not SkillResponses.move_still_valid(actor,attack,now):
   return false
 var target: Vector3 = attack.to
 if game.battlefield.occupied(target, game.Battlefield.CLEARANCE):
  return false
 if attack.mode == "vault":
  return game.can_vault(actor.pos, target)
 if attack.via.is_finite():
  return game.battlefield.clear_line(actor.pos,attack.via,game.Battlefield.CLEARANCE) and game.battlefield.clear_line(attack.via,target,game.Battlefield.CLEARANCE)
 return actor.pos.distance_to(target) < 0.05 or game.battlefield.dash(actor.pos, target).distance_to(target) < 0.05
