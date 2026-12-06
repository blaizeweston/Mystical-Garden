extends RefCounted
## Host authority for enemy membership, hit points and defeat on the current floor.
## Slot -1 is the floor's leader. Scout slots stay in packet order until replaced.
## AI uses the tactics record for movement and behavior, without HP or spawn identity.

const Config = preload("res://encounter_config.gd")
const Catalog = preload("res://enemy_catalog.gd")
const Screen = preload("res://mob_sim/abilities/directional_screen.gd")
const Pressure = preload("res://mob_sim/abilities/health_pressure.gd")
const Clock = preload("res://combat_clock.gd")

class Member extends RefCounted:
	var token: int
	var hp: int
	var ended: bool = false
	# A despawn is not a confirmed defeat. A revived life has a fresh
	# contact token but refers to the one already-paid original defeat.
	var defeated:bool=false
	var revived_from:int=0
	var tactics: Dictionary

	func _init(spawn_token: int, starting_hp: int, behavior: Dictionary) -> void:
		token = spawn_token
		hp = maxi(0, starting_hp)
		tactics = behavior

var _leader: Member
var _scouts: Array[Member] = []
var _last_token := 0
var _reserved_tokens: Dictionary[int, bool] = {}

func _init(initial_leader_hp: int = 0) -> void:
	_leader = Member.new(0, initial_leader_hp, {})

func _next_token() -> int:
	_last_token += 1
	return _last_token

## Reserve the ID before authored variant selection. A plan can spend it once.
func reserve_token() -> int:
	var spawn_token := _next_token()
	_reserved_tokens[spawn_token] = true
	return spawn_token

func begin_floor(leader_hp: int) -> void:
	_reserved_tokens.clear()
	_leader = Member.new(0, leader_hp, {})
	clear_scouts()

func clear_scouts() -> void:
	_scouts.clear()

## The detached spawn plan is consumed here. Its remaining fields belong to AI.
func register_scout(authored: Dictionary, slot: int = -1) -> int:
	if slot < 0:
		slot = _scouts.size()
	if slot > _scouts.size() or slot >= Config.MAX_SCOUTS:
		return -1
	if scout_slot(authored) >= 0:
		return -1
	var member := _register(authored)
	if slot == _scouts.size():
		_scouts.append(member)
	else:
		_scouts[slot] = member
	return slot

## An elite uses scout-shaped tactics but remains the one leader in the roster.
func register_leader_tactics(authored: Dictionary) -> Dictionary:
	# Attaching the role body enriches the same living enemy; it is not a
	# despawn/spawn. Keep HP, defeat state and captured status identity intact.
	var registered := _register(authored)
	_leader.tactics = registered.tactics
	return _leader.tactics

## Live role-specific body for the gate elite, stored once with the leader member.
func leader_tactics() -> Dictionary:
	return _leader.tactics

## Fresh botanical gate-leader admission happens before any combat receipt.
## Historical leaders retain their existing token and resolver.
func identify_framework_leader() -> void:
	if _leader.token==0 and _leader.tactics.get("framework_kit","")=="botanical_base_v1":
		_leader.token=_next_token()

func combat_body(slot:int) -> Dictionary:
	return leader_tactics() if slot==-1 else scout(slot)

static func framework_game_slot(slot:int)->int:
	return -1 if slot==Config.MAX_SCOUTS else slot

static func framework_sim_slot(slot:int)->int:
	return Config.MAX_SCOUTS if slot==-1 else slot

func _register(authored: Dictionary) -> Member:
	var spawn_token := int(authored.get("spawn_token", 0))
	if not _reserved_tokens.erase(spawn_token):
		spawn_token = _next_token()
	var member := Member.new(spawn_token, int(authored.get("hp", 0)), authored)
	authored.erase("spawn_token")
	authored.erase("hp")
	return member

func scout_count() -> int:
	return _scouts.size()

func first_open_scout_slot(preserve_corpses:=false) -> int:
	for slot in _scouts.size():
		if _scouts[slot].hp <= 0 and (not preserve_corpses or not can_reanimate(slot)):
			return slot
	return _scouts.size()

func scout(slot: int) -> Dictionary:
	return _scouts[slot].tactics if slot >= 0 and slot < _scouts.size() else {}

func scout_slot(tactics: Dictionary) -> int:
	for slot in _scouts.size():
		if is_same(_scouts[slot].tactics, tactics):
			return slot
	return -2

## Freeze only IDs while AI runs. A newly filled slot can act on the next tick.
func scout_tokens() -> PackedInt64Array:
	var result := PackedInt64Array()
	for member in _scouts:
		result.append(member.token)
	return result

## The returned container is detached. Its tactics are still live.
func scout_tactics() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for member in _scouts:
		result.append(member.tactics)
	return result

func _member(slot: int) -> Member:
	if slot == -1:
		return _leader
	return _scouts[slot] if slot >= 0 and slot < _scouts.size() else null

func _member_for(tactics: Dictionary) -> Member:
	if is_same(_leader.tactics, tactics):
		return _leader
	var slot := scout_slot(tactics)
	return _scouts[slot] if slot >= 0 else null

func hp(slot: int = -1) -> int:
	var member := _member(slot)
	return member.hp if member != null else 0

func hp_for(tactics: Dictionary) -> int:
	var member := _member_for(tactics)
	return member.hp if member != null else int(tactics.get("hp", 0))

func token(slot: int) -> int:
	return _scouts[slot].token if slot >= 0 and slot < _scouts.size() else -1

## Stable text key used by one attack to claim each contacted occupant once.
func contact_key(slot: int) -> String:
	return "leader" if slot == -1 else str(token(slot))

## Both leaders and scouts have a member identity. Keep token()'s historical
## scout-only convention unchanged for its existing callers and packet logic.
func spawn_identity(slot: int) -> int:
	var member := _member(slot)
	return member.token if member != null else -1

func token_for(tactics: Dictionary) -> int:
	var member := _member_for(tactics)
	return member.token if member != null else int(tactics.get("spawn_token", 0))

func alive(slot: int, expected_token: int = -1) -> bool:
	var member := _member(slot)
	return member != null and member.hp > 0 and (expected_token < 0 or member.token == expected_token)

## The marked host adapter captured this native intent in the same roster
## savepoint as the release and mana. Neither rendering nor wall time decides
## when vulnerability starts or ends; an invalidated executor cannot change
## the restored fact. Legacy and dead participants never qualify.
func framework_channeling(slot:int) -> bool:
	if not alive(slot):return false
	var actor:=combat_body(slot)
	var mana:Variant=actor.get("framework_mana",{})
	return actor.get("framework_kit","") in ["botanical_base_v1","botanical_preview_v1"] \
		and int(actor.get("windup",0))<=0 and mana is Dictionary and mana.get("channel") is bool and mana.channel

func position(slot: int) -> Vector3:
	return combat_body(slot).get("pos", Vector3.INF)

## Explicit override for spawn setup and specialized recovery.
func set_hp(slot: int, value: int) -> void:
	var member := _member(slot)
	if member != null:
		member.hp = maxi(0, value)

## Damage is already resolved by combat. Accept it only for the intended occupant.
func apply_damage(slot: int, damage: int, expected_token: int = -1) -> int:
	if damage <= 0 or not alive(slot, expected_token):
		return 0
	var member := _member(slot)
	var applied := mini(damage, member.hp)
	member.hp -= applied
	if applied>0 and member.tactics.has("framework_lantern"):
		preload("res://enemy_lanternmaw.gd").reveal(member.tactics,Clock.now())
	if member.tactics.has("framework_pressure"):
		var state:Dictionary=member.tactics.framework_pressure
		var config:Dictionary=preload("res://mob_sim/definitions/definition_loader.gd").shared().species[int(member.tactics.kind)].health_pressure
		state.reached=Pressure.reached(config.thresholds,state.reached,float(member.hp),float(member.tactics.max_hp))
	var screen:Dictionary=member.tactics.get("framework_screen",{})
	if not screen.is_empty():
		var remaining:=Screen.consume(screen,applied)
		if remaining.is_empty() or member.hp<=0:
			member.tactics.erase("framework_screen")
			member.tactics.windup=0
			member.tactics.erase("attack")
			member.tactics.ready=maxi(int(member.tactics.ready),Clock.now()+Screen.RECOVERY_MS)
			member.tactics.framework_recovery=member.tactics.ready
		else:member.tactics.framework_screen=remaining
	return applied

func despawn(slot: int) -> void:
	var member := _member(slot)
	if member != null:
		member.hp = 0
		member.ended = true

func death_pending(slot: int, expected_token: int = -1) -> bool:
	var member := _member(slot)
	return member != null and member.hp == 0 and not member.ended \
		and (expected_token < 0 or member.token == expected_token)

func confirm_death(slot: int) -> bool:
	if not death_pending(slot):
		return false
	_member(slot).ended = true
	_member(slot).defeated=true
	return true

func reanimated(slot:int)->bool:
	var member:=_member(slot)
	return slot>=0 and member!=null and member.revived_from>0

func can_reanimate(slot:int,expected_token:=-1)->bool:
	var member:=_member(slot)
	return (slot>=0 and member!=null and member.hp==0 and member.ended and member.defeated and member.revived_from==0
		and (expected_token<0 or member.token==expected_token) and not member.tactics.get("summoned",false)
		and not member.tactics.get("escaped",false) and not member.tactics.get("gate_elite",false))

func valid_reanimation_records()->bool:
	var origins:Dictionary={}
	for member in _scouts:
		if member.revived_from<0 or (member.defeated and not member.ended):return false
		if member.revived_from==0:continue
		if member.revived_from>=member.token or member.tactics.get("summoned",false) or origins.has(member.revived_from):return false
		if _scouts.any(func(other):return other.token==member.revived_from):return false
		origins[member.revived_from]=true
	return true

## A single in-memory roster operation spends surviving caster health and
## replaces only the actual confirmed-dead life with a fresh combat token.
## Neither a host save nor a reward is independently published here.
func reanimate(source:int,source_token:int,slot:int,dead_token:int,plan:Dictionary,cost:int,restored:int)->bool:
	if source<0 or source==slot or source_token<=0 or dead_token<=0 or not alive(source,source_token) or not can_reanimate(slot,dead_token) or cost<=0 or restored<=0:return false
	var caster:=_member(source);var dead:=_member(slot)
	if int(caster.tactics.get("kind",-1))!=15 or caster.hp<=cost or int(plan.get("kind",-1))!=int(dead.tactics.get("kind",-2)) or plan.get("pos")!=dead.tactics.get("pos") or restored>int(dead.tactics.get("max_hp",0)) or int(plan.get("max_hp",0))!=int(dead.tactics.get("max_hp",0)) or plan.get("summoned",false):return false
	plan.hp=restored
	var body:=_register(plan)
	body.revived_from=dead.token
	caster.hp-=cost
	_scouts[slot]=body
	return true

func living_scout_count() -> int:
	var count := 0
	for member in _scouts:
		count += int(member.hp > 0)
	return count

func cleared() -> bool:
	return _leader.hp <= 0 and living_scout_count() == 0

func scout_view(slot: int) -> Dictionary:
	var member := _member(slot) if slot >= 0 else null
	if member == null:
		return {}
	var view := member.tactics.duplicate(true)
	view["hp"] = member.hp
	view["spawn_token"] = member.token
	return view

func scout_views() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in _scouts.size():
		result.append(scout_view(slot))
	return result

## Scalar projections retain protocol 41's packet order and layout.
func scout_codes(now: int=0,pollen:Dictionary={}) -> PackedInt32Array:
	var result := PackedInt32Array()
	for slot in Config.MAX_SCOUTS:
		var behavior := scout(slot)
		result.append(presentation_code(behavior,now,pollen.has(slot)))
	return result

static func presentation_code(behavior:Dictionary,now:int=0,pollen_active:bool=false)->int:
	var code := Catalog.encode(int(behavior.get("kind", 0)), int(behavior.get("mutations", 0)), int(behavior.get("growth", 0)))
	if behavior.has("orchard_wall"):code|=Catalog.ORCHARD_PRESENTATION
	if behavior.has("bloom_guardian"):code|=Catalog.BLOOM_PRESENTATION
	if behavior.has("matriarch_sapling"):code|=Catalog.MATRIARCH_PRESENTATION
	if behavior.has("drowned_minion"):code|=Catalog.DROWNED_PRESENTATION
	if behavior.get("framework_kit","") in ["botanical_base_v1","botanical_preview_v1"]:
		code |= Catalog.BOTANICAL_PRESENTATION
		if int(behavior.get("windup",0))<=0 and now<int(behavior.get("framework_recovery",0)):
			code |= Catalog.BOTANICAL_RECOVERY
		if not behavior.get("stolen",[]).is_empty():
			code |= Catalog.BOTANICAL_CARRY
		var strain:Variant=behavior.get("framework_support_strain",-1)
		if int(behavior.get("kind",-1))==3 and strain is int and strain>=0 and strain<3:
			code|=(int(behavior.framework_support_strain)+1)<<Catalog.BOTANICAL_POLLEN_SHIFT
			if pollen_active:code|=Catalog.BOTANICAL_POLLEN_ACTIVE
		if int(behavior.get("kind",-1))==2:
			if int(behavior.get("framework_dormancy",0))==1:code|=Catalog.BOTANICAL_MOULD_DORMANT
			if int(behavior.get("framework_dormancy",0))==2:code|=Catalog.BOTANICAL_MOULD_WAKING
		if int(behavior.get("kind",-1))==8 and (int(behavior.get("framework_sequence",0))==1 or (behavior.get("mode","")=="husk_ring" and now<int(behavior.get("framework_recovery",0)))):
			code|=Catalog.BOTANICAL_HUSK_GROUNDED
		if int(behavior.get("kind",-1))==17 and behavior.has("framework_pressure"):
			code|=int(behavior.framework_pressure.reached)<<Catalog.BOTANICAL_CINDER_CRACK_SHIFT
		if int(behavior.get("kind",-1))==18 and behavior.has("framework_copy"):code|=Catalog.BOTANICAL_WILT_COPY
	return code

func scout_pack(now: int) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for member in _scouts:
		var behavior := member.tactics
		result.append_array(PackedFloat32Array([behavior.pos.x, behavior.pos.z, member.hp,
			float(behavior.windup > 0), float(int(now < int(behavior.rooted_until)) | (2 if now < int(behavior.get("haste_until", 0)) else 0)),
			float(behavior.ranged), behavior.blast.x, behavior.blast.z]))
	return result

func savepoint() -> Dictionary:
	var members: Array[Dictionary] = []
	for member in _scouts:
		members.append(_capture(member))
	return {"leader": _capture(_leader), "scouts": members, "last_token": _last_token}

func _capture(member: Member) -> Dictionary:
	return {"token": member.token, "hp": member.hp, "ended": member.ended, "defeated":member.defeated,"revived_from":member.revived_from,"tactics": member.tactics.duplicate(true)}

func _restore_member(state: Dictionary) -> Member:
	var member := Member.new(int(state.token), int(state.hp), state.tactics.duplicate(true))
	member.ended = bool(state.ended)
	# Old suspended bodies lack reliable proof of defeated-vs-despawned;
	# they are never retroactively made eligible for a new rewardless life.
	member.defeated=bool(state.get("defeated",false))
	member.revived_from=int(state.get("revived_from",0))
	return member

func restore_savepoint(state: Dictionary) -> void:
	# An aborted plan must never make an ID available to another spawn.
	_reserved_tokens.clear()
	_last_token = maxi(_last_token,int(state.get("last_token",0)))
	_leader = _restore_member(state.leader)
	_scouts.clear()
	for member in state.scouts:
		_scouts.append(_restore_member(member))
