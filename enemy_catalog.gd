extends RefCounted
const REACH := 1
const BARK := 2
const SPORES := 4
const MOBILITY := 8
const JUVENILE := 16
## Unused bits in the existing scalar scout presentation code. These are not
## mutation flags, and never enter inventory or save identity.
const BOTANICAL_PRESENTATION := 1 << 21
const BOTANICAL_RECOVERY := 1 << 22
const BOTANICAL_CARRY := 1 << 23
## Existing scalar codes reserve the upper tier capacity. Ordinary tiers
## are 0..2; only marked Pollenveil uses these three high presentation bits.
const BOTANICAL_POLLEN_SHIFT:=26
const BOTANICAL_POLLEN_MASK:=3<<BOTANICAL_POLLEN_SHIFT
const BOTANICAL_POLLEN_ACTIVE:=1<<28
## Kind 2 reuses the same high presentation bits for its distinct wake phase.
const BOTANICAL_MOULD_DORMANT:=1<<26
const BOTANICAL_MOULD_WAKING:=1<<27
const BOTANICAL_HUSK_GROUNDED:=1<<26
const BOTANICAL_CINDER_CRACK_SHIFT:=26
const BOTANICAL_CINDER_CRACK_MASK:=3<<BOTANICAL_CINDER_CRACK_SHIFT
const BOTANICAL_WILT_COPY:=1<<26
# The carry bit is only used for marked botanical scouts. On these two
# unmarked scripted bodies it identifies the Orchard prototype instead.
const ORCHARD_PRESENTATION:=1<<23
# On unmarked Nightbloom-shaped guardians and the Nameless boss, the
# same otherwise unused scalar bit identifies the rooted-garden prototype.
const BLOOM_PRESENTATION:=1<<23
const MATRIARCH_PRESENTATION:=1<<23
# The other spare bit distinguishes unmarked drowned minions from nursery saplings.
const DROWNED_PRESENTATION:=1<<22
const MOBILITY_SPEED_SCALE := 1.18
const JUVENILE_SPEED_SCALE := 1.15
const HASTE_SPEED_SCALE := 1.22
static var definitions: Array = []
static var encounter_definitions: Array = []

static func all() -> Array:
	if definitions.is_empty():
		definitions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/enemies/catalog.json"))
	return definitions

## Encounter-only offspring append after all historic trophy-bearing IDs.
## They participate in combat snapshots and the shared executor, but never
## enter permanent collection/profile indexes or ordinary generation.
static func combat_all() -> Array:
	if encounter_definitions.is_empty():
		encounter_definitions=all()+JSON.parse_string(FileAccess.get_file_as_string("res://assets/enemies/summoned.json"))
	return encounter_definitions

static func get_kind(kind: int) -> Dictionary:
	var rows:=combat_all()
	return rows[kind] if kind>=0 and kind<rows.size() else all()[clampi(kind,0,all().size()-1)]

## A reward source must be an exact current catalog identity with a material.
## General presentation lookups may clamp malformed IDs; reward rolls may not.
static func trophy_source(kind: int) -> Dictionary:
	var rows := combat_all()
	if kind < 0 or kind >= rows.size(): return {}
	var species: Dictionary = rows[kind]
	return {} if species.get("loot_tags", []).is_empty() else species

## The reserved identity remains valid in historical saves, and
## explicitly selected test builds; only new ordinary roster selection omits it.
static func ordinary_spawnable(definition: Dictionary) -> bool:
	return not definition.get("boss",false) and not definition.get("summoned_only",false) and definition.get("id","")!="root_shepherd"

static func choose(site: int, encounter: int, slot: int, seed_value: int) -> int:
	var pool: Array[int] = []
	for i in all().size():
		var entry := get_kind(i)
		if ordinary_spawnable(entry) and in_biome(entry, site) and encounter >= int(entry.unlock) and ranged(i) == (slot % 3 == 1):
			pool.append(i)
	if pool.is_empty():
		return 1 if slot % 3 == 1 else 0
	return pool[posmod(slot + seed_value % 101 + encounter, pool.size())]

# Encounter bands advance only after whole groups of seven.
@warning_ignore_start("integer_division")
static func tier(encounter: int, cycle: int) -> int:
	return clampi((encounter - 1) / 7 + cycle, 0, 2)

@warning_ignore_restore("integer_division")
static func mutations(kind: int, growth: int, ranged_pressure: int, burst_pressure: int, choke_pressure: int, encounter: int, stamp: int) -> int:
	if encounter < 3:
		return 0
	var mask := 0
	if ranged_pressure >= 3 and posmod(stamp + kind, 3) != 0:
		mask |= REACH
	if burst_pressure >= 3 and encounter >= 4 and posmod(stamp + kind, 3) != 1:
		mask |= BARK
	if choke_pressure >= 3 and encounter >= 5 and posmod(stamp + kind, 3) != 2:
		mask |= MOBILITY
	if growth > 0 and posmod(stamp + kind, 4 if growth == 1 else 2) == 0:
		mask |= int(get_kind(kind).affinity)
	return mask

static func encode(kind: int, mask: int, growth: int) -> int:
	return (kind & 65535) | ((mask & 31) << 16) | ((growth & 127) << 24)

static func orchard_presentation(value:int)->bool:
	return (value&ORCHARD_PRESENTATION)!=0 and (value&BOTANICAL_PRESENTATION)==0 and (value&65535) in [0,20]

static func bloom_presentation(value:int)->bool:
	return (value&BLOOM_PRESENTATION)!=0 and (value&BOTANICAL_PRESENTATION)==0 and (value&65535) in [1,23]

static func matriarch_presentation(value:int)->bool:
	return (value&MATRIARCH_PRESENTATION)!=0 and (value&BOTANICAL_PRESENTATION)==0 and (value&65535) in [22,24]

static func drowned_presentation(value:int)->bool:
	return (value&DROWNED_PRESENTATION)!=0 and (value&BOTANICAL_PRESENTATION)==0 and (value&65535) in [21,24]

static func decode(value: int) -> Dictionary:
	var kind:=value&65535
	var pollen:bool=kind==3 and (value&BOTANICAL_PRESENTATION)!=0
	var mould:bool=kind==2 and (value&BOTANICAL_PRESENTATION)!=0
	var husk:bool=kind==8 and (value&BOTANICAL_PRESENTATION)!=0
	var cinder:bool=kind==17 and (value&BOTANICAL_PRESENTATION)!=0
	var wilt:bool=kind==18 and (value&BOTANICAL_PRESENTATION)!=0
	var tier_bits:=value&~(BOTANICAL_POLLEN_MASK|BOTANICAL_POLLEN_ACTIVE) if pollen else value&~(BOTANICAL_MOULD_DORMANT|BOTANICAL_MOULD_WAKING) if mould else value&~BOTANICAL_HUSK_GROUNDED if husk else value&~BOTANICAL_CINDER_CRACK_MASK if cinder else value&~BOTANICAL_WILT_COPY if wilt else value
	return {"kind":kind,"mask":(value>>16)&31,"tier":(tier_bits>>24)&127}

## Regular scouts, arena adapters and simulated spawns use these same mutation
## factors. The simulation applies temporary haste on its own fixed-step clock.
static func movement_speed(base: float, mutation_mask: int, hasted := false) -> float:
	var speed := base
	if mutation_mask & MOBILITY: speed *= MOBILITY_SPEED_SCALE
	if hasted: speed *= HASTE_SPEED_SCALE
	if mutation_mask & JUVENILE: speed *= JUVENILE_SPEED_SCALE
	return speed

static func radius(kind: int, mask: int = 0) -> float:
	var radius_value := float(get_kind(kind).radius)
	if mask & REACH:
		radius_value += 0.35
	if mask & SPORES:
		radius_value += 0.35
	return radius_value

static func ranged(kind: int) -> bool:
	return get_kind(kind).role in ["volley", "chant", "snare", "artillery", "brood", "shepherd", "lure"]


static func in_biome(entry: Dictionary, site: int) -> bool:
	for biome in entry.biomes:
		if int(biome) == site:
			return true
	return false

static func is_support(kind: int) -> bool:
	return bool(get_kind(kind).get("support",false)) or str(get_kind(kind).role)=="chant"
