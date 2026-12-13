extends "res://mob_sim/mob_abilities.gd"
## Runs the framework's ability kits against the real game's host-owned encounter.
## Geometry and effects come from the kits (mob_release.gd). Hits go through the game's own player-hit
## rules (incoming_player_hit.gd), with line of sight through the real battlefield, and hazards go through
## the game's hazard system. Each wind-up also locks a legacy-shaped attack plan on the real enemy, so the
## game's warnings, poses, audio, Oracle omens and staggers keep working. A dedicated framework view
## replaces that presentation plan in Phase 5.

const WorldPort = preload("res://enemy_framework_handler_port.gd")
const Attacks = preload("res://enemy_attack.gd")
const CombatClock = preload("res://combat_clock.gd")
const EnemyBehaviors = preload("res://enemy_behaviors.gd")
const Feedback = preload("res://enemy_move_feedback.gd")
const Frost = preload("res://frost_combat.gd")
const Glasscap = preload("res://glasscap_feint.gd")
const Hits = preload("res://enemy_attack_hits.gd")
const IncomingHit = preload("res://incoming_player_hit.gd")
const Life = preload("res://expedition_life.gd")
const Omens = preload("res://oracle_omens.gd")
const PlayerLifecycle = preload("res://player_lifecycle.gd")
const ScoutBehavior = preload("res://scout_behavior.gd")
const Support = preload("res://enemy_support.gd")
const SupportFields=preload("res://enemy_support_fields.gd")
const MotionFields=preload("res://enemy_motion_fields.gd")
const Thief = preload("res://thief_escape.gd")

const MS_PER_TICK := 1000.0 / Clock.TICKS_PER_SECOND
## Legacy cap on how many hatchlings one Broodmother may have out.
const BROOD_LIMIT := 2


## Line of sight through the real battlefield, in the form mob_release.gd expects.
class FieldSight extends RefCounted:
	var field: RefCounted
	var combat := false

	func _init(battlefield: RefCounted, combat_sight: bool) -> void:
		field = battlefield
		combat = combat_sight

	func line_clear(x0: float, z0: float, x1: float, z1: float, _radius: float) -> int:
		var from := Vector3(x0, 0.0, z0)
		var to := Vector3(x1, 0.0, z1)
		return int(field.combat_sight(from, to) if combat else field.clear_line(from, to))


var game: Node
var bridge: RefCounted
## Extra pulses: Release, pulses left, interval ms, due ms, damage.
var _pulses: Array = []
## Releases per ability id this round, and hazards placed, for checks and tuning.
var used := {}
var hazards_placed := 0
var _active_pollen:Dictionary={}


func connect_game(world: Node, mob_bridge: RefCounted) -> void:
	game = world
	bridge = mob_bridge
	port = WorldPort.new(world, mob_bridge)


## Breaks the link back to the bridge so a finished round can be freed.
func disconnect_game() -> void:
	game = null
	bridge = null
	port = null
	_pending.clear()
	_pulses.clear()
	_motions.clear()
	_active_pollen.clear()


func refresh_support(tick:int=-1)->void:
	if not bridge.can_mutate():return
	var preferred:Dictionary={}
	for slot in pool.active:
		if pool.support_strain[slot]>=0:
			var target:=support.preferred(slot,rules.perception)
			if target>=0:preferred[slot]=bridge.game_slot(target)
	var projection:=SupportFields.project(game,preferred)
	support.refresh(projection,SupportFields.sight(game))
	support.refresh_players(SupportFields.sight(game),func(at:Vector2)->float:return MotionFields.scale(game,at))
	refresh_dormancy(tick)
	refresh_manifest()
	refresh_hatches()
	refresh_reanimation()
	if not bridge.persist_locked_releases():return
	var active:Dictionary={}
	for field in projection.fields:
		active[field.token]=field.strain
		if not _active_pollen.has(field.token):game.Journal.event("combat","pollen_field",{"actor":field.token,"strain":field.strain,"phase":"planted","floor":game.participation.floor()})
	for token in _active_pollen:
		if not active.has(token):game.Journal.event("combat","pollen_field",{"actor":token,"strain":_active_pollen[token],"phase":"released","floor":game.participation.floor()})
	_active_pollen=active


func _wake_changed(slot:int,phase:int,duration_ms:int)->void:
	if not bridge.persist_locked_releases() or not bridge.can_mutate() or not bridge.actor_alive(slot):return
	var scout:Dictionary=bridge.actor(slot)
	scout.framework_dormancy=phase
	if phase==2:
		scout.framework_wake_until=CombatClock.now()+duration_ms
		scout.ready=maxi(int(scout.ready),int(scout.framework_wake_until))
	else:
		scout.erase("framework_wake_until")
	game.Journal.event("combat","enemy_awakening",{"actor":bridge.actor_token(slot),"phase":"waking" if phase==2 else "awake","floor":game.participation.floor()})


func _opening_anchor(slot:int)->Vector2:
	var actor:Dictionary=bridge.actor(slot)
	var record:Dictionary=actor.get("framework_perch",{})
	return SupportFields.planar(record.anchor) if record.has("anchor") else super(slot)


func _opening_changed(slot:int,reason:String)->void:
	if not bridge.persist_locked_releases() or not bridge.can_mutate() or not bridge.actor_alive(slot):return
	var actor:Dictionary=bridge.actor(slot)
	actor.framework_perched=false
	game.Journal.event("combat","enemy_perch_departure",{"actor":bridge.actor_token(slot),"tree":actor.get("framework_perch",{}).get("tree",""),"reason":reason,"floor":game.participation.floor()})

func constrain_support()->void:
	if bridge.can_mutate():
		var current:=func(slot:int)->Vector2:return SupportFields.planar(bridge.actor(slot).pos) if bridge.actor_alive(slot) else Vector2.INF
		support.constrain(current)
		constrain_dormancy(current)


static func _v3(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


func begin(slot: int, attack: int, player: int, tick: int) -> bool:
	if not bridge.can_mutate():
		return false
	if _pending.has(slot) or (game.is_practice_world() and not game.session.settings.attacks):
		# A canceled host wind-up is settled before another commitment may
		# replace it. A disabled practice round cannot spend a sequence beat.
		return false
	if tick < pool.stun_until[slot] or not party.targetable(player) or not rules.attack_ready(slot, attack, tick):
		return false
	if not in_reach(slot, attack, player) or not rules.can_claim_attacker(player):
		return false
	var at := pool.species[slot] * Species.ATTACKS + attack
	var row: int = species.attack_row[at]
	var peer: int = bridge.peer_of(player)
	var scout: Dictionary = bridge.actor(slot)
	if row < 0 or peer == 0 or scout.is_empty() or int(scout.windup) > 0:
		return false
	var tables = species.tables
	var victim: Vector3 = game.players[peer].pos
	if species.attack_sight[at] != 0:
		var sight := FieldSight.new(game.battlefield, tables.row_sight[row] == Enums.Sight.COMBAT)
		if sight.line_clear(scout.pos.x, scout.pos.z, victim.x, victim.z, 0.0) == 0:
			return false
	var definition: Dictionary = game.Enemies.get_kind(int(scout.kind))
	if bridge.persist_locked_releases() and preload("res://enemy_lanternmaw.gd").concealed(scout):return false
	if scout.has("framework_copy"):return false
	# A carrier can take the ordinary rake decision only when its own
	# current route really is cut off. The normal chase stays the owner.
	var carrying:bool=bridge.persist_locked_releases() and int(scout.kind)==Thief.KIND and not scout.get("stolen",[]).is_empty()
	if carrying and (attack!=0 or not Thief.cut_off(game,scout)):return false
	var release := _preview(slot, attack, player, row, scout, tick)
	if release == null:
		return false
	if certified_landing(row) and not _host_landing_valid(release,scout,CombatClock.now()):return false
	var hazard_slots:=0
	var wave_effect:=Wave.effect_index(tables,row)
	if bridge.persist_locked_releases() and wave_effect>=0:
		hazard_slots=1
		if game.Bosses.free_hazard_slots(game)<hazard_slots:return false
	if is_runner(row):
		hazard_slots=1
		if game.Bosses.free_hazard_slots(game)<1:return false
	if bridge.persist_locked_releases() and tables.row_shape[row]==Enums.Shape.SPOTS:
		# Omit points that cannot land on the real host's terrain before the
		# warning is committed, including obstacles and water.
		var points := PackedVector2Array()
		var areas: Array[Release.Area]=[]
		for index in release.points.size():
			var point:Vector2=release.points[index]
			if not game.battlefield.occupied(_v3(point),0.0):
				points.append(point)
				areas.append(release.areas[index])
		var places_hazard := false
		for index in tables.row_effect_count[row]:
			if tables.effect_kind[tables.row_effect_start[row]+index]==Enums.Effect.HAZARD:
				places_hazard=true
		hazard_slots=points.size() if places_hazard else 0
		if points.is_empty() or hazard_slots>game.Bosses.free_hazard_slots(game):
			return false
		release.points = points
		release.areas = areas
	if bridge.persist_locked_releases() and release.ability=="huskwhorl_shell_ring" and not _spot_route_valid(release,scout):
		# All eight authored ring lobes must be admissible.
		return false
	var now := CombatClock.now()
	var windup_ms := maxi(int(tables.row_min_windup_ms[row]), int(game.Director.windup(game, int(tables.row_windup_ms[row]))))
	var mode := _mode(slot, definition, row)
	var plan := _presentation(release, mode, row)
	if definition.id in ["nightbloom","orchid"]:plan.presentation_windup_ms=windup_ms
	if release.ability=="spore_widow_web":plan.presentation_windup_ms=windup_ms
	if release.ability=="rootbound_sweep":plan.presentation_windup_ms=windup_ms
	if release.ability in ["wasp_skirmish","huskwhorl_shell_ring"]:plan.presentation_windup_ms=windup_ms
	if bridge.persist_locked_releases() and release.ability in ["ashen_hart_charge","cinderbole_threshold_blast"]:plan.presentation_windup_ms=windup_ms
	if definition.id=="thornmaw" and bridge.persist_locked_releases():
		# Value-only art metadata on the already captured attack. This
		# neither consumes RNG nor changes a brain decision or hit.
		plan.presentation_windup_ms=windup_ms
		var previous:Dictionary=scout.get("wicker_visual_release",{})
		plan.wicker_side=1-int(previous.get("side",1)) if previous.get("kind","")=="stab" else 0
	if bridge.persist_locked_releases():
		# The encounter roster owns this value-only commitment across
		# rollback and suspension. Never serialize the live Release object.
		plan.framework_release = {"ability":release.ability, "attack":attack, "origin":release.origin,
			"aim":release.aim, "landing":release.landing, "points":release.points.duplicate(), "hazard_slots":hazard_slots}
		if pressure_blast(slot,attack):plan.framework_release.threshold=int(pool.pressure[slot].spent)+1
		if is_runner(row):plan.framework_release.runner_pattern=int(release.data.runner_pattern)
		if is_relay(row):
			plan.framework_release.relay=release.data.relay.duplicate()
			plan.framework_release.chain_before=int(release.data.chain_before)
		if is_manifest(row):plan.framework_release.manifest=release.data.manifest.duplicate(true)
		if release.ability=="broodmother_hatch":plan.framework_release.hatch=release.data.sites.duplicate()
		if release.data.has("revival"):plan.framework_release.revival=release.data.revival.duplicate(true)
		if wave_effect>=0:
			plan.framework_release.wave={"outer":float(tables.effect_radius[wave_effect]),"duration":int(tables.effect_duration_ms[wave_effect]),"scale":float(tables.effect_scale[wave_effect])}
		if is_motion(row):
			plan.framework_release.motion={"distance":tables.row_motion_distance[row],"duration_ms":tables.row_motion_ms[row],"radius":tables.row_width[row]+Release.CONTACT_PADDING,
				"target_identity":game.Session.identity_for(game.players[peer])}
			if tables.row_motion_front_depth[row]>0:
				plan.framework_release.motion.front_depth=tables.row_motion_front_depth[row]+Release.CONTACT_PADDING
				plan.framework_release.motion.trail_slow=tables.row_motion_trail_slow[row]
		if tables.row_delivery[row]==Enums.Delivery.PULL:
			var area: Release.Area=release.areas[0]
			plan.framework_release.pull={"center":area.center,"anchor":area.anchor,"radius":area.radius}
		elif tables.row_shape[row]==Enums.Shape.SECTOR:
			var area: Release.Area=release.areas[0]
			plan.framework_release.sector={"from":area.from,"facing":area.facing,"radius":area.radius,"span":area.span}
		elif release.ability in ["seamroot_burrow","wasp_skirmish","stalkling_lunge","colossus_boulder_slam","thornmaw_perch_launch","mantlefern_grasp","cinderbole_threshold_blast","support_desperate_lash"]:
			var area:Release.Area=release.areas[0]
			plan.framework_release.circle={"center":area.center,"radius":area.radius}
	# The gate elite locks without a scout observation, as the game's own elite code does.
	var observation := {} if slot == bridge.leader_slot and not bridge.persist_locked_releases() else ScoutBehavior.attack_observation(bridge.game_slot(slot), bridge.actor_token(slot),
		game.participation.epoch(), peer, scout.pos, victim, mode, species.attack_range[at] + pool.reach_bonus[slot], int(scout.ready), now,
		PlayerLifecycle.generation(game.players[peer]))
	scout.cast_target = peer
	Attacks.lock(game, scout, mode, _v3(release.aim), now + windup_ms, plan, observation)
	consume_pressure(slot,attack)
	if pressure_blast(slot,attack) and bridge.persist_locked_releases():
		scout.framework_pressure.spent=int(pool.pressure[slot].spent)
		game.Journal.event("combat","cinderbole_threshold_committed",{"actor":bridge.actor_token(slot),"threshold":scout.framework_pressure.spent,"floor":game.participation.floor()})
	if carrying:
		game.Journal.event("combat","hookthief_cutoff_rake",{"species":definition.id,"actor":bridge.actor_token(slot),"move":release.ability,"target_peer":peer,"target_life":PlayerLifecycle.generation(game.players[peer]),"floor":game.participation.floor()})
	scout.erase("approach_done")
	scout.erase("approach")
	scout.erase("approach_used")
	# Wiltshade's isolated, direct spell must not create the old cosmetic
	# Glasscap feint; genuine damageable copies need their own shared contract.
	if release.ability!="glasscap_volley":
		EnemyBehaviors.telegraph(game, scout, now)
	bridge.after_lock(slot, scout)
	_pending[slot] = release
	if rules.actions != null:
		rules.actions.spend(slot, attack)
	if bridge.persist_locked_releases():
		bridge.capture_mana(slot,tick)
	party.attackers[player] += 1
	pool.windup_until[slot] = tick + maxi(MIN_WINDUP_TICKS, ceili((int(scout.windup) - now) / MS_PER_TICK))
	pool.windup_attack[slot] = attack
	pool.aim_player[slot] = player
	pool.aim_x[slot] = release.aim.x
	pool.aim_z[slot] = release.aim.y
	locomotion.hold(slot)
	return true


## Restore a captured value-only release without selecting a new target.
## Never fall back to a legacy move for a marked redesigned actor.
func restore_locked_release(slot: int, scout: Dictionary) -> void:
	_pending.erase(slot)
	if int(scout.windup) <= 0:
		return
	var saved: Dictionary = scout.get("attack",{}).get("framework_release",{})
	if saved.is_empty() or not saved.has_all(["ability","attack","origin","aim","landing","points"]):
		return
	var attack := int(saved.attack)
	if attack < 0 or attack >= Species.ATTACKS:
		return
	var row := int(species.attack_row[pool.species[slot] * Species.ATTACKS + attack])
	if row < 0:
		return
	var is_pull:bool=species.tables.row_delivery[row]==Enums.Delivery.PULL
	var moving:=is_motion(row)
	var runner:=is_runner(row)
	var manifested:=is_manifest(row)
	var is_circle:bool=saved.ability in ["seamroot_burrow","wasp_skirmish","stalkling_lunge","colossus_boulder_slam","thornmaw_perch_launch","mantlefern_grasp","cinderbole_threshold_blast","support_desperate_lash"] and species.tables.row_shape[row]==Enums.Shape.CIRCLE
	var hatch:bool=saved.ability=="broodmother_hatch"
	var revival:bool=not species.tables.row_revival[row].is_empty()
	if not moving and not runner and not manifested and not is_pull and not is_circle and not hatch and not revival and species.tables.row_shape[row] not in [Enums.Shape.SPOTS, Enums.Shape.SECTOR]:
		return
	var spec = Loader.shared().abilities[species.tables.row_ability[row]]
	if spec.id != saved.ability:
		return
	var release := Release.new()
	release.slot = slot
	release.generation = pool.generation[slot]
	release.row = row
	release.attack = attack
	release.ability = spec.id
	release.legacy = spec.legacy
	release.origin = saved.origin
	release.aim = saved.aim
	release.landing = saved.landing
	release.damage = pool.damage[slot]
	release.points = saved.points
	if runner:
		release.data.runner_pattern=int(saved.runner_pattern)
		release.data.locked=true
	elif hatch:
		release.data.sites=saved.hatch.duplicate()
		release.data.hatch_origin=saved.origin
		release.data.locked=true
	elif revival:
		release.data.revival=saved.revival.duplicate(true)
		release.data.locked=true
	elif moving:
		release.build(species.tables,FieldSight.new(game.battlefield,false),0.0,false,false)
	elif manifested and species.tables.row_manifest[row].mode=="link":
		pass
	elif is_pull:
		var pull:Dictionary=saved.get("pull",{})
		if pull.is_empty():return
		var area:=Release.Area.new()
		area.part=Release.Part.PULL
		area.center=pull.center
		area.anchor=pull.anchor
		area.radius=pull.radius
		release.areas.append(area)
	elif species.tables.row_shape[row]==Enums.Shape.SPOTS:
		for point in release.points:
			release.areas.append(Release.Area.circle(point, species.tables.row_spot_radius[row]))
	elif is_circle:
		var circle:Dictionary=saved.get("circle",{})
		if circle.is_empty():return
		release.areas.append(Release.Area.circle(circle.center,circle.radius))
	else:
		var sector: Dictionary=saved.get("sector",{})
		if sector.is_empty():
			return
		var area:=Release.Area.new()
		area.part=Release.Part.SECTOR
		area.from=sector.from
		area.facing=sector.facing
		area.radius=sector.radius
		area.span=sector.span
		release.areas.append(area)
	if is_relay(row):
		release.data.relay=saved.relay.duplicate()
		release.data.chain_before=int(saved.chain_before)
		append_relay_area(release)
		release.data.locked=true
	if manifested:
		release.data.manifest=saved.manifest.duplicate(true)
		append_manifest_links(release)
		release.data.locked=true
	var target: int = int(scout.get("attack",{}).get(Attacks.SCOUT_COMMIT,{}).get("target",0))
	release.player = bridge._party_slot(target)
	pool.windup_attack[slot] = attack
	pool.aim_player[slot] = release.player if release.player >= 0 else Pool.NO_PLAYER
	pool.aim_x[slot] = release.aim.x
	pool.aim_z[slot] = release.aim.y
	_pending[slot] = release


## Locks the release geometry at the wind-up, as the game's own attacks do. The ability's handler may
## step aside first or refuse, in which case this returns null.
func _preview(slot: int, attack: int, player: int, row: int, scout: Dictionary, tick: int) -> Release:
	var tables = species.tables
	var release := preview(slot, attack, player)
	release.origin = Vector2(scout.pos.x, scout.pos.z)
	if stationary_ring(slot,attack) or pressure_blast(slot,attack):release.aim=release.origin+Vector2.RIGHT
	if release.ability=="willow_snare" and release.origin.distance_squared_to(release.aim)<.0001:return null
	if not gate(release, tick):
		return null
	release.landing = release.origin
	if is_runner(row) and not lock_runner(release):return null
	if is_relay(row) and not lock_relay(release):return null
	if is_manifest(row) and not lock_manifest(release):return null
	if is_motion(row) and not _lock_motion_path(release,tick):return null
	if is_opening(slot,attack):
		if not _lock_opening_path(release,tick):return null
	elif tables.row_delivery[row] == Enums.Delivery.LEAP:
		if release.ability=="wasp_skirmish":
			if not choose_air_landing(release):return null
		else:
			var landed: Vector3 = game.battlefield.dash(scout.pos, _v3(release.aim))
			release.landing = Vector2(landed.x, landed.z)
	if not release.data.get("locked", false):
		release.build(tables, FieldSight.new(game.battlefield, false), _radius_growth(slot), pool.flags[slot] & Pool.FLAG_ELITE != 0, slot % 2 == 1)
	return release


func _mode(slot: int, definition: Dictionary, row: int) -> String:
	if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) and not pool.pressure[slot].is_empty():return "threshold_blast"
	if bridge.persist_locked_releases() and definition.id=="willow":return "mantle_grasp" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "mantle_plant"
	if is_motion(row):return "mould_rush" if species.tables.row_motion_front_depth[row]>0 else "bramble_roll"
	if bridge.persist_locked_releases() and definition.id=="thornmaw":return "perch_spring" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "needle_stab"
	if row == species.tables.fallback_row[pool.species[slot]]:
		return "desperate"
	if definition.id=="lantern_lure" and row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL):
		return "bite"
	if bridge.persist_locked_releases() and definition.id=="seamroot":
		return "lash" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "burrow"
	if bridge.persist_locked_releases() and definition.id=="hollowback":
		return "coil_lash_right" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "coil_lash_left"
	if bridge.persist_locked_releases() and definition.id=="spore_widow":
		return "runner"
	if bridge.persist_locked_releases() and definition.id=="root_choir":
		return "choir_chain" if row==species.tables.row(pool.species[slot],Enums.Slot.SIGNATURE) else "choir_charged" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "choir"
	if is_manifest(row) and species.tables.row_manifest[row].mode=="link":return "wilt_link"
	if bridge.persist_locked_releases() and definition.id=="wasp":
		return "husk_ring" if row==species.tables.row(pool.species[slot],Enums.Slot.SPECIAL) else "husk_drop"
	return str(definition.role)


## A legacy-shaped attack plan, used only for the game's warnings, poses, audio and guards.
func _presentation(release: Release, mode: String, row: int) -> Dictionary:
	var tables = species.tables
	var ability = Loader.shared().abilities[tables.row_ability[row]]
	var radius: float = tables.row_radius[row] + (_radius_growth(release.slot) if tables.row_flags[row] & tables.ROW_RADIUS_GROWS else 0.0)
	var spots: Array[Vector3] = []
	for point in release.points:
		spots.append(_v3(point))
	var no_spots: Array[Vector3] = []
	var no_trail: Array[Vector3] = []
	var no_patches: Array[Vector3] = []
	var plan := {"mode": mode, "variant": "", "from": _v3(release.origin), "face": _v3(release.aim), "to": _v3(release.aim),
		"via": Vector3.INF, "radius": radius, "width": tables.row_width[row], "spots": no_spots,
		"spot_radius": tables.row_spot_radius[row], "trail": no_trail, "patches": no_patches,
		"role": mode, "span": 0.0, "recovery_bonus": 0, "cue": ability.cue, "pulse": 0}
	if is_manifest(row) and tables.row_manifest[row].mode=="spell" and not release.data.manifest.sites.is_empty():
		var sites:Array[Vector3]=[]
		for point in release.data.manifest.sites:sites.append(_v3(point))
		plan.manifest_sites=sites
	var wave_effect:=Wave.effect_index(tables,row)
	if wave_effect>=0:plan.outer_radius=float(tables.effect_radius[wave_effect])
	for index in tables.row_effect_count[row]:
		if tables.effect_kind[tables.row_effect_start[row] + index] == Enums.Effect.REPEAT:
			plan.pulse = 1
	match int(tables.row_shape[row]):
		Enums.Shape.SECTOR:
			plan.role = "enemy_sweep"
			plan.span = tables.row_span[row]
			plan.to = _v3(release.origin)
			# The committed sector includes its existing elite radius/span
			# modifiers. The warning and the durable capture must agree.
			if bridge.persist_locked_releases() and not release.areas.is_empty():
				plan.radius=release.areas[0].radius
				plan.span=release.areas[0].span
			if is_relay(row) and release.areas.size()==2:
				var leg:Release.Area=release.areas[1]
				plan.relay_path={"point":_v3(leg.from),"face":_v3(leg.from+leg.facing*leg.radius),"radius":leg.radius,"span":leg.span}
		Enums.Shape.CIRCLE:
			if tables.row_anchor[row] == Enums.Anchor.SELF:
				plan.to = _v3(release.origin)
				if release.ability=="cinderbole_threshold_blast":plan.role="stomp"
			elif release.ability=="colossus_boulder_slam":
				plan.role="slam"
				plan.to=_v3(release.areas[0].center)
			elif tables.row_anchor[row] == Enums.Anchor.LANDING:
				plan.to = _v3(release.landing)
				if bridge.persist_locked_releases() and release.ability=="seamroot_burrow":
					plan.role="burrow"
				elif bridge.persist_locked_releases() and release.ability in ["wasp_skirmish","stalkling_lunge"]:
					plan.role="pounce"
				elif bridge.persist_locked_releases() and release.ability=="thornmaw_perch_launch":
					plan.role="pounce"
		Enums.Shape.LINE:
			plan.role = "burrow" if ability.legacy == "burrow" else "charge"
			plan.to = _v3(release.landing)
			if is_runner(row):
				plan.role="runner_path"
				plan.mode="runner"
				plan.to=spots[-1]
				plan.runner_pattern=int(release.data.runner_pattern)
				plan.runner_points=spots
			if is_manifest(row):
				plan.role="wilt_link";plan.mode="wilt_link";plan.to=_v3(release.origin)
				plan.manifest_links=release.data.manifest.links.duplicate(true)
			if tables.row_motion_front_depth[row]>0:
				plan.role="mould_rush"
				plan.front_depth=tables.row_motion_front_depth[row]+Release.CONTACT_PADDING
		Enums.Shape.BENT_LINE:
			plan.variant = "antler_hook"
			plan.via = _v3(release.areas[0].to)
			plan.to = _v3(release.landing)
		Enums.Shape.SPOTS:
			if mode == "snare":
				plan.spots = spots
			else:
				plan.patches = spots
				plan.radius = tables.row_spot_radius[row]
				if mode=="husk_ring":
					plan.role="shell_ring";plan.to=_v3(release.origin)
		Enums.Shape.TRAIL:
			plan.trail = spots
			plan.to = _v3(release.landing)
	if tables.row_delivery[row] == Enums.Delivery.PULL:
		plan.anchor = _v3(release.pull_anchor())
		if bridge.persist_locked_releases():
			var area:Release.Area=release.areas[0]
			plan.to=_v3(area.center)
			plan.radius=area.radius
			plan.role="lure"
	if ability.legacy in ["bark_guard", "planted_canopy"]:
		# The game guards and shelters during these wind-ups when it sees the legacy variant.
		plan.variant = ability.legacy
	var extra: Dictionary = release.data.get("presentation", {})
	for key in extra:
		plan[key] = _to_world(extra[key])
	return plan


## Converts handler presentation values from the ground plane into world positions.
static func _to_world(value: Variant) -> Variant:
	if value is Vector2:
		return _v3(value)
	if value is PackedVector2Array:
		var points: Array[Vector3] = []
		for point in value:
			points.append(_v3(point))
		return points
	if value is Dictionary:
		var copy := {}
		for key in value:
			copy[key] = _to_world(value[key])
		return copy
	return value


## Releases every wind-up whose telegraph has finished, using the real game's rules.
func tick_windups(tick: int) -> void:
	releases.clear()
	if not bridge.can_mutate():
		return
	# All native decisions and accepted spends precede host outcome callbacks.
	# A rollback during a callback must restore the matching roster snapshot,
	# never write the discarded executor's newer resources back over it.
	if bridge.persist_locked_releases():
		bridge.capture_native_mana(tick)
	_tick_motions(tick)
	if not bridge.can_mutate():return
	var now := CombatClock.now()
	for slot in pool.active.duplicate():
		var scout: Dictionary = bridge.actor(slot)
		var release: Release = _pending.get(slot)
		if scout.is_empty() or not bridge.actor_alive(slot):
			_pending.erase(slot)
			continue
		if int(scout.windup) <= 0:
			if release != null:
				# The game ended the wind-up early, for example with a stagger.
				interrupt(slot, 0, tick)
				if bridge.persist_locked_releases():bridge.capture_sequence(slot)
			continue
		if now < int(scout.windup):
			continue
		if release == null:
			if bridge.persist_locked_releases() and not bridge.allows_host_release(slot,scout):
				# A missing/incompatible capture cannot synthesize a hit.
				Attacks.claim_scout_attack(game.encounter, scout, game.participation.epoch(), now,
					scout.get("attack",{}), int(scout.windup))
				_finish_sequence(slot,int(pool.windup_attack[slot]),false)
				_finish_windup(slot)
				scout.ready = now + 1000
				continue
			# A move the game itself started, such as a Graft Thief's loot grab, releases through the game.
			var definition: Dictionary = game.Enemies.get_kind(int(scout.kind))
			game.tactics.resolve_attack_from(bridge.game_slot(slot), ScoutBehavior.release.bind(
				game, scout, definition, now, scout.get("attack", {}), int(scout.windup)))
			if bridge.persist_locked_releases() and bridge.can_mutate():
				_finish_windup(slot)
				scout.framework_recovery=scout.ready
			if not game.participation.active():
				return
			bridge.after_release(slot, scout)
			if not Vector2(scout.pos.x, scout.pos.z).is_equal_approx(Vector2(pool.xz[slot * 2], pool.xz[slot * 2 + 1])):
				bridge.place(slot, scout.pos)
			continue
		var attack: Dictionary = _claim_elite(scout) if slot == bridge.leader_slot and not bridge.persist_locked_releases() else Attacks.claim_scout_attack(game.encounter, scout,
			game.participation.epoch(), now, scout.get("attack", {}), int(scout.windup))
		_pending.erase(slot)
		_settle(slot, release, tick, now, scout, attack)
		if attack.is_empty() or not species.sequence_allows(pool.species[slot],release.attack,pool.sequence_step[slot]):
			_finish_sequence(slot,release.attack,false)
			finish_relay_chain(slot,release.attack,false)
			bridge.after_release(slot, scout)
			continue
		# The current game's authoritative context supplies the attacking scout
		# (or -1 leader) to Frost/Fire/Wood and other incoming-hit reactions.
		game.tactics.resolve_attack_from(bridge.game_slot(slot), _resolve.bind(release, now, scout, attack))
		if not bridge.can_mutate():
			return
		bridge.after_release(slot, scout)
		releases.append(release)
		var ability_id: String = Loader.shared().abilities[species.tables.row_ability[release.row]].id
		used[ability_id] = int(used.get(ability_id, 0)) + 1
		hazards_placed += release.hazards.size()
		if not game.participation.active():
			return
	if not _pulses.is_empty():
		_tick_pulses(now)


## The gate elite's locked attack, claimed once. Its body carries no scout observation to check.
static func _claim_elite(body: Dictionary) -> Dictionary:
	var attack: Dictionary = body.get("attack", {})
	body.windup = 0
	body.erase("attack")
	return attack


## Recovery and cooldown. The bridge copies the real enemy's ready time into the simulation each tick.
func _settle(slot: int, release: Release, tick: int, now: int, scout: Dictionary, attack: Dictionary) -> void:
	var tables = species.tables
	var at := pool.species[slot] * Species.ATTACKS + release.attack
	_finish_windup(slot)
	var recovery := roundi(game.Director.recovery(game, int(tables.row_recovery_ms[release.row])) * SupportFields.recovery(game,int(scout.kind),scout.pos,now<int(scout.get("haste_until",0))))
	scout.ready = Omens.release_attack(scout, attack, now + recovery)
	if bridge.persist_locked_releases() and not attack.is_empty():
		scout.framework_recovery = scout.ready
		if int(tables.row_cooldown_ms[release.row])>0:
			# The host roster owns an absolute ability deadline, along with
			# overall recovery. An adapter rebuild cannot reopen that slot.
			var cooldowns:Dictionary=scout.get("framework_cooldowns",{})
			cooldowns[release.ability]=maxi(int(scout.ready),now+int(tables.row_cooldown_ms[release.row]))
			scout.framework_cooldowns=cooldowns
	pool.ready_at[slot] = tick + ceili((int(scout.ready) - now) / MS_PER_TICK)
	if not attack.is_empty() and tables.species_phase_shell[pool.species[slot]]!=0:pool.shell_open_until[slot]=pool.ready_at[slot]
	if not attack.is_empty() and stationary_ring(slot,release.attack):pool.stationary_until[slot]=pool.ready_at[slot]
	pool.cooldown_until[slot * pool.attacks + release.attack] = maxi(pool.ready_at[slot], tick + species.attack_cooldown[at])


## Same next-beat transition as the headless executor. Capture it before
## outcome callbacks can cause departure, rollback or adapter invalidation.
func _finish_sequence(slot:int, attack:int, accepted:bool) -> void:
	if rules.finish_sequence(slot,attack,accepted) and bridge.persist_locked_releases():
		bridge.capture_sequence(slot)
		if bridge.can_mutate() and bridge.actor_alive(slot):
			var row:=species.attack_row[pool.species[slot]*Species.ATTACKS+attack]
			game.Journal.event("combat","enemy_sequence_beat",{"species":species.ids[pool.species[slot]],"actor":bridge.actor_token(slot),
				"move":Loader.shared().abilities[species.tables.row_ability[row]].id,"accepted":accepted,"next_step":pool.sequence_step[slot],"floor":game.participation.floor()})


func finish_relay_chain(slot:int,attack:int,accepted:bool)->void:
	super(slot,attack,accepted)
	if not species.relay_kit(pool.species[slot]) or attack!=Enums.Slot.SIGNATURE or not bridge.persist_locked_releases() or not bridge.can_mutate() or not bridge.actor_alive(slot):return
	var scout:Dictionary=bridge.actor(slot)
	scout.framework_chorus_remaining=int(pool.chorus_remaining[slot])
	if scout.framework_chorus_remaining>0:
		scout.framework_cooldowns["root_choir_split_chorus"]=int(scout.ready)


func _resolve(release: Release, now: int, scout: Dictionary, attack: Dictionary) -> void:
	var tables = species.tables
	var row := release.row
	if bridge.persist_locked_releases() and release.ability=="lantern_lure_pull" and release.origin.distance_to(Vector2(scout.pos.x,scout.pos.z))>=Landing.EPS:
		Feedback.stopped(game,scout.pos)
		return
	if is_manifest(row) and not authorize_manifest(release):
		Feedback.stopped(game,scout.pos)
		return
	if release.ability=="cinderbole_threshold_blast" and not DirectionalScreen.source_aligned(release.origin,DirectionalScreen.xz(scout.pos)):
		Feedback.stopped(game,scout.pos)
		return
	if release.ability in ["willow_snare","mantlefern_grasp"] and (not DirectionalScreen.source_aligned(release.origin,DirectionalScreen.xz(scout.pos)) or not rules.screen_allows(release.slot,release.attack)):
		Feedback.stopped(game,scout.pos)
		if bridge.persist_locked_releases():game.Journal.event("combat","mantlefern_commitment_denied",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
		return
	var definition: Dictionary = game.Enemies.get_kind(int(scout.kind))
	var base_damage := float(game.Director.Balance.scout_hit(game, definition, scout))
	var commitment: Dictionary = attack.get(Attacks.SCOUT_COMMIT, {})
	if is_relay(row) and not authorize_relay(release,Vector2(scout.pos.x,scout.pos.z)):
		finish_relay_chain(release.slot,release.attack,false)
		Feedback.stopped(game,scout.pos)
		return
	if is_runner(row):
		if not runner_aligned(release,Vector2(scout.pos.x,scout.pos.z)):
			Feedback.stopped(game,scout.pos)
			game.Journal.event("combat","thornweft_runner_blocked",{"actor":bridge.actor_token(release.slot),"floor":game.participation.floor()})
			return
		if commitment.is_empty():return
		if preload("res://enemy_runner_paths.gd").admit(game,release.origin,release.aim,int(release.data.runner_pattern),release.points,now,base_damage*_damage_scale(row),commitment):
			pool.runner_phase[release.slot]=(pool.runner_phase[release.slot]+1)%3
			if bridge.persist_locked_releases():scout.framework_runner_phase=int(pool.runner_phase[release.slot])
			preload("res://event_audio.gd").enemy(game,attack,true)
		return
	if is_motion(row):
		# The same shared motion advances on subsequent fixed ticks. At
		# launch there is no instantaneous whole-lane hit or teleport.
		preload("res://event_audio.gd").enemy(game,attack,true)
		if not commitment.is_empty():
			commitment=commitment.duplicate()
			# A reconnect between the warning and launch must not change the
			# original recipient identity. Arena-only casts need no save record.
			commitment.target_identity=attack.get("framework_release",{}).get("motion",{}).get("target_identity",game.Session.identity_for(game.players.get(int(commitment.get("target",0)),{})))
		_start_motion(release,bridge.sim.clock.tick,Clock.from_ms(float(maxi(1,int(scout.ready)-now))),base_damage,commitment)
		return
	if (bridge.persist_locked_releases() and release.ability=="huskwhorl_shell_ring" and not _spot_route_valid(release,scout)) or (stationary_ring(release.slot,release.attack) and (release.origin.distance_to(Vector2(scout.pos.x,scout.pos.z))>=Landing.EPS or not _ring_fits_at(release.slot,release.origin))):
		_finish_sequence(release.slot,release.attack,false)
		Feedback.stopped(game,scout.pos)
		game.Journal.event("combat","huskwhorl_action_blocked",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
		return
	if is_opening(release.slot,release.attack):
		if not _execute_opening(release,bridge.sim.clock.tick):
			Feedback.stopped(game,scout.pos)
			return
	elif certified_landing(row):
		# A captured exit is consumed once. Losing the committed approach
		# (displacement, root, movement disabled or changed clearance) cannot
		# produce damage at the distant exit or retarget the original warning.
		if not _host_landing_valid(release,scout,now):
			_finish_sequence(release.slot,release.attack,false)
			Feedback.stopped(game,scout.pos)
			game.Journal.event("combat","huskwhorl_action_blocked" if release.ability=="wasp_skirmish" else "seamroot_emergence_blocked",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
			return
		scout.pos=_v3(release.landing)
		bridge.place(release.slot,scout.pos)
	elif tables.row_delivery[row] == Enums.Delivery.LEAP and Attacks.landing_is_clear(game, scout, attack, now):
		scout.pos = _v3(release.landing)
		bridge.place(release.slot, scout.pos)
	var handler: Handler = handlers.for_row(tables, row)
	var generic := handler == null or port == null or handler.resolve(port, release)
	for follow in release.follow_ups:
		_pulses.append([follow, 1, 0, now + int(follow.data.get("delay_ms", 0)), base_damage * _damage_scale(row)])
	if not generic:
		_finish_sequence(release.slot,release.attack,false)
		if release.data.has("revival_applied"):
			if release.data.revival_applied:preload("res://event_audio.gd").enemy(game,attack,true)
			else:Feedback.stopped(game,scout.pos)
		if bridge.persist_locked_releases() and release.ability=="root_choir_pulse":
			Feedback.stopped(game,scout.pos)
			game.Journal.event("combat","chorusreed_pulse_denied",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
		return
	preload("res://event_audio.gd").enemy(game, attack, true)
	if bridge.persist_locked_releases() and release.ability in ["thornmaw_perch_launch","thornmaw_pounce","thornmaw_leading_pounce"]:
		# A recovery pose is published only after the accepted release.
		# Canceled/blocked openings never manufacture an airborne body.
		var landed:bool=release.ability!="thornmaw_pounce" and Vector2(scout.pos.x,scout.pos.z).distance_to(release.landing)<.015
		var facing:Vector3=attack.face
		if landed:facing=scout.pos+(_v3(release.landing)-_v3(release.origin)).normalized()
		scout.wicker_visual_release={"at":now,"kind":"land" if landed else "stab" if release.ability=="thornmaw_pounce" else "settle",
			"side":clampi(int(attack.get("wicker_side",0)),0,1),"face":facing}
		if landed:
			Feedback.release(game,"wicker_spring",_v3(release.origin),scout.pos,float(attack.radius),Color("#9eac80"))
	var damage_scale := -1.0
	var root_ms := 0
	var pull := 0.0
	var wave_effect:=-1
	for index in tables.row_effect_count[row]:
		var effect: int = tables.row_effect_start[row] + index
		match int(tables.effect_kind[effect]):
			Enums.Effect.DAMAGE:
				damage_scale = tables.effect_scale[effect]
			Enums.Effect.ROOT:
				root_ms = tables.effect_duration_ms[effect]
			Enums.Effect.SCREEN:
				var direction:Vector2=release.areas[0].facing if not release.areas.is_empty() else Vector2.ZERO
				var state:=DirectionalScreen.begin(direction,float(scout.max_hp))
				if not state.is_empty():
					pool.screens[release.slot]=state
					if bridge.persist_locked_releases():
						scout.framework_screen=state
						game.Journal.event("combat","mantlefern_screen_plant",{"actor":bridge.actor_token(release.slot),"direction":state.direction,"capacity":state.capacity,"floor":game.participation.floor()})
			Enums.Effect.WAVE:
				wave_effect=effect
			Enums.Effect.PULL:
				pull = tables.effect_distance[effect]
			Enums.Effect.HAZARD:
				_place_hazards(release, effect, 0)
			Enums.Effect.HASTE_ALLIES:
				_haste_scouts(release, tables.effect_radius[effect] if tables.effect_radius[effect] > 0.0 else tables.row_radius[row],
					tables.effect_duration_ms[effect], now)
			Enums.Effect.SUMMON:
				_summon(release, scout, int(tables.effect_count[effect]))
			Enums.Effect.DECOY:
				Glasscap.release(game, scout, now)
			Enums.Effect.REPEAT:
				_pulses.append([release, int(tables.effect_count[effect]), int(tables.effect_interval_ms[effect]),
					now + int(tables.effect_interval_ms[effect]), base_damage * maxf(damage_scale, 0.0)])
	var admitted_hazards:=0
	for index in release.hazards.size():
		var hazard=release.hazards[index]
		var authored_scale: float = hazard.damage / release.damage if bridge.persist_locked_releases() and release.damage > 0.0 else 1.0
		var serial:int=game.enemy_hazard_serial
		game.Bosses.hazard(game, _v3(hazard.point), hazard.radius, now, hazard.duration_ms, Enums.HAZARD_NAMES[hazard.kind],
			hazard.delay_ms, 1.0, "", commitment, authored_scale)
		if game.enemy_hazard_serial!=serial:admitted_hazards+=1
		# A duration of exactly one shared simulation tick represents an
		# instantaneous delayed impact. The host claims it on the first due
		# authoritative sample, even if the frame arrives after that tick.
		if game.enemy_hazard_serial!=serial and hazard.until-hazard.activate==1:
			game.enemy_hazards.back().impact_once=true
		if game.enemy_hazard_serial!=serial and release.ability in ["orchid_artillery","orchid_offset_spores","orchid_spore_fan"]:
			# Pin only art data to the already admitted area. Never follow a replacement actor.
			const Venom=preload("res://blightbell_venom.gd")
			var body_size:=preload("res://nightbloom_presentation.gd").elite_scale(game.participation.depth()) if bridge.game_slot(release.slot)==-1 else 1.
			var mouth:=Venom.origin(_v3(release.origin),_v3(release.aim),int(scout.get("growth",0)),body_size)
			game.enemy_hazards.back().blight_flight={"from":mouth,"ms":hazard.delay_ms}
		# Both lobs use the admitted point and their own authored vine socket.
		# No independent projectile-damage or cosmetic impact timer.
		if release.ability in ["nightbloom_volley","nightbloom_second_lob"] and game.enemy_hazard_serial!=serial:
			var accepted:Dictionary=game.enemy_hazards.back()
			var side:=1 if release.ability=="nightbloom_second_lob" else 0
			const Flower=preload("res://nightbloom_presentation.gd")
			var body_scale:float=Flower.elite_scale(game.participation.depth()) if bridge.game_slot(release.slot)==-1 else 1.0
			accepted.lob_flight={"from":Flower.emitter(_v3(release.origin),_v3(hazard.point),int(scout.get("growth",0)),side,body_scale),"ms":hazard.delay_ms,"side":side}
	_finish_sequence(release.slot,release.attack,not release.areas.is_empty() and admitted_hazards==release.hazards.size())
	finish_relay_chain(release.slot,release.attack,not release.areas.is_empty())
	if wave_effect>=0 and not release.areas.is_empty():
		var circle:Release.Area=release.areas[0]
		var source:Dictionary=commitment.duplicate()
		if source.is_empty():
			var peer:int=bridge.peer_of(release.player)
			source={"slot":bridge.game_slot(release.slot),"token":bridge.actor_token(release.slot),"epoch":game.participation.epoch(),"target":peer,"target_life":PlayerLifecycle.generation(game.players.get(peer,{}))}
		if not preload("res://enemy_expanding_waves.gd").admit(game,_v3(release.origin),_v3(circle.center),circle.radius,float(tables.effect_radius[wave_effect]),now,int(tables.effect_duration_ms[wave_effect]),base_damage*damage_scale,base_damage*float(tables.effect_scale[wave_effect]),source):Feedback.stopped(game,scout.pos)
		return
	if damage_scale >= 0.0 or pull > 0.0 or root_ms>0:
		# These accepted preview releases expose only their actual committed
		# shape; the damage owner below still decides which lives are hit.
		if bridge.persist_locked_releases():
			if is_relay(row):
				for sector:Release.Area in release.areas:
					Feedback.release(game,"sonic_sector",_v3(sector.from),_v3(sector.from+sector.facing*sector.radius),sector.radius,Color("#e3d2a1"),0.0,sector.span)
				game.Journal.event("combat","chorusreed_pulse_released",{"actor":bridge.actor_token(release.slot),"move":release.ability,"relay":release.data.relay.get("mode","none"),"remaining":int(pool.chorus_remaining[release.slot]),"target_peer":int(commitment.get("target",0)),"target_life":int(commitment.get("target_life",0)),"floor":game.participation.floor()})
			elif release.ability in ["ashen_hart_charge","lantern_lure_bite","graft_thief_slash","seamroot_root_arc","hollowback_stomp","hollowback_right_lash"]:
				var sector: Release.Area=release.areas[0]
				if release.ability=="ashen_hart_charge":scout.cinder_visual_release={"at":now,"until":int(scout.framework_recovery),"kind":"sweep","point":_v3(sector.from),"face":_v3(sector.from+sector.facing*sector.radius)}
				var color:=Color({"ashen_hart_charge":"#e7a15f","lantern_lure_bite":"#e0c180","graft_thief_slash":"#c8bc7c","seamroot_root_arc":"#d1aa75","hollowback_stomp":"#d3a469","hollowback_right_lash":"#d3a469"}[release.ability])
				Feedback.release(game,"sector",_v3(sector.from),_v3(sector.from+sector.facing*sector.radius),sector.radius,color,0.0,sector.span)
				if release.ability in ["hollowback_stomp","hollowback_right_lash"]:
					game.Journal.event("combat","coilpod_lash_released",{"species":"hollowback","actor":bridge.actor_token(release.slot),"move":release.ability,"target_peer":int(commitment.get("target",0)),"target_life":int(commitment.get("target_life",0)),"floor":game.participation.floor()})
			elif release.ability=="seamroot_burrow":
				var circle:Release.Area=release.areas[0]
				Feedback.release(game,"burst",_v3(circle.center),_v3(circle.center),circle.radius,Color("#e1c49b"))
				game.Journal.event("combat","seamroot_emergence",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
			elif release.ability=="cinderbole_threshold_blast":
				var circle:Release.Area=release.areas[0]
				scout.cinder_visual_release={"at":now,"until":int(scout.framework_recovery),"kind":"rupture","point":_v3(circle.center),"face":_v3(circle.center)}
				Feedback.release(game,"cinder_rupture",_v3(circle.center),_v3(circle.center),circle.radius,Color("#f39a51"))
				game.Journal.event("combat","cinderbole_threshold_released",{"actor":bridge.actor_token(release.slot),"threshold":attack.framework_release.threshold,"floor":game.participation.floor()})
			elif release.ability=="wasp_skirmish":
				var circle:Release.Area=release.areas[0]
				if bridge.persist_locked_releases():scout.husk_visual_release={"at":now,"kind":"drop","origin":_v3(release.origin),"point":scout.pos,"heading":0.}
				Feedback.release(game,"seed_drop",_v3(circle.center),_v3(circle.center),circle.radius,Color("#79dfce"))
				game.Journal.event("combat","huskwhorl_action_released",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
			elif release.ability=="huskwhorl_shell_ring":
				# The accepted first lobe fixes orientation; the authored
				# regular eight-position pattern has already been validated.
				if bridge.persist_locked_releases():
					var direction:Vector2=(release.points[0]-release.origin).normalized()
					scout.husk_visual_release={"at":now,"kind":"ring","origin":_v3(release.origin),"point":scout.pos,"heading":atan2(direction.x,direction.y)}
				Feedback.release(game,"shell_ring",_v3(release.origin),_v3(release.points[0]),release.origin.distance_to(release.points[0]),Color("#79dfce"),release.areas[0].radius)
				game.Journal.event("combat","huskwhorl_action_released",{"actor":bridge.actor_token(release.slot),"move":release.ability,"floor":game.participation.floor()})
			elif release.ability=="glasscap_volley":
				var circle: Release.Area=release.areas[0]
				Feedback.release(game,"burst",_v3(release.origin),_v3(circle.center),circle.radius,Color("#b9a2d6"))
			elif is_manifest(row) and tables.row_manifest[row].mode=="link":
				for area:Release.Area in release.areas:
					Feedback.release(game,"wilt_link",_v3(area.from),_v3(area.to),area.width+Release.CONTACT_PADDING,Color("#b5a0d5"),area.width+Release.CONTACT_PADDING)
			elif release.ability=="lantern_lure_pull":
				var area:Release.Area=release.areas[0]
				Feedback.release(game,"pull_pulse",_v3(area.anchor),_v3(area.center),area.radius,Color("#f0d09a"))
		_strike(release, base_damage * maxf(damage_scale, 0.0), root_ms, pull, now, commitment)
		if is_manifest(row) and bridge.can_mutate():finish_manifest(release)


func _grounded_leap_can_move(scout:Dictionary,now:int) -> bool:
	return now>=int(scout.rooted_until) and now>=int(scout.get("stagger_until",0)) and not Frost.rooted(scout,now) and (not game.is_practice_world() or game.session.settings.movement)

func _host_landing_valid(release:Release,scout:Dictionary,now:int)->bool:
	return Landing.valid(release.origin,release.aim,release.landing,Vector2(scout.pos.x,scout.pos.z),_grounded_leap_can_move(scout,now),
		func(a:Vector2,b:Vector2):return _landing_clear(release.slot,a,b))

func _landing_clear(slot:int,a:Vector2,b:Vector2)->bool:
	if not bridge.persist_locked_releases():return super(slot,a,b)
	if game.battlefield.occupied(_v3(b),game.Battlefield.CLEARANCE):return false
	if stationary_species(slot):return bridge.huskwhorl_landing_clear(slot,_v3(a),_v3(b)) and _ring_fits_at(slot,b)
	return game.battlefield.dash(_v3(a),_v3(b)).distance_to(_v3(b))<Landing.EPS

func _ring_fits_at(slot:int,at:Vector2)->bool:
	if not bridge.persist_locked_releases():return super(slot,at)
	if not bridge.can_mutate() or not bridge.actor_alive(slot) or not game.battlefield.can_spawn(_v3(at)):return false
	return Landing.ring_fits(species.tables,species.tables.row(pool.species[slot],Enums.Slot.SPECIAL),at,FieldSight.new(game.battlefield,false),
		func(a:Vector2,b:Vector2,radius:float):return not game.battlefield.occupied(_v3(b),radius) and game.battlefield.clear_line(_v3(a),_v3(b),.12))

func _runner_clear(a:Vector2,b:Vector2,width:float)->bool:
	return not game.battlefield.occupied(_v3(a),width) and not game.battlefield.occupied(_v3(b),width) and game.battlefield.clear_line(_v3(a),_v3(b),width)

func _stationary_refused(slot:int,tick:int)->void:
	if not bridge.persist_locked_releases():super(slot,tick);return
	_finish_sequence(slot,Enums.Slot.SPECIAL,false)
	if bridge.can_mutate() and bridge.actor_alive(slot):
		var body:Dictionary=bridge.actor(slot)
		Feedback.stopped(game,body.pos)
		game.Journal.event("combat","huskwhorl_ring_refused",{"actor":bridge.actor_token(slot),"floor":game.participation.floor()})


## Live committed motion uses the actual terrain sweep, current roster and
## existing HP settlement. The shared base class owns its phase and geometry.
func _motion_travel(slot:int,from:Vector2,to:Vector2)->Vector2:
	var radius:=maxf(game.Battlefield.CLEARANCE,species.hit_radius[pool.species[slot]])
	return game.battlefield.ground.travel(from,to,radius)


func _motion_clear(from:Vector2,to:Vector2)->bool:
	return game.battlefield.clear_line(_v3(from),_v3(to))


func _motion_allowed(slot:int,tick:int)->bool:
	var scout:Dictionary=bridge.actor(slot)
	var now:=CombatClock.now()
	return super(slot,tick) and bridge.can_mutate() and not scout.is_empty() and now>=int(scout.get("stagger_until",0)) \
		and _grounded_leap_can_move(scout,now) and (not game.is_practice_world() or game.session.settings.attacks)


func _motion_current(slot:int,generation:int)->bool:
	return super(slot,generation) and bridge.can_mutate() and bridge.actor_alive(slot)


func _move_motion(slot:int,at:Vector2)->Vector2:
	if not bridge.can_mutate() or not bridge.actor_alive(slot):return _motion_position(slot)
	bridge.actor(slot).pos=_v3(at)
	if slot==bridge.leader_slot and bridge.persist_locked_releases():game.tactics.position=_v3(at)
	bridge.place(slot,_v3(at))
	return at


func _motion_authoritative_point(slot:int,state:Dictionary)->Vector2:
	if not bridge.can_mutate() or not bridge.actor_alive(slot):return state.point
	var at:Vector3=bridge.actor(slot).pos
	return Vector2(at.x,at.z)


func _motion_candidates(slot:int,state:Dictionary,from:Vector2,to:Vector2)->Array:
	var result:Array=[]
	if not bridge.can_mutate() or not bridge.actor_alive(slot):return result
	var source:Dictionary=state.source
	if not source.is_empty() and not Hits.commitment_is_current(game,source):return result
	for player in party.count:
		var peer:int=bridge.peer_of(player)
		var actor:Dictionary=game.players.get(peer,{})
		var life:=PlayerLifecycle.generation(actor)
		# A life generation is globally unique within the host and reserved
		# across restore; the same parked life may return in a different slot.
		if not party.targetable(player) or life<=0 or not Life.alive(actor) or state.contacts.has(life):continue
		var intended:String=source.get("target_identity","")
		var is_intended:bool=game.Session.identity_for(actor)==intended if not intended.is_empty() else peer==int(source.get("target",0))
		if is_intended and life!=int(source.get("target_life",-1)):continue
		var point:Vector3=actor.pos
		var nearest:=Motion.motion_contact(state,from,to,Vector2(point.x,point.z),_motion_clear)
		if nearest.is_finite():result.append({"key":life,"origin":nearest})
	return result


func _motion_deliver(slot:int,state:Dictionary,candidate:Dictionary,tick:int)->bool:
	if not _motion_current(slot,pool.generation[slot]):return false
	var source:Dictionary=state.source
	if not source.is_empty() and not Hits.commitment_is_current(game,source):return false
	var life:int=candidate.key
	var player:=-1
	var peer:=0
	for index in party.count:
		var current:int=bridge.peer_of(index)
		var recipient:Dictionary=game.players.get(current,{})
		if Life.alive(recipient) and PlayerLifecycle.matches(recipient,life):
			player=index;peer=current;break
	if player<0:return true
	var outcome:Dictionary={}
	game.tactics.resolve_attack_from(bridge.game_slot(slot),func():outcome.merge(IncomingHit.resolve_world(game,peer,life,CombatClock.now(),state.damage,0,_v3(candidate.origin),true)))
	if int(outcome.get("kind",IncomingHit.Outcome.REJECTED))==IncomingHit.Outcome.UNCOMMITTED:
		# Existing contact settlement distinguishes a recoverable failure
		# from blocked/uncertain durability. On verified rollback return the
		# candidate to the exact restored roster, never the discarded sim.
		if bridge.persist_locked_releases() and not game.persistence_session.is_blocked() and game.participation.active() \
			and not source.is_empty() and Hits.commitment_is_current(game,source) and game.encounter.alive(bridge.game_slot(slot)):
			var restored:Dictionary=game.encounter.combat_body(bridge.game_slot(slot)).get("framework_motion",{})
			if restored==state:
				restored.contacts.erase(candidate.key)
				restored.pending.push_front(candidate.duplicate(true))
				if bridge.can_mutate():
					state.contacts.erase(candidate.key);state.pending.push_front(candidate)
		return false
	if bridge.can_mutate() and int(outcome.get("applied_hp",0))>0:
		bridge.sim.record_hit(slot,pool.generation[slot],player,float(outcome.applied_hp))
	return _motion_current(slot,pool.generation[slot])


func _motion_publish(slot:int,state:Dictionary,_tick:int)->void:
	if not bridge.can_mutate() or not bridge.actor_alive(slot):return
	var scout:Dictionary=bridge.actor(slot)
	var now:=CombatClock.now()
	var previous:Dictionary=scout.get("framework_motion",{})
	if state.is_empty():
		scout.erase("framework_motion")
		scout.erase("framework_motion_committed")
		scout.ready=now
		scout.framework_recovery=now
		return
	var braking:bool=int(state.brake_left)>=0
	scout.ready=now+ceili(Motion.remaining(state)*MS_PER_TICK)
	scout.framework_recovery=scout.ready if braking else 0
	if bridge.persist_locked_releases() or state.has("front_depth"):
		scout.framework_motion_committed=true
		scout.framework_motion=state.duplicate(true)
		if bridge.persist_locked_releases() and (previous.is_empty() or (int(previous.brake_left)<0 and braking)):
			game.Journal.event("combat","enemy_committed_motion",{"actor":bridge.actor_token(slot),"move":state.ability,"phase":"brake" if braking else "travel","point":_v3(state.point),"end":_v3(state.end),"floor":game.participation.floor()})


func _spot_route_valid(release:Release,scout:Dictionary) -> bool:
	var origin:=_v3(release.origin)
	if release.points.size()!=int(species.tables.row_area_count[release.row]) or Vector3(scout.pos).distance_to(origin)>.05:
		return false
	if release.ability=="huskwhorl_shell_ring" and not game.battlefield.can_spawn(origin):return false
	var radius:float=species.tables.row_spot_radius[release.row]
	for point in release.points:
		var world_point:=_v3(point)
		if game.battlefield.occupied(world_point,radius) or not game.battlefield.clear_line(origin,world_point,.12):
			return false
	return true


func _damage_scale(row: int) -> float:
	var tables = species.tables
	for index in tables.row_effect_count[row]:
		var effect: int = tables.row_effect_start[row] + index
		if tables.effect_kind[effect] == Enums.Effect.DAMAGE:
			return tables.effect_scale[effect]
	return 0.0


## Hits every living player inside the release, once each, through the game's player-hit rules.
func _strike(release: Release, damage: float, root_ms: int, pull: float, now: int, commitment: Dictionary) -> void:
	var sight := FieldSight.new(game.battlefield, species.tables.row_sight[release.row] == Enums.Sight.COMBAT)
	var before: PackedFloat32Array = bridge.party_health()
	var anchor := _v3(release.pull_anchor())
	for peer: int in game.players.keys():
		if not bridge.can_mutate():
			break
		var actor: Dictionary = game.players[peer]
		var life := PlayerLifecycle.generation(actor)
		if life <= 0 or not Life.alive(actor) or not release.hits(Vector2(actor.pos.x, actor.pos.z), sight):
			continue
		if not commitment.is_empty() and not Hits.commitment_is_current(game, commitment):
			break
		if bridge.persist_locked_releases() and peer==int(commitment.get("target",0)) and life!=int(commitment.get("target_life",-1)):
			continue
		if damage > 0.0:
			IncomingHit.resolve_world(game, peer, life, now, damage, root_ms, anchor, true)
		elif root_ms>0 and release.ability=="mantlefern_grasp" and IncomingHit.grasp(game,peer,life,now,root_ms):
			Feedback.release(game,"burst",actor.pos,actor.pos,.42,Color("#a2b77e"))
			game.Journal.event("combat","mantlefern_grasp",{"actor":bridge.actor_token(release.slot),"target_peer":peer,"target_life":life,"duration_ms":root_ms,"floor":game.participation.floor()})
		var survivor: Dictionary = game.players.get(peer, {})
		if pull > 0.0 and Life.alive(survivor) and PlayerLifecycle.matches(survivor, life):
			var original:Vector3=survivor.pos
			survivor.pos = game.battlefield.dash(survivor.pos, survivor.pos.move_toward(anchor, pull))
			if bridge.persist_locked_releases() and release.ability=="lantern_lure_pull" and not original.is_equal_approx(survivor.pos):
				Feedback.release(game,"pulled",original,survivor.pos,0.0,Color("#f0d09a"),.18)
				game.Journal.event("combat","enemy_pull_applied",{"species":"lantern_lure","actor":bridge.actor_token(release.slot),"move":release.ability,"target_peer":peer,"target_life":life,"distance":original.distance_to(survivor.pos),"floor":game.participation.floor()})
	bridge.credit_hits(release.slot, before)


## Hastes fighting enemies within reach and sight, in the game and in the simulation.
func _haste_scouts(release: Release, radius: float, duration_ms: int, now: int) -> void:
	var origin := _v3(release.origin)
	for slot in game.encounter.scout_count():
		var other: Dictionary = game.encounter.scout(slot)
		if slot == release.slot or not game.encounter.alive(slot) or game.Enemies.is_support(int(other.get("kind", 0))):
			continue
		if other.pos.distance_to(origin) <= radius and game.battlefield.clear_line(origin, other.pos):
			other.haste_until = now + duration_ms


func _summon(release: Release, scout: Dictionary, count: int) -> void:
	var room := BROOD_LIMIT - int(scout.get("summons", 0))
	if room <= 0:
		return
	for at in Support.brood_sites(game, _v3(release.origin), mini(count, room)):
		if Support.spawn_brood_at(game, at, true) >= 0:
			scout.summons = int(scout.get("summons", 0)) + 1


func _tick_pulses(now: int) -> void:
	var kept: Array = []
	for entry in _pulses:
		var release: Release = entry[0]
		if not bridge.actor_alive(release.slot) or pool.generation[release.slot] != release.generation:
			continue
		if now < int(entry[3]):
			kept.append(entry)
			continue
		game.tactics.resolve_attack_from(bridge.game_slot(release.slot),
			_strike.bind(release, float(entry[4]), 0, 0.0, now, {}))
		if int(entry[1]) > 1:
			kept.append([release, int(entry[1]) - 1, int(entry[2]), now + int(entry[2]), float(entry[4])])
	_pulses = kept
