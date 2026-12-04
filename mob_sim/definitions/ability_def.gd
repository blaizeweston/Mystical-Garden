extends RefCounted
## One telegraphed enemy ability: when it may be used, its timing, its shape and its effects.
## Values marked "catalog" in data are NAN here and are filled from the species at compile time.

const Effect = preload("res://mob_sim/definitions/effect_def.gd")
const Enums = preload("res://mob_sim/definitions/definition_enums.gd")
const Reader = preload("res://mob_sim/definitions/definition_reader.gd")
const Shape = preload("res://mob_sim/definitions/shape_def.gd")

const FIELDS := ["id", "cue", "slot", "delivery", "target", "sight", "lead", "range", "range_min", "windup_ms",
	"windup_bonus_ms", "min_windup_ms", "recovery_ms", "recovery_bonus_ms", "cooldown_ms", "mana_cost",
	"interruptible", "shape", "effects", "unlock", "elite", "handler", "legacy", "motion", "certified_landing", "runner", "relay","manifest","revival"]
const MOTION_FIELDS := ["distance", "duration_ms", "front_depth", "trail_slow"]
const UNLOCK_FIELDS := ["floor", "evidence"]
const ELITE_FIELDS := ["radius_bonus", "span_bonus"]

var id := ""
## Short warning text shown to players.
var cue := ""
var slot: int = Enums.Slot.BASIC
var delivery: int = Enums.Delivery.MELEE
var target: int = Enums.Target.ENEMY
var sight: int = Enums.Sight.CLEAR
## Seconds of target movement to lead the aim by.
var lead := 0.0
## Reach needed to start the ability. NAN means the catalog range.
var reach := NAN
var range_min := 0.0
var windup_ms := NAN
var windup_bonus_ms := 0
## Floor on the wind-up after scaling, used by learned counter-moves.
var min_windup_ms := 0
var recovery_ms := NAN
var recovery_bonus_ms := 0
var cooldown_ms := 0
var mana_cost := 0.0
var interruptible := false
var certified_landing:=false
## Optional committed continuous movement after the wind-up, not a leap.
var motion_distance := 0.0
var motion_ms := 0
## Optional independently resolved shallow leading band with a continuously
## occupied, non-damaging trailing body. Zero depth retains a swept disk.
var motion_front_depth:=0.0
var motion_trail_slow:=1.0
var runner:Dictionary={}
var relay:Dictionary={}
var manifest:Dictionary={}
var revival:Dictionary={}
var shape: Shape
var effects: Array[Effect] = []
## Earliest floor where the ability can appear.
var unlock_floor := 1
## Play-style evidence needed before the ability unlocks.
var unlock_evidence: int = Enums.Evidence.NONE
## Extra size when a gate elite uses the ability.
var elite_radius_bonus := 0.0
var elite_span_bonus := 0.0
## Named behaviour class for rules richer than data, such as choosing a corpse to tether.
var handler := ""
## The legacy variant or response this ability reproduces, for parity checks.
var legacy := ""


static func parse(data: Dictionary, reader: Reader) -> RefCounted:
	var ability: RefCounted = new()
	reader.only(data, FIELDS)
	ability.id = reader.text(data, "id", "", true)
	ability.cue = reader.text(data, "cue")
	ability.slot = reader.choice(data, "slot", Enums.SLOT_NAMES, 0, true)
	ability.delivery = reader.choice(data, "delivery", Enums.DELIVERY_NAMES, 0, true)
	ability.target = reader.choice(data, "target", Enums.TARGET_NAMES)
	ability.sight = reader.choice(data, "sight", Enums.SIGHT_NAMES, Enums.Sight.CLEAR)
	ability.lead = reader.number(data, "lead", 0.0, 0.0, 1.0)
	ability.reach = reader.number_or_catalog(data, "range", NAN, 0.0, 15.0)
	ability.range_min = reader.number(data, "range_min", 0.0, 0.0, 15.0)
	ability.windup_ms = reader.number_or_catalog(data, "windup_ms", NAN, 100, 6000)
	ability.windup_bonus_ms = int(reader.number(data, "windup_bonus_ms", 0, 0, 3000))
	ability.min_windup_ms = int(reader.number(data, "min_windup_ms", 0, 0, 6000))
	ability.recovery_ms = reader.number_or_catalog(data, "recovery_ms", NAN, 100, 8000)
	ability.recovery_bonus_ms = int(reader.number(data, "recovery_bonus_ms", 0, 0, 3000))
	ability.cooldown_ms = int(reader.number(data, "cooldown_ms", 0, 0, 60000))
	ability.mana_cost = reader.number(data, "mana_cost", 0.0, 0.0, 100.0)
	ability.interruptible = reader.flag(data, "interruptible")
	ability.certified_landing=reader.flag(data,"certified_landing")
	ability.handler = reader.text(data, "handler")
	ability.legacy = reader.text(data, "legacy")
	reader.push("shape")
	ability.shape = Shape.parse(reader.dictionary(data, "shape", true), reader)
	reader.pop()
	var effects := reader.list(data, "effects")
	for index in effects.size():
		reader.push("effects[%d]" % index)
		if typeof(effects[index]) == TYPE_DICTIONARY:
			ability.effects.append(Effect.parse(effects[index], reader))
		else:
			reader.fail("must be an object")
		reader.pop()
	if data.has("motion"):
		var motion := reader.dictionary(data, "motion", true)
		reader.push("motion")
		reader.only(motion, MOTION_FIELDS)
		ability.motion_distance=reader.number(motion,"distance",0.0,.3,12.0,true)
		ability.motion_ms=int(reader.number(motion,"duration_ms",0,100,3000,true))
		if motion.has("front_depth") or motion.has("trail_slow"):
			ability.motion_front_depth=reader.number(motion,"front_depth",0.0,.10,1.0,true)
			ability.motion_trail_slow=reader.number(motion,"trail_slow",1.0,.10,.95,true)
			if ability.motion_front_depth>=ability.shape.width:
				reader.fail("the advancing damage edge must be shallower than its lane half-width")
		# Committed motion is a single straight ground action, optionally with
		# a shallow front and non-damaging trailing body. No second delivery.
		if ability.delivery!=Enums.Delivery.MELEE or ability.target!=Enums.Target.ENEMY or ability.shape.kind!=Enums.Shape.LINE \
			or is_nan(ability.shape.radius) or not is_equal_approx(ability.shape.radius,ability.shape.width) \
			or ability.effects.size()!=1 or ability.effects[0].kind!=Enums.Effect.DAMAGE or not ability.handler.is_empty():
			reader.fail("motion requires a melee line with equal fixed width/radius and one damage effect")
		reader.pop()
	if data.has("runner"):
		reader.push("runner")
		var config:=reader.dictionary(data,"runner",true)
		reader.only(config,["length","advance_ms","settled_ms","retract_ms","settled_scale"])
		ability.runner={"length":reader.number(config,"length",3.7,.5,8.0,true),"advance_ms":int(reader.number(config,"advance_ms",900,200,3000,true)),"settled_ms":int(reader.number(config,"settled_ms",2000,1000,4000,true)),"retract_ms":int(reader.number(config,"retract_ms",650,200,2000,true)),"settled_scale":reader.number(config,"settled_scale",.5,.1,1.0,true)}
		if ability.delivery!=Enums.Delivery.AIMED or ability.shape.kind!=Enums.Shape.LINE or ability.shape.anchor!=Enums.Anchor.SELF or not is_equal_approx(ability.shape.radius,ability.shape.width) or ability.motion_ms>0 or ability.effects.size()!=1 or ability.effects[0].kind!=Enums.Effect.DAMAGE or not ability.handler.is_empty():
			reader.fail("a runner requires one stationary aimed path, fixed width and one front damage effect")
		reader.pop()
	if data.has("relay"):
		reader.push("relay")
		var config:=reader.dictionary(data,"relay",true)
		reader.only(config,["extension","chain_count"])
		ability.relay={"extension":reader.number(config,"extension",2.4,.6,4.0,true),"chain_count":int(reader.number(config,"chain_count",1,1,3,true))}
		if ability.delivery!=Enums.Delivery.AIMED or ability.shape.kind!=Enums.Shape.SECTOR or ability.shape.anchor!=Enums.Anchor.SELF or ability.effects.size()!=1 or ability.effects[0].kind!=Enums.Effect.DAMAGE or not ability.handler.is_empty():
			reader.fail("a sonic relay requires one independently aimed self sector and one damage effect")
		if ability.relay.chain_count>1 and ability.slot!=Enums.Slot.SIGNATURE:reader.fail("the independently aimed chain uses the existing signature slot")
		reader.pop()
	if data.has("manifest"):
		reader.push("manifest")
		var config:=reader.dictionary(data,"manifest",true)
		reader.only(config,["mode","copy_hp_fraction"])
		var mode:=reader.text(config,"mode","",true)
		ability.manifest={"mode":mode}
		if mode=="spell":
			ability.manifest.copy_hp_fraction=reader.number(config,"copy_hp_fraction",.25,.10,.50,true)
			if ability.slot!=Enums.Slot.BASIC or ability.shape.kind!=Enums.Shape.SPOTS or ability.shape.offsets.size()!=1:reader.fail("manifest spell needs one direct marked ground circle")
		elif mode=="link":
			if ability.slot!=Enums.Slot.COUNTER or ability.shape.kind!=Enums.Shape.LINE or ability.shape.width<=0.0:reader.fail("manifest links use the counter slot and one explicit lane width")
		else:reader.fail("unknown manifestation mode")
		if ability.delivery!=Enums.Delivery.AIMED or ability.effects.size()!=1 or ability.effects[0].kind!=Enums.Effect.DAMAGE or not ability.handler.is_empty():reader.fail("manifest actions require independent aimed damage, no competing handler")
		reader.pop()
	if data.has("revival"):
		reader.push("revival")
		var config:=reader.dictionary(data,"revival",true)
		reader.only(config,["reach","cost_fraction","restore_fraction"])
		ability.revival={"reach":reader.number(config,"reach",5.0,1.0,8.0,true),
			"cost_fraction":reader.number(config,"cost_fraction",.20,.05,.65,true),
			"restore_fraction":reader.number(config,"restore_fraction",.35,.05,.80,true)}
		# The old heal/haste pair is retained only for the existing legacy
		# world port. An accepted reanimation consumes the shared handler
		# and never falls into generic healing, haste or damage effects.
		if ability.slot!=Enums.Slot.BASIC or ability.target!=Enums.Target.CORPSE or ability.delivery!=Enums.Delivery.RITE or not ability.interruptible or ability.handler!="corpse_tether" or ability.shape.kind!=Enums.Shape.CIRCLE or ability.shape.anchor!=Enums.Anchor.SELF or ability.effects.size()!=2 or ability.effects[0].kind!=Enums.Effect.HEAL or ability.effects[1].kind!=Enums.Effect.HASTE_ALLIES:
			reader.fail("reanimation requires an interruptible corpse rite and preserved legacy-only effects")
		reader.pop()
	var unlock := reader.dictionary(data, "unlock")
	reader.push("unlock")
	reader.only(unlock, UNLOCK_FIELDS)
	ability.unlock_floor = int(reader.number(unlock, "floor", 1, 1, 200))
	ability.unlock_evidence = reader.choice(unlock, "evidence", Enums.EVIDENCE_NAMES)
	reader.pop()
	var elite := reader.dictionary(data, "elite")
	reader.push("elite")
	reader.only(elite, ELITE_FIELDS)
	ability.elite_radius_bonus = reader.number(elite, "radius_bonus", 0.0, 0.0, 3.0)
	ability.elite_span_bonus = reader.number(elite, "span_bonus", 0.0, 0.0, 1.5)
	reader.pop()
	for effect in ability.effects:
		if effect.kind!=Enums.Effect.WAVE:continue
		if ability.effects.size()!=2 or ability.effects[0].kind!=Enums.Effect.DAMAGE or ability.effects[1]!=effect or ability.shape.kind!=Enums.Shape.CIRCLE or ability.shape.anchor!=Enums.Anchor.TARGET or is_nan(ability.shape.radius) or effect.radius<=ability.shape.radius+ability.elite_radius_bonus or effect.scale>=ability.effects[0].scale or effect.duration_ms>3000 or not ability.handler.is_empty():
			reader.fail("a moving outer wave requires one stronger fixed target-centered impact and one weaker outer radius")
	if ability.certified_landing and (ability.delivery!=Enums.Delivery.LEAP or ability.shape.kind!=Enums.Shape.CIRCLE or ability.shape.anchor!=Enums.Anchor.LANDING or ability.motion_ms>0 or ability.effects.size()!=1 or ability.effects[0].kind!=Enums.Effect.DAMAGE or not ability.handler.is_empty()):
		reader.fail("a certified landing requires one fixed landing circle and one damage effect")
	if not is_nan(ability.reach) and ability.range_min > ability.reach:
		reader.fail("'range_min' is larger than 'range'")
	if ability.slot != Enums.Slot.BASIC and ability.unlock_floor <= 1 and ability.unlock_evidence == Enums.Evidence.NONE and ability.slot != Enums.Slot.SPECIAL and (ability.relay.is_empty() or ability.relay.chain_count<=1) and ability.manifest.get("mode","")!="link":
		reader.fail("signature and counter abilities need an unlock rule")
	return ability


func damages() -> bool:
	for effect in effects:
		if effect.kind == Enums.Effect.DAMAGE:
			return true
	return false
