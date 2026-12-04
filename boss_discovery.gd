extends RefCounted
## One encounter-local reveal, admitted by the host from ordinary player
## sight. Tactical memory is already part of rollback and suspended floors.
const Key := "boss_discovered"
const Config = preload("res://encounter_config.gd")
const Sight = preload("res://exploration.gd")
const Life = preload("res://expedition_life.gd")
const Session = preload("res://network_session.gd")
const Screen = preload("res://mob_sim/abilities/directional_screen.gd")
const Attacks = preload("res://enemy_attack.gd")
const Journal = preload("res://diagnostic_journal.gd")
const Orchard = preload("res://orchard_moves.gd")
const Bloom = preload("res://bloom_moves.gd")
const Matriarch = preload("res://matriarch_moves.gd")
const Drowned = preload("res://drowned_moves.gd")

static func supported(kind: int) -> bool:
	return kind in [20, Drowned.KIND, Matriarch.KIND, Bloom.KIND]

static func body_margin(kind: int, phase: int, modern: bool) -> float:
	if not modern: return 0.0
	match kind:
		20: return Orchard.BODY_RADIUS
		Drowned.KIND: return Drowned.body_radius(phase)
		Matriarch.KIND: return Matriarch.BODY_RADIUS
		Bloom.KIND: return Bloom.BODY_RADIUS
	return 0.0

static func screen_hidden(observer: Vector3, point: Vector3, target: int, poses: Dictionary) -> bool:
	for slot in poses:
		var pose: Dictionary = poses[slot]
		if slot == target or not pose.has("screen_direction"): continue
		var fraction := Screen.entry({"direction":Screen.xz(pose.screen_direction)},Screen.xz(pose.screen_origin),Screen.xz(observer),Screen.xz(point),0.0)
		if fraction != INF: return true
	return false

static func revealed(game: Node) -> bool:
	return game.participation.active() and supported(game.tactics.boss_kind) and game.enemy_health() > 0 and game.tactics.memory.get(Key,false) == true

static func valid_saved(game: Node) -> bool:
	return typeof(game.tactics.memory.get(Key,false)) == TYPE_BOOL

## True only on the authoritative first-sighting edge. Future coordinated
## awakening scenes can consume this edge, never a restored memory flag.
static func observe(game: Node) -> bool:
	if not game.multiplayer.is_server() or not game.persistence_session.can_simulate(): return false
	var kind: int = game.tactics.boss_kind
	if not supported(kind) or not game.participation.active() or game.enemy_health() <= 0 or revealed(game): return false
	var modern := Orchard.modern(game) or Bloom.modern(game) or Matriarch.modern(game) or Drowned.modern(game)
	# The whirlpool is the submerged transition, not a new surfaced lobe.
	if kind == Drowned.KIND and modern and game.tactics.boss_phase == Drowned.WHIRLPOOL: return false
	var reach := Sight.SIGHT + body_margin(kind,game.tactics.boss_phase,modern)
	var point: Vector3 = game.tactics.position
	for peer in game.participation.participants():
		var actor: Dictionary = game.players.get(peer,{})
		if actor.is_empty() or not Life.alive(actor) or (peer != game.HOST and not Session.ready_for(actor)): continue
		var observer: Vector3 = actor.pos
		if observer.distance_to(point) > reach: continue
		if screen_hidden(observer,point,-1,Attacks.poses(Screen.hints(game))): continue
		game.tactics.memory[Key] = true
		Journal.event("expedition","boss_first_sighting",{"kind":kind,"peer":peer,"floor":game.participation.floor(),"seed":game.participation.seed()})
		return true
	return false

static func view(game: Node, campaign: PackedInt32Array, wild: bool) -> Dictionary:
	if not wild or campaign.size() <= Config.BOSS_PHASE: return {}
	var kind := campaign[Config.BOSS_KIND]
	var hp: int = game.enemy_health()
	if not supported(kind) or hp <= 0: return {}
	return {"identity":str([campaign[0],campaign[9],campaign[8],kind]),"kind":kind,
		"discovered":campaign[Config.BOSS_DISCOVERED] == 1,"hp":hp,"maximum":game.encounter_health()}
