extends RefCounted
## All mob state in fixed slots. A leader or elite is a normal slot with a flag.
## Position is read here but only MobLocomotion replaces it.

const Catalog = preload("res://enemy_catalog.gd")
const Species = preload("res://mob_sim/mob_species.gd")

const FLAG_LEADER := 1
const FLAG_ELITE := 2
## Hatched or otherwise summoned. Summoned mobs leave no corpse.
const FLAG_SUMMONED := 4
const FLAG_REVIVED:=8
const NO_PLAYER := 255
const REACH_BONUS := 0.65
const NEVER_SENSED := -1000000


class Spawn:
	var species := 0
	var at := Vector2.ZERO
	var hp := 1.0
	var damage := 0.0
	var speed_scale := 1.0
	var windup_scale := 1.0
	var recovery_scale := 1.0
	var mutations := 0
	var flags := 0
	var leader := -1
	var intelligence := 1.0
	var ready_delay_ticks := 0
	## Armoured regardless of mutations, from the species' traits.
	var armoured := false
	## Floor for ability unlock rules. Zero unlocks every ability, which training uses.
	var floor_number := 0
	## One bit per DefinitionEnums.Evidence value the party has shown.
	var evidence := 0
	## -2 selects a deterministic base strain for simulation spawns; -1 is
	## an explicitly legacy/unmarked world actor; 0..2 are approved strains.
	var support_strain:=-2
	## -1: deterministic ordinary starting variety, 0: active, 1: dormant.
	var dormant:=-1
	var opening:=false


var capacity := 0
var attacks := 0
var active := PackedInt32Array()
var alive := PackedByteArray()
var generation := PackedInt32Array()
var species := PackedInt32Array()
var flags := PackedByteArray()
var mutations := PackedInt32Array()
var leader := PackedInt32Array()
var leader_generation := PackedInt32Array()

var xz := PackedFloat32Array()
var spawn_x := PackedFloat32Array()
var spawn_z := PackedFloat32Array()
var hp := PackedFloat32Array()
var max_hp := PackedFloat32Array()
var speed := PackedFloat32Array()
var damage := PackedFloat32Array()
var reach_bonus := PackedFloat32Array()
var windup_scale := PackedFloat32Array()
var recovery_scale := PackedFloat32Array()
var intelligence := PackedFloat32Array()
var slow_scale := PackedFloat32Array()
var support_move:=PackedFloat32Array()
var support_recovery:=PackedFloat32Array()

var next_decision := PackedInt32Array()
var decision_interval := PackedInt32Array()
## Tick of each mob's last decision, which spaces out decisions brought forward by events.
var decided_at := PackedInt32Array()
## Fewest ticks between two decisions when an event brings one forward. MobSim sets it to the smart polling interval.
var prompt_gap := 6
## Supports spawned since the pool was made, for the protect-supports objective.
var supports_spawned := 0
var behaviour := PackedByteArray()
var enemy_target := PackedByteArray()
var ally_target := PackedByteArray()
var manoeuvre := PackedByteArray()
var message_a := PackedByteArray()
var message_b := PackedByteArray()
var hold_until := PackedInt32Array()
## The tick the current hold began (a change of intent, or a set commitment chosen again).
var hold_start := PackedInt32Array()
## Until this tick a commander's messages cannot change (MobRules: orders last long enough to matter).
var message_until := PackedInt32Array()
var behaviour_since := PackedInt32Array()

var ready_at := PackedInt32Array()
var cooldown_until := PackedInt32Array()
var windup_until := PackedInt32Array()
var windup_attack := PackedByteArray()
## Index of the next authored beat, reset with each actor generation.
var sequence_step := PackedByteArray()
## Next authored runner pattern, reset per source generation.
var runner_phase:=PackedByteArray()
var chorus_remaining:=PackedByteArray()
var concealment:=PackedByteArray()
var manifest_count:=PackedByteArray()
var hatch_available:=PackedByteArray()
var revival_available:=PackedByteArray()
var defeat_confirmed:=PackedByteArray()
var copy_parent:=PackedInt32Array()
var copy_parent_generation:=PackedInt32Array()
## Continuous committed movement and braking lock, not a second wind-up.
var motion_active := PackedByteArray()
var support_strain:=PackedInt32Array()
var support_rooted:=PackedByteArray()
## 0: ordinary executor, 1: hold, 2: seek the derived escort goal.
var support_mode:=PackedByteArray()
var support_goal_xz:=PackedFloat32Array()
## Dormancy is a mechanical admission phase, not another policy action.
var dormancy:=PackedByteArray()
var wake_until:=PackedInt32Array()
## A supplied stationary opening is generation-scoped and consumed once
## on an accepted launch or an actual external displacement off its anchor.
var opening_pending:=PackedByteArray()
## Generation-scoped active directional cover; empty means unfolded cover is absent.
var screens:Array[Dictionary]=[]
var pressure:Array[Dictionary]=[]
var aim_player := PackedByteArray()
var aim_x := PackedFloat32Array()
var aim_z := PackedFloat32Array()

var stun_until := PackedInt32Array()
var root_until := PackedInt32Array()
var slow_until := PackedInt32Array()
var haste_until := PackedInt32Array()
var engaged := PackedByteArray()
var last_sensed := PackedInt32Array()
## Status fields owned by MobStatus. Damage over time per second, when it ends, who caused it and the next application.
var dot_dps := PackedFloat32Array()
var dot_until := PackedInt32Array()
var dot_source := PackedByteArray()
var dot_next := PackedInt32Array()
## Nonzero when damage taken is scaled by the shared armour ratio, from the Bark mutation or the species.
var armour := PackedByteArray()
## Accepted phase recovery only. Not the readiness deadline used for a stun.
var shell_open_until:=PackedInt32Array()
## Grounded ring recovery after the success-gated stationary beat.
var stationary_until:=PackedInt32Array()
var dodge_until := PackedInt32Array()
var channel_until := PackedInt32Array()
## Mana as of channel_from while channeling, or the current mana otherwise. MobActions owns it.
var mana := PackedFloat32Array()
## Tick the current channel started or was last settled.
var channel_from := PackedInt32Array()
var dodge_ready_at := PackedInt32Array()
## Last tick the mob lost health or dodged a hit.
var hurt_at := PackedInt32Array()
## A short move before a wind-up, set by an ability handler. Executors walk there until it ends.
var approach_until := PackedInt32Array()
var approach_x := PackedFloat32Array()
var approach_z := PackedFloat32Array()
## An order from a shepherd: target this player until command_until, walking via the route point first.
var command_player := PackedByteArray()
var command_until := PackedInt32Array()
var command_via_x := PackedFloat32Array()
var command_via_z := PackedFloat32Array()
## Nonzero while the route point still has to be reached.
var command_via := PackedByteArray()


func _init(slots: int, attack_slots: int) -> void:
	capacity = slots
	attacks = attack_slots
	for slot in slots:screens.append({})
	for slot in slots:pressure.append({})
	for table: PackedByteArray in [alive, flags, behaviour, enemy_target, ally_target, manoeuvre, message_a, message_b,
			windup_attack, sequence_step, runner_phase, chorus_remaining, concealment, manifest_count, hatch_available, revival_available, defeat_confirmed, motion_active, support_rooted, support_mode, dormancy, opening_pending, aim_player, engaged, dot_source, armour, command_player, command_via]:
		table.resize(slots)
		table.fill(0)
	for table: PackedInt32Array in [generation, species, mutations, leader, leader_generation, next_decision, decision_interval, decided_at,
			hold_until, hold_start, message_until, behaviour_since, ready_at, windup_until, stun_until, root_until, slow_until, haste_until, last_sensed,
			dot_until, dot_next, dodge_until, channel_until, approach_until, command_until, channel_from, dodge_ready_at, hurt_at,support_strain,wake_until,shell_open_until,stationary_until]:
		table.resize(slots)
		table.fill(0)
	copy_parent.resize(slots);copy_parent.fill(-1)
	copy_parent_generation.resize(slots);copy_parent_generation.fill(-1)
	cooldown_until.resize(slots * attack_slots)
	cooldown_until.fill(0)
	for table: PackedFloat32Array in [spawn_x, spawn_z, hp, max_hp, speed, damage, reach_bonus, windup_scale, recovery_scale,
			intelligence, slow_scale, aim_x, aim_z, dot_dps, approach_x, approach_z, command_via_x, command_via_z, mana,support_move,support_recovery]:
		table.resize(slots)
		table.fill(0.0)
	xz.resize(slots * 2)
	xz.fill(0.0)
	support_goal_xz.resize(slots*2)
	support_goal_xz.fill(0.0)


func first_free() -> int:
	for slot in capacity:
		if alive[slot] == 0:
			return slot
	return -1

func first_free_preserving_corpses()->int:
	for slot in capacity:
		if free_preserving_corpses(slot):return slot
	return -1

func free_preserving_corpses(slot:int)->bool:
	return alive[slot]==0 and (defeat_confirmed[slot]==0 or flags[slot]&(FLAG_SUMMONED|FLAG_REVIVED|FLAG_LEADER|FLAG_ELITE)!=0)


func spawn(request: Spawn, table: Species, tick: int, interval: int) -> int:
	return spawn_at(first_free(), request, table, tick, interval)


## Fills one chosen slot, so an outside roster can keep its own slot numbers.
func spawn_at(slot: int, request: Spawn, table: Species, tick: int, interval: int) -> int:
	if slot < 0 or slot >= capacity or alive[slot] != 0 or request.species < 0 or request.species >= table.count \
			or request.hp <= 0.0:
		return -1
	if table.spawnable[request.species]==0 and (table.summoned_only[request.species]==0 or request.flags&FLAG_SUMMONED==0):return -1
	var has_support:bool=table.tables!=null and table.tables.species_sustained_support[request.species]!=0
	if request.support_strain < -2 or request.support_strain >= 3 or (request.support_strain>=0 and not has_support):return -1
	var can_sleep:bool=table.tables!=null and table.tables.species_dormant_wake_ms[request.species]>0
	if request.dormant< -1 or request.dormant>1 or (request.dormant==1 and not can_sleep):return -1
	if request.opening and (table.tables==null or table.tables.species_opening_slot[request.species]<0):return -1
	alive[slot] = 1
	generation[slot] += 1
	species[slot] = request.species
	flags[slot] = request.flags
	mutations[slot] = request.mutations
	set_leader(slot, request.leader)
	xz[slot * 2] = request.at.x
	xz[slot * 2 + 1] = request.at.y
	spawn_x[slot] = request.at.x
	spawn_z[slot] = request.at.y
	hp[slot] = request.hp
	max_hp[slot] = request.hp
	speed[slot] = Catalog.movement_speed(table.speed[request.species] * request.speed_scale, request.mutations)
	damage[slot] = request.damage
	reach_bonus[slot] = REACH_BONUS if request.mutations & Catalog.REACH else 0.0
	windup_scale[slot] = request.windup_scale
	recovery_scale[slot] = request.recovery_scale
	intelligence[slot] = clampf(request.intelligence, 0.0, 1.0)
	slow_scale[slot] = 1.0
	decision_interval[slot] = interval
	next_decision[slot] = tick + 1 + slot % interval
	decided_at[slot] = next_decision[slot] - interval
	behaviour[slot] = 0
	enemy_target[slot] = 0
	ally_target[slot] = 0
	manoeuvre[slot] = 0
	message_a[slot] = 0
	message_b[slot] = 0
	hold_until[slot] = 0
	hold_start[slot] = tick
	message_until[slot] = 0
	behaviour_since[slot] = tick
	ready_at[slot] = tick + request.ready_delay_ticks
	for attack in attacks:
		cooldown_until[slot * attacks + attack] = 0
	windup_until[slot] = 0
	sequence_step[slot] = 0
	runner_phase[slot]=0
	chorus_remaining[slot]=0
	concealment[slot]=0
	manifest_count[slot]=0
	hatch_available[slot]=1
	revival_available[slot]=0
	defeat_confirmed[slot]=0
	copy_parent[slot]=-1;copy_parent_generation[slot]=-1
	motion_active[slot] = 0
	support_rooted[slot]=0
	support_mode[slot]=0
	dormancy[slot]=int(can_sleep and (request.dormant==1 or (request.dormant==-1 and posmod(slot+generation[slot],3)==0)))
	wake_until[slot]=0
	opening_pending[slot]=int(request.opening)
	screens[slot]={}
	pressure[slot]=preload("res://mob_sim/abilities/health_pressure.gd").fresh() if not table.tables.species_health_pressure[request.species].is_empty() else {}
	support_goal_xz[slot*2]=0.0;support_goal_xz[slot*2+1]=0.0
	support_strain[slot]=(posmod(slot+generation[slot]-1,3) if has_support else -1) if request.support_strain==-2 else request.support_strain
	support_move[slot]=1.0;support_recovery[slot]=1.0
	aim_player[slot] = NO_PLAYER
	stun_until[slot] = 0
	root_until[slot] = 0
	slow_until[slot] = 0
	haste_until[slot] = 0
	engaged[slot] = 0
	last_sensed[slot] = NEVER_SENSED
	dot_dps[slot] = 0.0
	dot_until[slot] = 0
	dot_source[slot] = NO_PLAYER
	dot_next[slot] = 0
	armour[slot] = int(request.mutations & Catalog.BARK != 0 or request.armoured)
	shell_open_until[slot]=0
	stationary_until[slot]=0
	dodge_until[slot] = 0
	channel_until[slot] = 0
	mana[slot] = table.mana_pool[request.species]
	supports_spawned += int(table.support[request.species] != 0)
	channel_from[slot] = 0
	dodge_ready_at[slot] = 0
	hurt_at[slot] = NEVER_SENSED
	approach_until[slot] = 0
	command_player[slot] = NO_PLAYER
	command_until[slot] = 0
	command_via[slot] = 0
	_rebuild_active()
	return slot


## Brings a mob's next decision forward after something it should react to: a hit, its own release or an interrupt.
## Dim mobs poll slowly, so without this they could stand through a hit for up to their whole interval. The decision
## still waits prompt_gap ticks after the previous one, so a burst of hits costs one decision.
func prompt_decision(slot: int, tick: int) -> void:
	var earliest := maxi(tick + 1, decided_at[slot] + prompt_gap)
	if earliest < next_decision[slot]:
		next_decision[slot] = earliest


## Records a decision at this tick and schedules the next one a full interval later.
func mark_decided(slot: int, tick: int) -> void:
	decided_at[slot] = tick
	next_decision[slot] = tick + decision_interval[slot]


func despawn(slot: int,confirmed:=false) -> void:
	alive[slot] = 0
	defeat_confirmed[slot]=int(confirmed)
	windup_until[slot] = 0
	aim_player[slot] = NO_PLAYER
	_rebuild_active()


func set_leader(slot: int, leader_slot: int) -> void:
	var valid := leader_slot >= 0 and leader_slot < capacity and leader_slot != slot and alive[leader_slot] != 0
	leader[slot] = leader_slot if valid else -1
	leader_generation[slot] = generation[leader_slot] if valid else 0


func leader_of(slot: int) -> int:
	var chosen := leader[slot]
	return chosen if chosen >= 0 and alive[chosen] != 0 and generation[chosen] == leader_generation[slot] else -1


func is_leader(slot: int) -> bool:
	return flags[slot] & (FLAG_LEADER | FLAG_ELITE) != 0


func distance_to(slot: int, x: float, z: float) -> float:
	var dx := xz[slot * 2] - x
	var dz := xz[slot * 2 + 1] - z
	return sqrt(dx * dx + dz * dz)


func state_hash() -> int:
	return hash([xz, hp, alive, behaviour, enemy_target, windup_until, ready_at, mana, sequence_step,runner_phase,chorus_remaining,concealment,manifest_count,hatch_available,revival_available,defeat_confirmed,copy_parent,copy_parent_generation,motion_active,support_strain,support_rooted,support_move,support_recovery,dormancy,wake_until,opening_pending,screens,pressure])


func _rebuild_active() -> void:
	active.clear()
	for slot in capacity:
		if alive[slot] != 0:
			active.append(slot)
