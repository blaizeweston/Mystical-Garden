extends RefCounted
## Runs telegraphed attacks from the framework's ability kits. Aim locks when the wind-up starts and the
## release uses that locked aim. Each release builds its areas (mob_release.gd) and applies its effects.
## With resolve_hits on, as in training, this layer resolves hits on the party and runs hazards itself.
## With it off, as in the Neural Arena, the host reads each tick's releases and resolves them with the
## game's own hit rules.

const Clock = preload("res://mob_sim/mob_clock.gd")
const Handler = preload("res://mob_sim/abilities/ability_handler.gd")
const HandlerRegistry = preload("res://mob_sim/abilities/handler_registry.gd")
const Loader = preload("res://mob_sim/definitions/definition_loader.gd")
const Enums = preload("res://mob_sim/definitions/definition_enums.gd")
const Events = preload("res://mob_sim/mob_events.gd")
const Locomotion = preload("res://mob_sim/mob_locomotion.gd")
const Party = preload("res://mob_sim/mob_party.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Release = preload("res://mob_sim/mob_release.gd")
const Rules = preload("res://mob_sim/mob_rules.gd")
const Species = preload("res://mob_sim/mob_species.gd")
const Motion = preload("res://mob_sim/abilities/committed_motion.gd")
const SustainedSupport=preload("res://mob_sim/mob_sustained_support.gd")
const DirectionalScreen=preload("res://mob_sim/abilities/directional_screen.gd")
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Landing=preload("res://mob_sim/abilities/certified_landing.gd")
const Pressure=preload("res://mob_sim/abilities/health_pressure.gd")
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const SonicRelay=preload("res://mob_sim/abilities/sonic_relay.gd")
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const TerrainMotion=preload("res://assets/terrain_m02/terrain_actor_motion.gd")

const MAX_LEAD_SPEED := 6.0
const BUFF_NEIGHBOURS := 16
const MIN_WINDUP_TICKS := 1
## A player standing in a hazard is hit at most this often by it.
const HAZARD_HIT_TICKS := 30
const MUTATION_BITS := 5
## How long a mob waits after a handler refuses its attack, as the legacy rites do.
const REFUSE_TICKS := 24

## One placed hazard. Hosts that resolve their own hits read these from each release instead.
class Hazard extends RefCounted:
	var point := Vector2.ZERO
	var radius := 0.0
	var activate := 0
	var until := 0
	var kind := 0
	var damage := 0.0
	## Hosts that place their own hazards use these milliseconds.
	var delay_ms := 0
	var duration_ms := 0
	var slot := -1
	var generation := 0
	var next_hit := PackedInt32Array()
	var wave:Dictionary={}
	var travel:=false
	var next_global:=0
	var runner:Dictionary={}
	var runner_config:Dictionary={}

var pool: Pool
var party: Party
var species: Species
var rules: Rules
var events: Events
var locomotion: Locomotion
var support:SustainedSupport
## When true this layer hits the party itself. Training and the synthetic arena use this.
var resolve_hits := false
## Releases made this tick, for a host that resolves hits with its own rules.
var releases: Array[Release] = []
var hazards: Array[Hazard] = []
## Pending extra pulses: Release, remaining pulses, interval ticks, due tick.
var _repeats: Array = []
## Ability handlers and the port they use to reach the world. MobSim sets the port.
var handlers := HandlerRegistry.new()
var port: RefCounted
## The release planned at each wind-up, by slot.
var _pending := {}
## Sparse active committed motions; the live adapter retains the value
## snapshot in the authoritative encounter roster for rollback/suspension.
var _motions := {}
## Where hazards are registered for observation. MobSim sets it.
var fields: RefCounted


func _init(mob_pool: Pool, mob_party: Party, table: Species, game_rules: Rules, event_log: Events, mover: Locomotion) -> void:
	pool = mob_pool
	party = mob_party
	species = table
	rules = game_rules
	events = event_log
	locomotion = mover
	support=SustainedSupport.new(pool,party,species,locomotion)


func refresh_support(tick:int=-1)->void:
	support.refresh_native(rules.perception)
	support.refresh_players(support.clear,_committed_trail_scale)
	refresh_dormancy(tick)
	refresh_manifest()
	refresh_hatches()
	refresh_reanimation()

func refresh_reanimation()->void:
	for slot in pool.active:
		var kind:int=pool.species[slot]
		if not species.revival_kit(kind):continue
		var config:Dictionary=species.tables.row_revival[species.tables.row(kind,Enums.Slot.BASIC)]
		var ready:bool=port!=null and (not port.revival_targets(slot,config).is_empty() if port.revival_enabled(slot) else not port.corpses(slot,float(config.reach)).is_empty())
		pool.revival_available[slot]=int(ready)

func refresh_hatches()->void:
	for slot in pool.active:
		if species.ids[pool.species[slot]]=="broodmother":
			pool.hatch_available[slot]=int(port!=null and port.stalkling_room(slot))

func refresh_manifest()->void:
	for slot in pool.active:
		if not species.manifest_kit(pool.species[slot]):continue
		if pool.concealment[slot]!=0:
			locomotion.hold(slot)
			_dormant_points[slot]=_motion_position(slot)
			pool.manifest_count[slot]=0
		else:pool.manifest_count[slot]=clampi(port.manifest_nodes(slot).size()-1,0,2) if port!=null else 0


## A dormant creature does not spend an attack or roam. The ordinary sensory
## or accepted-hit engagement is the only wake admission. The shared executor
## consumes the mechanical hold in the same command array as support fields.
func refresh_dormancy(tick:int=-1)->void:
	if tick<0:tick=locomotion.last_step_tick()+1
	_dormant_points.clear()
	for slot in pool.active:
		if species.tables.species_directional_screen[pool.species[slot]]!=0:
			# The support HOLD command also refuses every attack proposal;
			# a planted fern must still be able to start its close grasp.
			# Effective speed and this crowd constraint are enough.
			if not pool.screens[slot].is_empty():_dormant_points[slot]=_motion_position(slot)
		if pool.opening_pending[slot]!=0:
			var point:=_motion_position(slot)
			if point.distance_to(_opening_anchor(slot))>Motion.EPSILON and pool.windup_until[slot]<=0:
				_consume_opening(slot,tick,"displaced")
			else:_dormant_points[slot]=point
		var ms:int=species.tables.species_dormant_wake_ms[pool.species[slot]]
		if ms<=0:continue
		if pool.dormancy[slot]==1 and pool.engaged[slot]!=0:
			pool.dormancy[slot]=2
			pool.wake_until[slot]=tick+Clock.from_ms(float(ms))
			pool.ready_at[slot]=maxi(pool.ready_at[slot],pool.wake_until[slot])
			_wake_changed(slot,2,ms)
		if pool.dormancy[slot]==2 and tick>=pool.wake_until[slot]:
			pool.dormancy[slot]=0
			pool.wake_until[slot]=0
			pool.prompt_decision(slot,tick)
			_wake_changed(slot,0,0)
		pool.support_mode[slot]=int(pool.dormancy[slot]!=0)
		if pool.dormancy[slot]!=0:_dormant_points[slot]=_motion_position(slot)


# A dormant rock cannot slide as other actors navigate past it. As with
# planted support, this only cancels crowd separation in the sim, never
# an external displacement already admitted by the ordinary roster.
var _dormant_points:Dictionary={}
func constrain_dormancy(authoritative:Callable=Callable())->void:
	for slot:int in _dormant_points:
		if pool.alive[slot]==0 or (pool.concealment[slot]==0 and pool.dormancy[slot]==0 and pool.opening_pending[slot]==0 and pool.screens[slot].is_empty() and not landing_recovery(slot,locomotion.last_step_tick()) and not grounded_ring(slot,locomotion.last_step_tick()) and not pressure_held(slot,locomotion.last_step_tick())):continue
		var at:Vector2=authoritative.call(slot) if authoritative.is_valid() else _dormant_points[slot]
		if at.is_finite() and not _motion_position(slot).is_equal_approx(at):locomotion.snap(slot,at)


func _wake_changed(_slot:int,_phase:int,_duration_ms:int)->void:
	pass


func is_opening(slot:int,attack:int)->bool:
	return species.tables!=null and species.tables.species_opening_slot[pool.species[slot]]==attack


func _opening_anchor(slot:int)->Vector2:
	return Vector2(pool.spawn_x[slot],pool.spawn_z[slot])


func _consume_opening(slot:int,tick:int,reason:String)->void:
	if pool.opening_pending[slot]==0:return
	pool.opening_pending[slot]=0
	pool.prompt_decision(slot,tick)
	_opening_changed(slot,reason)


func _opening_changed(_slot:int,_reason:String)->void:
	pass


## The opener cannot be manufactured by a normal attack, re-aimed at release
## or admitted if a different path/landing would be needed. A valid source
## may remain attached after a blocked or interrupted attempt.
func _lock_opening_path(release:Release,tick:int)->bool:
	var slot:=release.slot
	if pool.opening_pending[slot]==0 or not _motion_allowed(slot,tick) or release.origin.distance_to(_opening_anchor(slot))>Motion.EPSILON:return false
	var reach:float=species.attack_range[pool.species[slot]*Species.ATTACKS+release.attack]+pool.reach_bonus[slot]
	if not Motion.valid_path(release.origin,release.aim,release.aim,reach):return false
	if _motion_travel(slot,release.origin,release.aim).distance_to(release.aim)>Motion.EPSILON:return false
	release.landing=release.aim
	return true


func _execute_opening(release:Release,tick:int)->bool:
	var slot:=release.slot
	if pool.opening_pending[slot]==0:return false
	var at:=_motion_position(slot)
	if at.distance_to(release.origin)>Motion.EPSILON or at.distance_to(_opening_anchor(slot))>Motion.EPSILON:
		_consume_opening(slot,tick,"displaced")
		return false
	if not _motion_allowed(slot,tick) or _motion_travel(slot,at,release.landing).distance_to(release.landing)>Motion.EPSILON:return false
	var landed:=_move_motion(slot,release.landing)
	var accepted:=landed.distance_to(release.landing)<=Motion.EPSILON
	if accepted or landed.distance_to(at)>Motion.EPSILON:_consume_opening(slot,tick,"launched" if accepted else "displaced")
	return accepted

func _committed_trail_scale(at:Vector2)->float:
	var result:=1.0
	for slot:int in _motions:
		var record:Dictionary=_motions[slot]
		if _motion_current(slot,int(record.generation)) and _motion_position(slot).distance_to(record.state.point)<=Motion.EPSILON:
			result=minf(result,Motion.trail_scale(record.state,at,_motion_clear))
	return result

func constrain_support()->void:
	support.constrain()
	constrain_dormancy()


func in_reach(slot: int, attack: int, player: int) -> bool:
	if stationary_ring(slot,attack) or pressure_blast(slot,attack):return party.targetable(player)
	var at := pool.species[slot] * Species.ATTACKS + attack
	var distance := pool.distance_to(slot, party.x[player], party.z[player])
	return distance <= species.attack_range[at] + pool.reach_bonus[slot] and distance >= species.attack_min_range[at]


## Starts a wind-up if every rule allows it. The brain cannot skip any of these checks.
func begin(slot: int, attack: int, player: int, tick: int) -> bool:
	if tick < pool.stun_until[slot] or not party.targetable(player) or not rules.attack_ready(slot, attack, tick):
		return false
	if not in_reach(slot, attack, player) or not rules.can_claim_attacker(player):
		return false
	var at := pool.species[slot] * Species.ATTACKS + attack
	var x := pool.xz[slot * 2]
	var z := pool.xz[slot * 2 + 1]
	if species.attack_sight[at] != 0 and locomotion.world.sight_clear(x, z, party.x[player], party.z[player], 0.0) == 0:
		return false
	var release := preview(slot, attack, player)
	if release.ability=="willow_snare" and release.origin.distance_squared_to(release.aim)<.0001:return false
	if not gate(release, tick):
		return false
	if is_motion(release.row) and not _lock_motion_path(release,tick):return false
	if is_runner(release.row) and not lock_runner(release):return false
	if is_relay(release.row) and not lock_relay(release):return false
	if is_manifest(release.row) and not lock_manifest(release):return false
	if is_opening(slot,attack) and not _lock_opening_path(release,tick):return false
	if certified_landing(release.row):
		if stationary_species(slot) and not choose_air_landing(release):return false
		if not _certified_landing_valid(release,tick):return false
		release.build(species.tables,locomotion.world,_radius_growth(slot),pool.flags[slot]&Pool.FLAG_ELITE!=0,slot%2==1)
		release.data.locked=true
	if stationary_ring(slot,attack):
		if not _ring_fits_at(slot,release.origin):return false
		release.build(species.tables,locomotion.world,0.0,false,slot%2==1)
		release.data.locked=true
	if pressure_blast(slot,attack):
		release.build(species.tables,locomotion.world,0.0,false,false)
		release.data.locked=true
	_pending[slot] = release
	consume_pressure(slot,attack)
	if rules.actions != null:
		rules.actions.spend(slot, attack)
	var aim := release.landing if is_motion(release.row) else release.aim
	var ticks := maxi(maxi(MIN_WINDUP_TICKS, species.attack_min_windup[at]), roundi(species.attack_windup[at] * pool.windup_scale[slot]))
	party.attackers[player] += 1
	pool.windup_until[slot] = tick + ticks
	pool.windup_attack[slot] = attack
	pool.aim_player[slot] = player
	pool.aim_x[slot] = aim.x
	pool.aim_z[slot] = aim.y
	locomotion.hold(slot)
	events.push(Events.Kind.WINDUP, tick, slot, pool.generation[slot], attack, ticks, aim.x, aim.y,
		pool.damage[slot], species.attack_area[at], x, z)
	return true


## The release a wind-up would lock, before any handler adjusts it.
func preview(slot: int, attack: int, player: int) -> Release:
	var at := pool.species[slot] * Species.ATTACKS + attack
	var release := Release.new()
	release.slot = slot
	release.generation = pool.generation[slot]
	release.row = species.attack_row[at]
	release.attack = attack
	release.player = player
	release.origin = Vector2(pool.xz[slot * 2], pool.xz[slot * 2 + 1])
	release.aim = _aim(slot, at, player)
	if stationary_ring(slot,attack) or pressure_blast(slot,attack):release.aim=release.origin+Vector2.RIGHT
	var shape := species.attack_shape[at]
	release.landing = release.aim if shape == Species.Shape.DASH or shape == Species.Shape.LEAP else release.origin
	release.damage = pool.damage[slot]
	if release.row >= 0:
		var ability = Loader.shared().abilities[species.tables.row_ability[release.row]]
		release.ability = ability.id
		release.legacy = ability.legacy
	return release


## Runs the ability's handler before a wind-up: an approach step first, then its plan. Returns false
## when the wind-up should not start now.
func gate(release: Release, tick: int) -> bool:
	var handler: Handler = handlers.for_row(species.tables, release.row)
	if handler == null or port == null:
		return true
	var goal := handler.approach(port, release)
	if goal.is_finite():
		pool.approach_until[release.slot] = tick + Handler.APPROACH_TICKS
		pool.approach_x[release.slot] = goal.x
		pool.approach_z[release.slot] = goal.y
		return false
	if not handler.plan(port, release):
		pool.ready_at[release.slot] = maxi(pool.ready_at[release.slot], tick + REFUSE_TICKS)
		return false
	return true


## Leads the target by the ability's lead time. Charges and leaps stop at their reach.
func _aim(slot: int, at: int, player: int) -> Vector2:
	var origin := Vector2(pool.xz[slot * 2], pool.xz[slot * 2 + 1])
	var velocity := Vector2(party.vx[player], party.vz[player]).limit_length(MAX_LEAD_SPEED)
	var point := Vector2(party.x[player], party.z[player]) + velocity * species.attack_lead[at]
	var shape := species.attack_shape[at]
	if shape == Species.Shape.DASH or shape == Species.Shape.LEAP:
		return origin + (point - origin).limit_length(species.attack_range[at] + pool.reach_bonus[slot])
	return point


func tick_windups(tick: int) -> void:
	releases.clear()
	_tick_motions(tick)
	for slot in pool.active:
		if pool.windup_until[slot] > 0 and tick >= pool.windup_until[slot]:
			_release(slot, tick)
	if not _repeats.is_empty():
		_tick_repeats(tick)
	if resolve_hits and not hazards.is_empty():
		_tick_hazards(tick)


func _release(slot: int, tick: int) -> void:
	var attack := pool.windup_attack[slot]
	var at := pool.species[slot] * Species.ATTACKS + attack
	var shape := species.attack_shape[at]
	var player := pool.aim_player[slot]
	var origin := Vector2(pool.xz[slot * 2], pool.xz[slot * 2 + 1])
	var paired: bool = species.has_sequences and not species.tables.species_sequence[pool.species[slot]].is_empty()
	var committed: Release = _pending.get(slot)
	var moving := is_motion(species.attack_row[at])
	var opening:=is_opening(slot,attack)
	var certified:=certified_landing(species.attack_row[at])
	var grounded_attack:=stationary_ring(slot,attack)
	var blast:=pressure_blast(slot,attack)
	var runner:=is_runner(species.attack_row[at])
	var relay:=is_relay(species.attack_row[at])
	var manifest:=is_manifest(species.attack_row[at])
	var hatch:=species.ids[pool.species[slot]]=="broodmother" and attack==Enums.Slot.BASIC
	var revival:=species.revival_kit(pool.species[slot]) and attack==Enums.Slot.BASIC
	var screen_kit:bool=species.tables.species_directional_screen[pool.species[slot]]!=0
	if (paired or moving or opening or certified or blast or runner or relay or manifest or hatch or revival) and (committed == null or committed.generation != pool.generation[slot]
			or committed.attack != attack or not species.sequence_allows(pool.species[slot], attack, pool.sequence_step[slot])):
		# Never synthesize a missed sequence beat from a new live target.
		interrupt(slot, REFUSE_TICKS, tick)
		return
	if blast and committed.origin.distance_to(origin)>=Landing.EPS:
		interrupt(slot,REFUSE_TICKS,tick)
		return
	if screen_kit and (committed==null or committed.generation!=pool.generation[slot] or committed.attack!=attack or not DirectionalScreen.source_aligned(committed.origin,origin) or not rules.screen_allows(slot,attack)):
		interrupt(slot, REFUSE_TICKS, tick)
		return
	_finish_windup(slot)
	pool.prompt_decision(slot, tick)
	var recovery_ticks:=roundi(species.attack_recovery[at]*pool.recovery_scale[slot]*pool.support_recovery[slot])
	pool.ready_at[slot] = tick + recovery_ticks
	pool.cooldown_until[slot * pool.attacks + attack] = maxi(pool.ready_at[slot], tick + species.attack_cooldown[at])
	if relay and not authorize_relay(committed,origin):
		_pending.erase(slot)
		finish_relay_chain(slot,attack,false)
		events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot])
		return
	if manifest and not authorize_manifest(committed):
		_pending.erase(slot)
		events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot])
		return
	if runner:
		_pending.erase(slot)
		if not runner_aligned(committed,origin):
			events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot]);return
		if resolve_hits and hazards.size()>=32:return
		pool.runner_phase[slot]=(pool.runner_phase[slot]+1)%Runner.PATTERNS.size()
		events.push(Events.Kind.RELEASE,tick,slot,pool.generation[slot],attack,shape|(player<<8),committed.aim.x,committed.aim.y,pool.damage[slot],species.attack_area[at],origin.x,origin.y)
		releases.append(committed)
		if resolve_hits:_start_runner(committed,tick)
		return
	if grounded_attack:
		pool.stationary_until[slot]=pool.ready_at[slot]
		if committed.origin.distance_to(origin)>=Landing.EPS or not _ring_fits_at(slot,origin):
			_pending.erase(slot);rules.finish_sequence(slot,attack,false)
			events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot])
			return
	if certified:
		# The warning has already spent this action. A newly blocked landing
		# retains its nominal recovery/cooldown, but does not damage or move.
		if not _certified_landing_valid(committed,tick):
			_pending.erase(slot);rules.finish_sequence(slot,attack,false)
			events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot])
			return
		locomotion.snap(slot,committed.landing)
	elif opening:
		if not _execute_opening(committed,tick):
			_pending.erase(slot)
			return
	elif shape == Species.Shape.DASH or shape == Species.Shape.LEAP:
		locomotion.displace(slot, pool.aim_x[slot], pool.aim_z[slot])
	var release: Release = _pending.get(slot)
	_pending.erase(slot)
	if moving:
		events.push(Events.Kind.RELEASE,tick,slot,pool.generation[slot],attack,shape|(player<<8),release.landing.x,release.landing.y,
			pool.damage[slot],species.attack_area[at],release.origin.x,release.origin.y)
		releases.append(release)
		_start_motion(release,tick,recovery_ticks,pool.damage[slot],{})
		return
	if release == null or release.generation != pool.generation[slot]:
		release = preview(slot, attack, player)
	release.origin = origin
	release.landing = Vector2(pool.xz[slot * 2], pool.xz[slot * 2 + 1])
	if release.row >= 0 and not release.data.get("locked", false):
		release.areas.clear()
		release.points.clear()
		release.build(species.tables, locomotion.world, _radius_growth(slot), pool.flags[slot] & Pool.FLAG_ELITE != 0, slot % 2 == 1)
	events.push(Events.Kind.RELEASE, tick, slot, pool.generation[slot], attack, shape | (player << 8),
		release.aim.x, release.aim.y, pool.damage[slot], species.attack_area[at], origin.x, origin.y)
	releases.append(release)
	var handler: Handler = handlers.for_row(species.tables, release.row)
	var generic := handler == null or port == null or handler.resolve(port, release)
	if generic and not release.areas.is_empty() and species.tables.species_phase_shell[pool.species[slot]]!=0:pool.shell_open_until[slot]=pool.ready_at[slot]
	rules.finish_sequence(slot, attack, generic and not release.areas.is_empty())
	finish_relay_chain(slot,attack,generic and not release.areas.is_empty())
	if generic:
		_apply_effects(release, tick, true)
		if manifest:finish_manifest(release)
	for follow in release.follow_ups:
		var delay := Clock.from_ms(float(follow.data.get("delay_ms", 0)))
		_repeats.append([follow, 1, delay, tick + delay])


## Extra radius from mutations such as Reach and Spores.
func _radius_growth(slot: int) -> float:
	var grow := 0.0
	var mutations := pool.mutations[slot]
	for bit in MUTATION_BITS:
		if mutations & (1 << bit) != 0 and bit < species.tables.mutation_radius_bonus.size():
			grow += species.tables.mutation_radius_bonus[bit]
	return grow


func is_motion(row:int)->bool:
	return row>=0 and species.tables.row_motion_ms[row]>0

func certified_landing(row:int)->bool:
	return row>=0 and species.tables.row_certified_landing[row]!=0

func is_runner(row:int)->bool:
	return row>=0 and not species.tables.row_runner[row].is_empty()


func is_relay(row:int)->bool:
	return row>=0 and not species.tables.row_relay[row].is_empty()


func is_manifest(row:int)->bool:
	return row>=0 and not species.tables.row_manifest[row].is_empty()


func lock_manifest(release:Release)->bool:
	var row:=release.row
	var mode:String=species.tables.row_manifest[row].mode
	var record:={"sites":PackedVector2Array(),"swaps":[],"links":[]}
	var nodes:Array=port.manifest_nodes(release.slot) if port!=null else []
	if mode=="spell":
		release.build(species.tables,locomotion.world,0.0,false,false)
		if nodes.size()>1:
			for node in nodes:
				if node.slot!=release.slot:record.swaps.append(node)
		elif port!=null and port.can_manifest(release.slot):
			record.sites=Manifest.sites(release.origin,release.aim,port.manifest_site,port.line_clear)
	else:
		if port==null:return false
		record.links=Manifest.links(nodes,float(species.tables.row_width[row])+Release.CONTACT_PADDING,port.line_clear)
		if record.links.is_empty():return false
	release.data.manifest=record
	append_manifest_links(release)
	release.data.locked=true
	return true


func append_manifest_links(release:Release)->void:
	for edge in release.data.manifest.links:
		var area:=Release.Area.new()
		area.part=Release.Part.LANE;area.from=edge.a.point;area.to=edge.b.point
		area.width=species.tables.row_width[release.row]
		release.areas.append(area)


func authorize_manifest(release:Release)->bool:
	if species.tables.row_manifest[release.row].mode=="spell":return true
	if port==null:return false
	var nodes:Array=port.manifest_nodes(release.slot)
	var surviving:Array=[]
	for edge in release.data.manifest.links:
		if Manifest.current(edge.a,nodes) and Manifest.current(edge.b,nodes) and port.line_clear(edge.a.point,edge.b.point,float(species.tables.row_width[release.row])+Release.CONTACT_PADDING):
			surviving.append(edge)
	release.data.manifest.links=surviving
	release.areas.clear()
	append_manifest_links(release)
	return not surviving.is_empty()


func finish_manifest(release:Release)->void:
	var config:Dictionary=species.tables.row_manifest[release.row]
	if config.mode!="spell" or port==null:return
	var record:Dictionary=release.data.manifest
	if not record.sites.is_empty():
		if port.position(release.slot).distance_to(release.origin)<Manifest.EPS:port.manifest_create(release.slot,record.sites,float(config.copy_hp_fraction))
	elif port.position(release.slot).distance_to(release.origin)<Manifest.EPS:
		for node in record.swaps:
			if port.manifest_swap(release.slot,node):break


func lock_relay(release:Release)->bool:
	if release.origin.distance_squared_to(release.aim)<.0001:return false
	var row:=release.row
	var config:Dictionary=species.tables.row_relay[row]
	var candidates:Array=[]
	var relay:Dictionary={}
	if port!=null:
		for ally in port.fighters(release.slot,release.origin,float(species.tables.row_radius[row])):
			candidates.append({"slot":ally,"point":port.position(ally),"token":port.relay_token(ally)})
		relay=SonicRelay.choose(release.origin,release.aim,float(species.tables.row_radius[row]),float(config.extension),int(config.chain_count)>1 and pool.chorus_remaining[release.slot]>0,candidates,func(a:Vector2,b:Vector2)->bool:return port.line_clear(a,b))
		if relay.get("mode","")=="bend":release.aim=relay.point
	release.data.relay=relay
	release.data.chain_before=int(pool.chorus_remaining[release.slot])
	release.build(species.tables,locomotion.world,0.0,false,false)
	append_relay_area(release)
	release.data.locked=true
	return true


func append_relay_area(release:Release)->void:
	var relay:Dictionary=release.data.get("relay",{})
	if relay.is_empty():return
	var area:=Release.Area.new()
	area.part=Release.Part.SECTOR
	area.from=relay.point
	area.facing=relay.facing
	area.radius=float(species.tables.row_relay[release.row].extension)
	area.span=species.tables.row_span[release.row]
	release.areas.append(area)


func authorize_relay(release:Release,origin:Vector2)->bool:
	if release==null or release.origin.distance_to(origin)>=Landing.EPS or int(release.data.get("chain_before",-1))!=pool.chorus_remaining[release.slot]:return false
	var relay:Dictionary=release.data.get("relay",{})
	if not relay.is_empty() and (port==null or port.relay_token(int(relay.slot))!=int(relay.token) or not SonicRelay.current(relay,origin,port.relay_token(int(relay.slot)),port.position(int(relay.slot)),func(a:Vector2,b:Vector2)->bool:return port.line_clear(a,b))):
		release.areas.resize(1)
		release.data.relay={}
	return true


func finish_relay_chain(slot:int,attack:int,accepted:bool)->void:
	if not species.relay_kit(pool.species[slot]):return
	var row:int=species.attack_row[pool.species[slot]*Species.ATTACKS+attack]
	if not is_relay(row) or int(species.tables.row_relay[row].chain_count)<=1:return
	var remaining:=int(pool.chorus_remaining[slot])
	pool.chorus_remaining[slot]=(int(species.tables.row_relay[row].chain_count)-1 if remaining==0 else remaining-1) if accepted else 0
	if pool.chorus_remaining[slot]>0:
		pool.cooldown_until[slot*pool.attacks+attack]=pool.ready_at[slot]

func _runner_clear(a:Vector2,b:Vector2,width:float)->bool:
	return locomotion.world.clearance(b.x,b.y)>width and locomotion.world.line_clear(a.x,a.y,b.x,b.y,width)!=0

func lock_runner(release:Release)->bool:
	var config:Dictionary=species.tables.row_runner[release.row]
	var pattern:int=pool.runner_phase[release.slot]
	var path:=Runner.points(release.origin,release.aim,pattern,float(config.length),release.slot%2==1)
	if not Runner.fits(path,float(species.tables.row_width[release.row]),_runner_clear):return false
	release.points=path
	release.landing=release.origin
	release.data.runner_pattern=pattern
	release.data.locked=true
	return true

func runner_aligned(release:Release,source:Vector2)->bool:
	var config:Dictionary=species.tables.row_runner[release.row]
	return release.origin.distance_to(source)<Landing.EPS and Runner.valid_path(release.points,release.origin,release.aim,int(release.data.get("runner_pattern",-1)),float(config.length),release.slot%2==1) and Runner.fits(release.points,float(species.tables.row_width[release.row]),_runner_clear)

func _start_runner(release:Release,tick:int)->void:
	var config:Dictionary=species.tables.row_runner[release.row]
	var hazard:=Hazard.new()
	hazard.point=release.origin;hazard.radius=species.tables.row_width[release.row];hazard.damage=release.damage*species.tables.effect_scale[species.tables.row_effect_start[release.row]]
	hazard.activate=tick;hazard.until=tick+Clock.from_ms(Runner.total_ms(config))
	hazard.slot=release.slot;hazard.generation=release.generation;hazard.runner=Runner.begin(release.points);hazard.runner_config=config
	hazards.append(hazard)
	# The existing field observation is circular. Publish sampled settled
	# geometry with its real timing, without widening the input contract.
	if fields!=null:
		var start:=tick+Clock.from_ms(config.advance_ms)
		var end:=start+Clock.from_ms(config.settled_ms)
		for point in release.points:fields.add(0,point,hazard.radius,start,end)

func _advance_runner(hazard:Hazard,tick:int)->bool:
	if pool.generation[hazard.slot]!=hazard.generation:return false
	var state:Dictionary=hazard.runner;var config:Dictionary=hazard.runner_config
	var elapsed:=float(roundi(float(tick-hazard.activate)*Clock.DT*1000.0))
	var next:=Runner.next_front(state,elapsed,config)
	var pulse:=Runner.pulse_due(state,elapsed,config)
	var advancing:=next>float(state.front)
	for player in party.count:
		if not party.targetable(player):continue
		var at:=Vector2(party.x[player],party.z[player])
		var phase:=0 if advancing else 1
		if not advancing and pulse<=int(state.pulse):continue
		var first:=float(state.front) if advancing else 0.0
		var last:=next if advancing else Runner.length(state.path)
		var contact:=Runner.contact(state.path,first,last,at,hazard.radius,func(a:Vector2,b:Vector2):return locomotion.world.line_clear(a.x,a.y,b.x,b.y,0.0)!=0)
		if contact.is_finite():Runner.queue(state,player,phase,contact)
	state.front=next
	if not advancing:state.pulse=pulse
	while not state.pending.is_empty():
		var receipt:Dictionary=state.pending[0]
		var player:int=receipt.life
		var damage:float=hazard.damage*(1.0 if receipt.stage==0 else float(config.settled_scale))
		events.push(Events.Kind.HIT,tick,hazard.slot,hazard.generation,player,0,party.x[player],party.z[player],damage,0.0,receipt.point.x,receipt.point.y)
		Runner.claim(state)
	if fields!=null and advancing and tick%6==0:
		var visible:=Runner.slice(state.path,0.0,next)
		if not visible.is_empty():fields.add(0,visible[-1],hazard.radius,tick,tick+6)
	return Runner.phase(elapsed,config)<4

func pressure_blast(slot:int,attack:int)->bool:
	return attack==Enums.Slot.SPECIAL and not pool.pressure[slot].is_empty()

func consume_pressure(slot:int,attack:int)->void:
	if pressure_blast(slot,attack):pool.pressure[slot].spent+=1

func pressure_held(slot:int,tick:int)->bool:
	return not pool.pressure[slot].is_empty() and (pool.pressure[slot].spent<pool.pressure[slot].reached or pool.windup_until[slot]>0 or tick<pool.ready_at[slot])

## Queued threshold beats run after the active commitment and its recovery.
## Neither queued beats nor stationary ordinary recovery produce travel.
func pressure_origins(tick:int)->Dictionary:
	var origins:Dictionary={}
	for slot in pool.active:
		if pool.pressure[slot].is_empty():continue
		var queued:bool=pool.pressure[slot].spent<pool.pressure[slot].reached
		if pressure_held(slot,tick):
			locomotion.hold(slot)
			_dormant_points[slot]=_motion_position(slot)
			if queued and rules.attack_ready(slot,Enums.Slot.SPECIAL,tick):
				var player:=_stationary_target(slot)
				if player>=0:begin(slot,Enums.Slot.SPECIAL,player,tick)
		elif resolve_hits and not locomotion.is_holding(slot):
			origins[slot]=_motion_position(slot)
	return origins

func sample_pressure_steps(origins:Dictionary,tick:int)->void:
	for slot:int in origins:
		if pool.alive[slot]==0 or locomotion.is_holding(slot) or locomotion.commands[slot*Locomotion.STRIDE+Locomotion.AT_SPEED]<=0.0:continue
		var config:Dictionary=species.tables.species_health_pressure[pool.species[slot]]
		var step:=Pressure.advance(origins[slot],_motion_position(slot),float(pool.pressure[slot].distance),float(config.spacing))
		pool.pressure[slot].distance=step.distance
		for at in step.points:
			if hazards.size()>=32 or locomotion.world.clearance(at.x,at.y)<=float(config.radius):continue
			var ember:=Hazard.new()
			ember.point=at;ember.radius=config.radius;ember.kind=Enums.Hazard.EMBER
			ember.activate=tick+Clock.from_ms(config.delay_ms);ember.until=ember.activate+Clock.from_ms(config.duration_ms)
			ember.next_global=ember.activate;ember.travel=true;ember.slot=slot;ember.generation=pool.generation[slot];ember.damage=pool.damage[slot]*float(config.damage_scale)
			ember.next_hit.resize(party.count);ember.next_hit.fill(0)
			hazards.append(ember)
			if fields!=null:fields.add(0,ember.point,ember.radius,ember.activate,ember.until)

func certified_base(slot:int)->bool:
	return certified_landing(species.tables.row(pool.species[slot],Enums.Slot.BASIC))

func stationary_species(slot:int)->bool:
	return species.tables.species_stationary_followup[pool.species[slot]]!=0

func stationary_ring(slot:int,attack:int)->bool:
	return attack==Enums.Slot.SPECIAL and stationary_species(slot) and pool.sequence_step[slot]==1

func grounded_ring(slot:int,tick:int)->bool:
	return Landing.grounded(stationary_species(slot),pool.sequence_step[slot],pool.stationary_until[slot],tick)

func has_landing_followup(slot:int)->bool:
	return pool.sequence_step[slot]==1 and certified_base(slot)

func landing_recovery(slot:int,tick:int)->bool:
	return has_landing_followup(slot) and pool.windup_until[slot]==0 and tick<pool.ready_at[slot]

## Shared post-intent movement admission. It does not pick a target or an
## attack for the brain. Hold the genuine landing recovery; then an accepted
## attack seek command fits its selected actual reach, in either beat.
func fit_certified_motion(tick:int)->void:
	for slot in pool.active:
		if species.relay_kit(pool.species[slot]) and pool.windup_until[slot]==0:
			var selected:int=rules.contract.attack_slot[pool.behaviour[slot]]
			if selected>=0:
				locomotion.fit_player_seek(slot,species.attack_range[pool.species[slot]*Species.ATTACKS+selected]+pool.reach_bonus[slot])
		if not certified_base(slot):continue
		if grounded_ring(slot,tick):
			locomotion.hold(slot);_dormant_points[slot]=_motion_position(slot)
			if pool.sequence_step[slot]==1 and pool.windup_until[slot]==0 and rules.attack_ready(slot,Enums.Slot.SPECIAL,tick):
				# Completion of a self-centered ring is a mechanic of the
				# accepted landing, not another target-selection strategy.
				if not _ring_fits_at(slot,_motion_position(slot)):
					_stationary_refused(slot,tick)
				else:
					var player:=_stationary_target(slot)
					if player>=0:begin(slot,Enums.Slot.SPECIAL,player,tick)
			continue
		if pool.windup_until[slot]>0:continue
		if landing_recovery(slot,tick):
			locomotion.hold(slot)
			_dormant_points[slot]=_motion_position(slot)
			continue
		var attack:=rules.contract.attack_slot[pool.behaviour[slot]]
		if attack in [Enums.Slot.BASIC,Enums.Slot.SPECIAL] and species.sequence_allows(pool.species[slot],attack,pool.sequence_step[slot]):
			var reach:float=species.attack_range[pool.species[slot]*Species.ATTACKS+attack]+pool.reach_bonus[slot]
			locomotion.fit_player_seek(slot,reach)

func _stationary_target(slot:int)->int:
	var selected:=int(pool.enemy_target[slot])-1
	if selected>=0 and selected<party.count and party.targetable(selected):return selected
	var nearest:=-1;var best:=INF
	for player in party.count:
		if not party.targetable(player):continue
		var distance:=pool.distance_to(slot,party.x[player],party.z[player])
		if distance<best:nearest=player;best=distance
	return nearest

func _stationary_refused(slot:int,tick:int)->void:
	if rules.finish_sequence(slot,Enums.Slot.SPECIAL,false):events.push(Events.Kind.INTERRUPT,tick,slot,pool.generation[slot])

func _ring_fits_at(slot:int,at:Vector2)->bool:
	if locomotion.world.clearance(at.x,at.y)<=Species.BODY_RADIUS:return false
	return Landing.ring_fits(species.tables,species.tables.row(pool.species[slot],Enums.Slot.SPECIAL),at,locomotion.world,
		func(a:Vector2,b:Vector2,radius:float):return locomotion.world.clearance(b.x,b.y)>radius and locomotion.world.line_clear(a.x,a.y,b.x,b.y,.12)!=0)

func _landing_clear(slot:int,a:Vector2,b:Vector2)->bool:
	if locomotion.world.clearance(b.x,b.y)<=Species.BODY_RADIUS:return false
	if stationary_species(slot):
		var radius:=maxf(Species.BODY_RADIUS,species.hit_radius[pool.species[slot]])
		return locomotion.world.sight_clear(a.x,a.y,b.x,b.y,radius)!=0 and _ring_fits_at(slot,b)
	return locomotion.world.line_clear(a.x,a.y,b.x,b.y,Species.BODY_RADIUS)!=0

func choose_air_landing(release:Release)->bool:
	var at:=pool.species[release.slot]*Species.ATTACKS+release.attack
	var mark:=Landing.choose(release.origin,release.aim,species.attack_min_range[at],species.attack_range[at]+pool.reach_bonus[release.slot],
		func(a:Vector2,b:Vector2):return _landing_clear(release.slot,a,b))
	if not mark.is_finite():return false
	release.aim=mark;release.landing=mark
	return true

func _certified_landing_valid(release:Release,tick:int)->bool:
	return Landing.valid(release.origin,release.aim,release.landing,_motion_position(release.slot),_motion_allowed(release.slot,tick),
		func(a:Vector2,b:Vector2):return _landing_clear(release.slot,a,b))


func _motion_position(slot:int)->Vector2:
	return Vector2(pool.xz[slot*2],pool.xz[slot*2+1])


func _motion_clear(from:Vector2,to:Vector2)->bool:
	return locomotion.world.line_clear(from.x,from.y,to.x,to.y,0.0)!=0


## Native certification uses the same sampled continuous terrain travel
## contract. The live port supplies the actual Battlefield queries instead.
func _motion_travel(slot:int,from:Vector2,to:Vector2)->Vector2:
	var radius:=maxf(Species.BODY_RADIUS,species.hit_radius[pool.species[slot]])
	return TerrainMotion.travel(from,to,radius,
		func(at:Vector2,r:float):return locomotion.world.clearance(at.x,at.y)>r,
		func(a:Vector2,b:Vector2,r:float):return locomotion.world.line_clear(a.x,a.y,b.x,b.y,r)!=0)


func _motion_allowed(slot:int,tick:int)->bool:
	return tick>=pool.stun_until[slot] and tick>=pool.root_until[slot]


func _lock_motion_path(release:Release,tick:int)->bool:
	if not _motion_allowed(release.slot,tick):return false
	var distance:float=species.tables.row_motion_distance[release.row]
	release.landing=Motion.endpoint(release.origin,release.aim,distance,
		func(a:Vector2,b:Vector2):return _motion_travel(release.slot,a,b))
	if not Motion.valid_path(release.origin,release.aim,release.landing,distance):return false
	if species.tables.row_motion_front_depth[release.row]>0.0:
		release.build(species.tables,locomotion.world,0,false,false)
		release.data.locked=true
	return true


func _move_motion(slot:int,at:Vector2)->Vector2:
	locomotion.displace(slot,at.x,at.y)
	return _motion_position(slot)


func _motion_current(slot:int,generation:int)->bool:
	return pool.alive[slot]!=0 and pool.generation[slot]==generation


func _start_motion(release:Release,tick:int,brake_ticks:int,base_damage:float,source:Dictionary)->void:
	var row:=release.row
	var tables=species.tables
	var state:=Motion.make_state(release,tables.row_motion_distance[row],Clock.from_ms(float(tables.row_motion_ms[row])),
		float(tables.row_width[row])+Release.CONTACT_PADDING,maxi(1,brake_ticks),base_damage*float(tables.effect_scale[tables.row_effect_start[row]]),source,
		float(tables.row_motion_front_depth[row]),float(tables.row_motion_trail_slow[row]))
	if not _motion_allowed(release.slot,tick) or not _motion_position(release.slot).is_equal_approx(release.origin):
		Motion.cancel_trail(state)
		state.point=_motion_position(release.slot)
		state.brake_left=state.brake_ticks
		state.stop_after=true
	restore_motion(release.slot,state,tick)
	_motion_publish(release.slot,state,tick)


## Restore only a previously validated value snapshot, retaining actual
## next segment and contact receipts. The native generation is temporary.
func restore_motion(slot:int,state:Dictionary,tick:int)->void:
	_motions[slot]={"generation":pool.generation[slot],"state":state.duplicate(true)}
	pool.motion_active[slot]=1
	_hold_motion(slot,state,tick)


func _hold_motion(slot:int,state:Dictionary,tick:int)->void:
	var hold:=maxi(2,Motion.remaining(state)+1)
	pool.ready_at[slot]=tick+hold
	pool.hold_until[slot]=tick+hold
	locomotion.hold(slot)


## Geometric candidates are captured once per actually traversed segment.
## A live recipient uses the stable party slot and its current life.
func _motion_candidates(_slot:int,state:Dictionary,from:Vector2,to:Vector2)->Array:
	var result:Array=[]
	for player in party.count:
		var key:=Vector2i(player,0)
		if not party.targetable(player) or state.contacts.has(key):continue
		var nearest:=Motion.motion_contact(state,from,to,Vector2(party.x[player],party.z[player]),_motion_clear)
		if nearest.is_finite():result.append({"key":key,"origin":nearest})
	return result


## A receipt is consumed before callbacks. Hosts persist the candidate
## queue, so a later recipient cannot be skipped when a callback rebuilds.
func _motion_deliver(slot:int,state:Dictionary,candidate:Dictionary,tick:int)->bool:
	var player:int=candidate.key.x
	if resolve_hits and party.targetable(player):
		var at:Vector2=candidate.origin
		events.push(Events.Kind.HIT,tick,slot,pool.generation[slot],player,0,party.x[player],party.z[player],state.damage,0.0,at.x,at.y)
	return true


func _motion_publish(_slot:int,_state:Dictionary,_tick:int)->void:
	pass


func _tick_motions(tick:int)->void:
	if _motions.is_empty():return
	for slot:int in _motions.keys():
		var record:Dictionary=_motions[slot]
		if not _motion_current(slot,int(record.generation)):
			if pool.generation[slot]==record.generation:pool.motion_active[slot]=0
			_motions.erase(slot)
			continue
		var state:Dictionary=record.state
		if not _advance_motion(slot,state,tick):return


func _advance_motion(slot:int,state:Dictionary,tick:int)->bool:
	locomotion.hold(slot)
	if int(state.brake_left)>=0:
		if state.brake_left==0:
			_motions.erase(slot)
			pool.motion_active[slot]=0
			pool.ready_at[slot]=tick
			pool.hold_until[slot]=tick
			pool.prompt_decision(slot,tick)
			_motion_publish(slot,{},tick)
			return true
		state.brake_left-=1
		if _motion_position(slot).distance_to(state.point)>Motion.EPSILON:Motion.cancel_trail(state)
		state.point=_motion_position(slot)
	else:
		if state.pending.is_empty() and not state.stop_after:
			var from:=_motion_position(slot)
			if not _motion_allowed(slot,tick) or from.distance_to(state.point)>Motion.EPSILON:
				# Root/stagger or an external displacement stops the committed
				# path; the gap is never credited as swept damage.
				if from.distance_to(state.point)>Motion.EPSILON:Motion.cancel_trail(state)
				state.point=from
				state.stop_after=true
			else:
				var desired:=from.move_toward(state.end,float(state.stride))
				var reached:=_move_motion(slot,_motion_travel(slot,from,desired))
				state.point=reached
				state.stop_after=reached.distance_to(desired)>Motion.EPSILON or reached.distance_to(state.end)<=Motion.EPSILON
				if from.distance_to(reached)>Motion.EPSILON:
					state.pending=_motion_candidates(slot,state,from,reached)
			_motion_publish(slot,state,tick)
		while not state.pending.is_empty():
			var candidate:Dictionary=state.pending.pop_front()
			if state.contacts.has(candidate.key):continue
			state.contacts.append(candidate.key)
			_motion_publish(slot,state,tick)
			if not _motion_deliver(slot,state,candidate,tick):return false
		if state.stop_after:
			state.brake_left=state.brake_ticks
	_hold_motion(slot,state,tick)
	_motion_publish(slot,state,tick)
	return true


func _motion_authoritative_point(_slot:int,state:Dictionary)->Vector2:
	return state.point


## Native crowd separation may displace a held agent. A committed path has
## exactly one movement owner, so publish its accepted point after the pass.
func constrain_motions()->void:
	for slot:int in _motions:
		var record:Dictionary=_motions[slot]
		if not _motion_current(slot,int(record.generation)):continue
		var point:=_motion_authoritative_point(slot,record.state)
		if not _motion_position(slot).is_equal_approx(point):locomotion.snap(slot,point)


func _apply_effects(release: Release, tick: int, first: bool) -> void:
	if release.row < 0:
		return
	var tables = species.tables
	var start: int = tables.row_effect_start[release.row]
	var root_ticks := 0
	var pull := 0.0
	var damage_scale := -1.0
	var wave_effect:=-1
	for index in tables.row_effect_count[release.row]:
		var effect: int = start + index
		match int(tables.effect_kind[effect]):
			Enums.Effect.DAMAGE:
				damage_scale = tables.effect_scale[effect]
			Enums.Effect.ROOT:
				root_ticks = Clock.from_ms(float(tables.effect_duration_ms[effect]))
			Enums.Effect.SCREEN:
				pool.screens[release.slot]=DirectionalScreen.begin(release.areas[0].facing,pool.max_hp[release.slot]) if not release.areas.is_empty() else {}
			Enums.Effect.WAVE:
				wave_effect=effect
			Enums.Effect.PULL:
				pull = tables.effect_distance[effect]
			Enums.Effect.HAZARD:
				_place_hazards(release, effect, tick)
			Enums.Effect.HASTE_ALLIES:
				var reach: float = tables.effect_radius[effect] if tables.effect_radius[effect] > 0.0 else tables.row_radius[release.row]
				_haste_allies(release.slot, reach, tick, Clock.from_ms(float(tables.effect_duration_ms[effect])))
			Enums.Effect.REPEAT:
				if first:
					_repeats.append([release, int(tables.effect_count[effect]), Clock.from_ms(float(tables.effect_interval_ms[effect])),
						tick + Clock.from_ms(float(tables.effect_interval_ms[effect]))])
	if resolve_hits and wave_effect>=0:
		_start_wave(release,tick,wave_effect,damage_scale)
	elif resolve_hits and (damage_scale >= 0.0 or pull > 0.0 or root_ticks>0):
		_hit_party(release, maxf(damage_scale, 0.0), root_ticks, pull, tick)


func _start_wave(release:Release,tick:int,effect:int,center_scale:float)->void:
	if release.areas.size()!=1:return
	var tables=species.tables
	var area:Release.Area=release.areas[0]
	var hazard:=Hazard.new()
	hazard.point=area.center;hazard.radius=tables.effect_radius[effect]
	hazard.activate=tick;hazard.until=tick+Clock.from_ms(float(tables.effect_duration_ms[effect]))
	hazard.duration_ms=tables.effect_duration_ms[effect];hazard.kind=Enums.Hazard.AFTERSHOCK
	hazard.damage=release.damage*float(tables.effect_scale[effect]);hazard.slot=release.slot;hazard.generation=release.generation
	hazard.wave=Wave.begin(area.radius,hazard.radius)
	for player in party.count:
		if not party.targetable(player):continue
		var at:=Vector2(party.x[player],party.z[player])
		if not release.hits(at,locomotion.world):continue
		Wave.queue(hazard.wave,player,true)
		events.push(Events.Kind.HIT,tick,release.slot,release.generation,player,0,at.x,at.y,release.damage*center_scale,0.0,area.center.x,area.center.y)
		Wave.claim(hazard.wave)
	hazards.append(hazard);release.hazards.append(hazard)
	if fields!=null:fields.add(0,hazard.point,hazard.radius,hazard.activate,hazard.until)


func _advance_wave(hazard:Hazard,tick:int)->bool:
	if pool.generation[hazard.slot]!=hazard.generation:return false
	var wave:Dictionary=hazard.wave
	var next:=Wave.next_front(wave,float(tick-hazard.activate)/float(maxi(1,hazard.until-hazard.activate)))
	for player in party.count:
		if not party.targetable(player) or not Wave.is_new(wave,player):continue
		var at:=Vector2(party.x[player],party.z[player])
		if not Wave.intersects(wave,hazard.point,at,next) or locomotion.world.line_clear(hazard.point.x,hazard.point.y,at.x,at.y,0.0)==0:continue
		Wave.queue(wave,player,false)
		events.push(Events.Kind.HIT,tick,hazard.slot,hazard.generation,player,0,at.x,at.y,hazard.damage,0.0,hazard.point.x,hazard.point.y)
		Wave.claim(wave)
	wave.front=next
	return next<float(wave.outer)


func _hit_party(release: Release, scale: float, root_ticks: int, pull: float, tick: int) -> void:
	for player in party.count:
		if not party.targetable(player):
			continue
		var at := Vector2(party.x[player], party.z[player])
		if release.hits(at, locomotion.world):
			events.push(Events.Kind.HIT, tick, release.slot, release.generation, player, root_ticks, at.x, at.y,
				release.damage * scale, pull, release.pull_anchor().x, release.pull_anchor().y)


func _place_hazards(release: Release, effect: int, tick: int) -> void:
	var tables = species.tables
	var forward := (release.aim - release.origin).normalized()
	var side := Vector2(-forward.y, forward.x) * (-1.0 if release.slot % 2 == 1 else 1.0)
	var spots := release.points
	var offset := Vector2(tables.effect_offset[effect * 2], tables.effect_offset[effect * 2 + 1])
	if not offset.is_zero_approx():
		spots = PackedVector2Array([release.origin + side * offset.x + forward * offset.y])
	var damage := release.damage * maxf(tables.effect_scale[effect], 0.0)
	for index in spots.size():
		var hazard := Hazard.new()
		hazard.point = spots[index]
		hazard.radius = tables.effect_radius[effect] if tables.effect_radius[effect] > 0.0 else tables.row_spot_radius[release.row]
		if hazard.radius <= 0.0:
			hazard.radius = tables.row_radius[release.row]
		hazard.activate = tick + Clock.from_ms(float(tables.effect_delay_ms[effect] + tables.effect_step_ms[effect] * index))
		hazard.until = hazard.activate + Clock.from_ms(float(tables.effect_duration_ms[effect]))
		hazard.delay_ms = tables.effect_delay_ms[effect] + tables.effect_step_ms[effect] * index
		hazard.duration_ms = tables.effect_duration_ms[effect]
		hazard.kind = tables.effect_hazard[effect]
		hazard.damage = damage
		hazard.slot = release.slot
		hazard.generation = release.generation
		hazard.next_hit.resize(party.count)
		hazard.next_hit.fill(0)
		release.hazards.append(hazard)
		if resolve_hits:
			hazards.append(hazard)
			if fields != null:
				fields.add(0, hazard.point, hazard.radius, hazard.activate, hazard.until)


func _tick_hazards(tick: int) -> void:
	var kept: Array[Hazard] = []
	for hazard in hazards:
		if not hazard.runner.is_empty():
			if _advance_runner(hazard,tick):kept.append(hazard)
			continue
		if not hazard.wave.is_empty():
			if _advance_wave(hazard,tick):kept.append(hazard)
			continue
		if tick >= hazard.until:
			continue
		if hazard.travel and pool.generation[hazard.slot]!=hazard.generation:continue
		kept.append(hazard)
		if tick < hazard.activate:
			continue
		if hazard.travel:
			if tick<hazard.next_global:continue
			hazard.next_global=tick+Clock.from_ms(1000)
		for player in party.count:
			if not party.targetable(player) or (not hazard.travel and tick < hazard.next_hit[player]):
				continue
			var at := Vector2(party.x[player], party.z[player])
			if at.distance_to(hazard.point) <= hazard.radius \
					and locomotion.world.line_clear(hazard.point.x, hazard.point.y, at.x, at.y, 0.0) != 0:
				hazard.next_hit[player] = tick + HAZARD_HIT_TICKS
				events.push(Events.Kind.HIT, tick, hazard.slot, hazard.generation, player, 0, at.x, at.y, hazard.damage, 0.0,
					hazard.point.x, hazard.point.y)
	hazards = kept


func _tick_repeats(tick: int) -> void:
	var kept := []
	for entry in _repeats:
		var release: Release = entry[0]
		if pool.alive[release.slot] == 0 or pool.generation[release.slot] != release.generation:
			continue
		if tick < int(entry[3]):
			kept.append(entry)
			continue
		var pulse = release.copy()
		events.push(Events.Kind.RELEASE, tick, pulse.slot, pulse.generation, pulse.attack, 0, pulse.aim.x, pulse.aim.y,
			pulse.damage, 0.0, pulse.origin.x, pulse.origin.y)
		releases.append(pulse)
		_apply_effects(pulse, tick, false)
		if int(entry[1]) > 1:
			kept.append([release, int(entry[1]) - 1, int(entry[2]), tick + int(entry[2])])
	_repeats = kept


## Ends a wind-up early, for a stagger, without releasing the attack.
func interrupt(slot: int, delay_ticks: int, tick: int) -> void:
	# In the host, the authoritative roster may already have cleared its
	# wind-up by the time the mirrored native clock processes interruption.
	var committed: Release = _pending.get(slot)
	if pool.windup_until[slot] <= 0 and committed == null:
		return
	var attack: int = committed.attack if committed != null else pool.windup_attack[slot]
	rules.finish_sequence(slot, attack, false)
	finish_relay_chain(slot,attack,false)
	_finish_windup(slot)
	_pending.erase(slot)
	pool.prompt_decision(slot, tick)
	pool.ready_at[slot] = maxi(pool.ready_at[slot], tick + delay_ticks)
	events.push(Events.Kind.INTERRUPT, tick, slot, pool.generation[slot])


## Clears attack state for a mob that died during a wind-up.
func cancel(slot: int) -> void:
	_pending.erase(slot)
	pool.screens[slot]={}
	_motions.erase(slot)
	pool.motion_active[slot]=0
	pool.sequence_step[slot] = 0
	pool.chorus_remaining[slot]=0
	if pool.windup_until[slot] > 0:
		_finish_windup(slot)


func _finish_windup(slot: int) -> void:
	var player := pool.aim_player[slot]
	if player != Pool.NO_PLAYER:
		party.attackers[player] = maxi(0, party.attackers[player] - 1)
	pool.windup_until[slot] = 0
	pool.aim_player[slot] = Pool.NO_PLAYER


func _haste_allies(slot: int, radius: float, tick: int, ticks: int) -> void:
	var nearest: PackedFloat32Array = locomotion.world.nearest_batch(PackedFloat32Array([slot]), radius, BUFF_NEIGHBOURS)
	var x := pool.xz[slot * 2]
	var z := pool.xz[slot * 2 + 1]
	for index in BUFF_NEIGHBOURS:
		var other := int(nearest[index])
		if other < 0:
			return
		if species.support[pool.species[other]] == 0 \
				and locomotion.world.line_clear(x, z, pool.xz[other * 2], pool.xz[other * 2 + 1], 0.0) != 0:
			pool.haste_until[other] = tick + ticks
