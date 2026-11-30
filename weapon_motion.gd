extends RefCounted
const Classes=preload("res://class_catalog.gd")
# Ordinary attack pose limits, in milliseconds. Actual attack frequency still
# comes from the resolved weapon interval; authored clips are in weapon_actions.json.
const DEFAULT_POSE_MS := 240
const ACTION_VERSION := 8
const MIN_BASIC_POSE_MS := 180
const BASIC_INTERVAL_POSE_FRACTION := 0.9

static func basic_duration_ms(authored_ms: int, interval_ms: int) -> int:
 return maxi(MIN_BASIC_POSE_MS, mini(authored_ms, roundi(interval_ms * BASIC_INTERVAL_POSE_FRACTION)))

static var PROFILES: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/weapon_actions.json"))
static func form(player: Dictionary) -> String:
 var c:=clampi(int(player.get("frame",0)),0,Classes.DEFINITIONS.size()-1)
 return Classes.DEFINITIONS[c].weapons[clampi(int(player.get("weapon_kind",0)),0,Classes.DEFINITIONS[c].weapons.size()-1)].visual
static func profile(name: String) -> Dictionary:
 return PROFILES.get(name,PROFILES.blade)
## Basic-only sequence: native/Core poses do not advance this alternation.
static func basic_variant(name: String, step: int) -> Dictionary:
 var variants: Array=profile(name).get("basic_variants",[])
 return {} if variants.is_empty() else variants[posmod(maxi(1,step)-1,variants.size())].duplicate()
static func variant_by_clip(name: String, clip: String) -> Dictionary:
 for variant: Dictionary in profile(name).get("basic_variants",[]):
  if variant.clip==clip:return variant
 return {}
static func is_projectile(name: String) -> bool:
 return bool(profile(name).get("projectile",false))

static func autonomous_profile(name:String)->Dictionary:
 return profile(name).get("autonomous",{})

static func is_autonomous(name:String)->bool:
 return not autonomous_profile(name).is_empty()

static func returning_profile(name:String)->Dictionary:
 return profile(name).get("returning",{})

## A native spatial footprint contacts every intersecting enemy. Keep the
## legacy non-radial secondary splash and chain budgets separate until their
## corresponding weapon redesigns replace them.
static func all_target_spatial(name: String, pattern: String) -> bool:
 return is_autonomous(name) or (not is_projectile(name) and not is_tether(name) and pattern!="chain" and (pattern!="splash" or profile(name).delivery=="radial"))

static func variant_reach(reach: float, variant: Dictionary) -> float:
 return maxf(.25,reach+float(variant.get("reach_adjustment",0.0)))

static func charge_profile(name: String) -> Dictionary:
 return profile(name).get("charge",{})

static func maintained_profile(name: String) -> Dictionary:
 return profile(name).get("maintained",{})

static func is_tether(name:String)->bool:
 return bool(maintained_profile(name).get("tether",false))

static func uses_held_input(name: String) -> bool:
 return not charge_profile(name).is_empty() or not maintained_profile(name).is_empty()

## Only the flexible portion grows with reach. The character and hilt keep their dimensions.
static func lash_reach_scale(reach: float) -> float:
 var base_reach:=float(Classes.DEFINITIONS[3].weapons[2].reach)
 var vine_length:=float(PROFILES.whip.vine_length)
 return maxf(.02,vine_length+reach-base_reach)/vine_length
# Skeletal poses are authored in Blender. Runtime adds no second arm/body animation.
static func pose(name: String,phase: float,active: bool,combo: int=0) -> Dictionary:
 var t:=clampf(phase,0,1);var p:=profile(name);var pulse:=sin(t*PI) if active else 0.0
 return {"body":0.0,"yaw":0.0,"arm":0.0,"offhand":0.0,"pulse":pulse,"clip":p.clip,"contact":p.release,"combo":combo}

# Snapshot phases advance on the render clock; held 20 Hz packets cannot freeze a pose.
static func advance(actor: Dictionary,snapshot: Dictionary,delta: float) -> Dictionary:
 var charging: bool=snapshot.get("charging",false)
 var maintaining: bool=snapshot.get("maintaining",false)
 var key:=str(snapshot.get("form","weapon"))+":"+str(snapshot.get("combo",0))+":"+str(charging)+":"+str(maintaining)
 var phase:=clampf(float(snapshot.get("phase",1)),0,1)
 var duration:=maxf(.08,float(snapshot.get("duration",340))/1000.0)
 if charging or maintaining:
  actor.motion_key=key;actor.motion_phase=phase
 elif actor.get("motion_key","")!=key:
  actor.motion_key=key;actor.motion_phase=phase
 elif snapshot.get("active",false):actor.motion_phase=maxf(phase,minf(1,float(actor.get("motion_phase",phase))+delta/duration))
 else:actor.motion_phase=1.0
 return {"phase":float(actor.motion_phase),"active":bool(snapshot.get("active",false)) and (maintaining or float(actor.motion_phase)<1),"form":snapshot.get("form","weapon")}
