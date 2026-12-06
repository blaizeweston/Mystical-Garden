extends "res://enemy_framework_bridge.gd"
## Normal Wilds admission and lifetime. Only explicitly admitted, newly
## spawned, fully supported base kits enter this adapter. Historical suspended
## actors and unsupported species keep their existing resolver.

const KIT := "botanical_base_v1"
const SUPPORTED := ["orchid", "graft_thief", "nightbloom", "rootbound", "bellcap", "gallhorn", "thornmaw", "willow", "colossus", "hollowback", "seamroot", "wasp", "ashen_hart", "spore_widow", "root_choir","lantern_lure","glasscap","broodmother","stalkling","pallbearer"]
## An incomplete kit can exercise an approved real submove in isolated
## practice, but must never replace a full ordinary encounter.
const PREVIEW_KIT := "botanical_preview_v1"
const PREVIEW_LABELS:Dictionary={}
const BASE_ABILITY := {"orchid":"orchid_artillery","graft_thief":"graft_thief_slash","colossus":"colossus_stomp","thornmaw":"thornmaw_pounce","nightbloom":"nightbloom_volley","ashen_hart":"ashen_hart_charge","glasscap":"glasscap_volley","lantern_lure":"lantern_lure_pull","seamroot":"seamroot_burrow","hollowback":"hollowback_stomp","spore_widow":"spore_widow_web","root_choir":"root_choir_pulse","wasp":"wasp_skirmish","rootbound":"rootbound_sweep","gallhorn":"gallhorn_charge","broodmother":"broodmother_hatch","stalkling":"stalkling_lunge","pallbearer":"pallbearer_tether"}
const Attacks = preload("res://enemy_attack.gd")
const Definitions = preload("res://mob_sim/definitions/definition_loader.gd")
const Pressure=preload("res://mob_sim/abilities/health_pressure.gd")
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const SonicRelay=preload("res://mob_sim/abilities/sonic_relay.gd")
const Lantern=preload("res://enemy_lanternmaw.gd")
const Wilt=preload("res://enemy_wiltshade.gd")
const Brood=preload("res://enemy_sporemidden.gd")
const Grave=preload("res://enemy_gravegraft.gd")
const Manifest=preload("res://mob_sim/abilities/manifestations.gd")
const MobActions = preload("res://mob_sim/mob_actions.gd")
const MobContract = preload("res://mob_sim/mob_contract.gd")
const MobClock = preload("res://mob_sim/mob_clock.gd")
const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
const Pollen=preload("res://mob_sim/abilities/sustained_support.gd")
const MobRelease=preload("res://mob_sim/mob_release.gd")
const Perches=preload("res://enemy_perches.gd")
const Screen=preload("res://mob_sim/abilities/directional_screen.gd")
const MARKER := "framework_kit"

var _field: RefCounted
var _epoch := -1
var _invalidated := false


func _init(world: Node) -> void:
	super(world)


static func mark_new(scout: Dictionary, allow_preview := false) -> void:
	var identity:String=Catalog.get_kind(int(scout.get("kind",-1))).id
	if identity in SUPPORTED and available() and (identity not in ["bellcap","gallhorn"] or NavWorld.support_available()):
		scout[MARKER] = KIT
		if identity in ["graft_thief","nightbloom","rootbound","bellcap","gallhorn","thornmaw","willow","colossus","hollowback","seamroot","wasp","ashen_hart","spore_widow","root_choir","lantern_lure","glasscap","broodmother","stalkling","pallbearer"]:
			scout.variant=""
		if identity=="lantern_lure":scout[Lantern.KEY]=Lantern.fresh()
		if identity=="root_choir":scout.framework_chorus_remaining=0
		if identity=="spore_widow":scout.framework_runner_phase=0
		if identity=="ashen_hart":scout.framework_pressure=Pressure.fresh()
		if identity=="bellcap":scout.framework_support_strain=Pollen.strain_for(int(scout.get("spawn_token",1)))
		if identity=="gallhorn":scout.framework_dormancy=int(posmod(int(scout.get("spawn_token",1)),3)==0)
		if identity=="thornmaw":scout.framework_perched=false
	elif allow_preview and identity in PREVIEW_LABELS and available():
		scout[MARKER]=PREVIEW_KIT
		scout.variant=""
	if scout.has(MARKER) and not Definitions.shared().species[int(scout.kind)].sequence.is_empty():
		scout.framework_sequence=0


static func marked(scout: Dictionary) -> bool:
	var identity:String=Catalog.get_kind(int(scout.get("kind",-1))).id
	return (scout.get(MARKER,"")==KIT and identity in SUPPORTED) or (scout.get(MARKER,"")==PREVIEW_KIT and identity in PREVIEW_LABELS)

## Only fresh floors and explicit practice selections opt in. An unmarked
## suspended leader keeps its original captured legacy actions.
static func admit_leader(game:Node)->bool:
	if game.tactics.boss_kind>=0 or not game.encounter.alive(-1):return false
	var body:Dictionary=Elite.state(game)
	mark_new(body)
	if not marked(body):return false
	body.variant=""
	game.encounter.identify_framework_leader()
	return true

static func leader_flags(game:Node)->int:
	var body:Dictionary=game.encounter.leader_tactics()
	if game.tactics.boss_kind>=0 or not marked(body):return 0
	# Low fields remain the leader's existing catalog identity, mutations
	# and growth. Reuse the scout presentation bits, including pose state.
	return game.encounter.presentation_code(body,CombatClock.now()) & ~((1<<21)-1) & ~(3<<24)


func owns(slot: int) -> bool:
	# Even an incompatible saved mark is never handed back to the legacy
	# executor. The preparation boundary refuses that version explicitly.
	return (slot==-1 and game.tactics.boss_kind<0 and game.encounter.leader_tactics().has(MARKER)) or (slot>=0 and slot<game.encounter.scout_count() and game.encounter.scout(slot).has(MARKER))


## Rebuild only on floor/rollback changes; no independent persistent actor
## state. All committed geometry and ready times belong to EncounterRoster.
func prepare() -> bool:
	if not game.encounter.valid_reanimation_records():
		error="The saved defeated/reanimated identities are inconsistent; keep the original suspended expedition."
		return false
	var any := false
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):
			continue
		var scout: Dictionary = game.encounter.combat_body(slot)
		if scout.has(MARKER) and (not marked(scout) or (scout[MARKER]==PREVIEW_KIT and not game.is_practice_world())):
			error = "This fight uses an unsupported botanical kit version; keep its saved expedition."
			return false
		if slot==-1 and scout.has(MARKER) and (game.tactics.boss_kind>=0 or not scout.get("gate_elite",false) or int(scout.kind)!=game.enemy_kind or game.encounter.spawn_identity(-1)<=0):
			error="The saved botanical elite has an incompatible encounter identity."
			return false
		if owns(slot):
			any = true
	if not any:
		release()
		_field = null
		error = ""
		return true
	if not game.multiplayer.is_server() or not available():
		error = "The botanical encounter's required navigation framework is unavailable."
		return false
	if sim != null and not _invalidated and _field == game.battlefield and _epoch == game.participation.epoch():
		return true
	var contract := MobContract.new()
	for slot in range(-1,game.encounter.scout_count()):
		if game.encounter.alive(slot) and owns(slot) and (not _valid_capture(slot) or not _valid_cooldowns(slot) or not _valid_mana(slot,contract) or not _valid_sequence(slot) or not _valid_motion(slot) or not _valid_support(slot) or not _valid_dormancy(slot) or not _valid_perch(slot) or not _valid_screen(slot) or not _valid_pressure(slot) or not _valid_runner(slot) or not _valid_chorus(slot) or not _valid_lantern(slot) or not _valid_wilt(slot) or not Brood.valid(game,slot)):
			error = "The saved botanical attack is incompatible; keep the saved expedition and use its matching game version."
			return false
	_field = game.battlefield
	_epoch = game.participation.epoch()
	_invalidated = false
	error = ""
	return begin_round(game.participation.seed())


func _valid_support(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if Catalog.get_kind(int(scout.kind)).id!="bellcap":return not scout.has("framework_support_strain")
	return NavWorld.support_available() and Pollen.valid_strain(scout.get("framework_support_strain")) and int(scout.windup)<=0 and not scout.has("attack") and not scout.has("framework_mana") and scout.get("framework_cooldowns",{}).is_empty()


func _valid_dormancy(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if Catalog.get_kind(int(scout.kind)).id!="gallhorn":return not scout.has("framework_dormancy") and not scout.has("framework_wake_until")
	var phase:Variant=scout.get("framework_dormancy")
	if not NavWorld.support_available() or not phase is int or phase<0 or phase>2:return false
	if phase==0:return not scout.has("framework_wake_until")
	if int(scout.windup)>0 or scout.has("attack") or scout.has("framework_motion") or not scout.get("framework_cooldowns",{}).is_empty():return false
	if phase==1:return not scout.has("framework_wake_until")
	var due:Variant=scout.get("framework_wake_until")
	return due is int and due>0 and int(scout.ready)>=due


func _valid_perch(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if int(scout.kind)!=Perches.KIND:return not scout.has("framework_perch") and not scout.has("framework_perched")
	if not scout.get("framework_perched") is bool:return false
	if scout.has("framework_perch") and not Perches.valid(game.battlefield,scout.framework_perch):return false
	if scout.framework_perched and not scout.has("framework_perch"):return false
	if int(scout.windup)<=0:return true
	return (scout.get("attack",{}).get("framework_release",{}).get("ability","")=="thornmaw_perch_launch")==scout.framework_perched


func _valid_screen(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if Catalog.get_kind(int(scout.kind)).id!="willow":return not scout.has("framework_screen")
	var state:Variant=scout.get("framework_screen",{})
	if not state is Dictionary or not Screen.valid(state,float(scout.get("max_hp",0))):return false
	return int(scout.windup)<=0 or (scout.get("attack",{}).get("framework_release",{}).get("ability","")=="mantlefern_grasp")== (not state.is_empty())

func _valid_pressure(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	var config:Dictionary=Definitions.shared().species[int(scout.kind)].health_pressure
	if config.is_empty():return not scout.has("framework_pressure")
	var state:Variant=scout.get("framework_pressure")
	if not Pressure.valid(config,state):return false
	if int(scout.windup)>0 and scout.get("attack",{}).get("framework_release",{}).get("ability","")=="cinderbole_threshold_blast":
		return int(state.spent)>0 and int(scout.attack.framework_release.get("threshold",-1))==int(state.spent)
	return true

func _valid_runner(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if Catalog.get_kind(int(scout.kind)).id!="spore_widow":return not scout.has("framework_runner_phase")
	var phase:Variant=scout.get("framework_runner_phase")
	return phase is int and phase>=0 and phase<3 and (int(scout.windup)<=0 or scout.attack.get("framework_release",{}).get("runner_pattern",-1)==phase)


func _valid_chorus(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if Catalog.get_kind(int(scout.kind)).id!="root_choir":return not scout.has("framework_chorus_remaining")
	var remaining:Variant=scout.get("framework_chorus_remaining")
	if not remaining is int or remaining<0 or remaining>2:return false
	if remaining>0:
		var recovery:Variant=scout.get("framework_recovery",0)
		if not recovery is int or recovery<=0 or scout.get("framework_cooldowns",{}).get("root_choir_split_chorus",-1)!=recovery:return false
	if int(scout.windup)<=0:return true
	var capture:Dictionary=scout.attack.get("framework_release",{})
	return capture.get("chain_before",-1)==remaining and (remaining==0 or capture.get("ability","")=="root_choir_split_chorus")

func _valid_lantern(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if int(scout.kind)!=Lantern.KIND:return not scout.has(Lantern.KEY)
	return Lantern.valid(scout.get(Lantern.KEY)) and (not Lantern.concealed(scout) or (int(scout.windup)<=0 and Lantern.point(game,scout).is_finite()))

func _valid_wilt(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if int(scout.kind)!=Wilt.KIND:return not scout.has(Wilt.KEY)
	if not Wilt.copy(scout):return Wilt.nodes(game,game.encounter.framework_sim_slot(slot)).size()<=3
	if not Wilt.valid_copy(game,slot):return false
	var parent:Dictionary=game.encounter.combat_body(game.encounter.framework_game_slot(int(scout[Wilt.KEY].slot)))
	var fraction:float=Definitions.shared().ability("glasscap_volley").manifest.copy_hp_fraction
	return int(scout.max_hp)==maxi(1,roundi(float(parent.max_hp)*fraction)) and game.encounter.hp(slot)<=int(scout.max_hp)


static func ability_at(identity:String,slot:int) -> String:
	if identity=="willow":return "willow_snare" if slot==Enums.Slot.BASIC else "mantlefern_grasp" if slot==Enums.Slot.SPECIAL else ""
	if slot==0:return BASE_ABILITY.get(identity,"")
	if identity=="pallbearer":return "support_desperate_lash" if slot==Enums.Slot.SPECIAL else ""
	if identity=="glasscap":return "glasscap_crossfire" if slot==Enums.Slot.COUNTER else ""
	if identity=="root_choir":return "root_choir_split_chorus" if slot==Enums.Slot.SIGNATURE else "root_choir_charged" if slot==Enums.Slot.SPECIAL else ""
	if slot==Enums.Slot.SPECIAL and identity=="nightbloom":return "nightbloom_second_lob"
	if slot==Enums.Slot.SPECIAL and identity=="lantern_lure":return "lantern_lure_bite"
	if slot==Enums.Slot.SPECIAL and identity=="seamroot":return "seamroot_root_arc"
	if slot==Enums.Slot.SPECIAL and identity=="hollowback":return "hollowback_right_lash"
	if slot==Enums.Slot.SPECIAL and identity=="wasp":return "huskwhorl_shell_ring"
	if slot==Enums.Slot.SPECIAL and identity=="ashen_hart":return "cinderbole_threshold_blast"
	if slot==Enums.Slot.SPECIAL and identity=="colossus":return "colossus_boulder_slam"
	if slot==Enums.Slot.SPECIAL and identity=="thornmaw":return "thornmaw_perch_launch"
	return ""


func _valid_cooldowns(slot:int) -> bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	var cooldowns:Variant=scout.get("framework_cooldowns",{})
	if not cooldowns is Dictionary or cooldowns.size()>Species.ATTACKS:return false
	var identity:String=Catalog.get_kind(int(scout.kind)).id
	for ability in cooldowns:
		if not ability is String or ability.is_empty() or not cooldowns[ability] is int or int(cooldowns[ability])<0:return false
		var known:=false
		for attack in Species.ATTACKS:
			if ability_at(identity,attack)==ability:known=true
		if not known:return false
	return true


## The ordinary roster owns the next beat, not an inferred timer, pose or
## transient native instance. A marked sequence may not be reconstructed
## from an incompatible/absent record or a mismatching committed slot.
func _valid_sequence(slot:int) -> bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	var spec=Definitions.shared().species[int(scout.kind)]
	var sequence:PackedInt32Array=spec.sequence
	if sequence.is_empty():return not scout.has("framework_sequence")
	var step:Variant=scout.get("framework_sequence",null)
	if not step is int or step<0 or step>=sequence.size():return false
	if spec.phase_shell or spec.stationary_followup:
		var recovery:Variant=scout.get("framework_recovery",0)
		if not recovery is int or recovery<0 or (step>0 and recovery<=0):return false
	if step>0:
		var previous=Definitions.shared().ability(spec.kit[sequence[step-1]])
		if previous.cooldown_ms>0 and not scout.get("framework_cooldowns",{}).has(previous.id):return false
		if (spec.phase_shell or spec.stationary_followup) and int(scout.framework_recovery)>int(scout.framework_cooldowns[previous.id]):return false
	return int(scout.windup)<=0 or int(scout.get("attack",{}).get("framework_release",{}).get("attack",-1))==sequence[step]


func capture_sequence(slot:int) -> void:
	if not can_mutate() or sim==null or not actor_alive(slot) or sim.pool.alive[slot]==0 or _tokens[slot]!=actor_token(slot):return
	if sim.species.tables.species_sequence[sim.pool.species[slot]].is_empty():return
	actor(slot).framework_sequence=int(sim.pool.sequence_step[slot])


## The native resource owner settles channeling lazily, on decisions. Preserve
## its raw mana and relative channel timing, not a second accrual formula or
## wall-clock deadline. A suspended or rolled-back interval earns no mana.
func _valid_mana(slot:int,contract:MobContract) -> bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	var cap:float=Definitions.shared().species[int(scout.kind)].traits.mana_pool
	if not scout.has("framework_mana"):
		if cap<=0.0:return true
		# Previously admitted Blightbell commitments predate this record. Its
		# ordinary basic is free and no other slot is admitted: full mana is
		# its only possible historical state. Do not invalidate those saves.
		var identity:String=Catalog.get_kind(int(scout.kind)).id
		var spends:=false
		for attack in Species.ATTACKS:
			var ability:=Definitions.shared().ability(ability_at(identity,attack))
			if ability!=null and ability.mana_cost>0.0:spends=true
		if not spends:return true
		# A fresh mana-bearing kit has not yet entered the native executor.
		return int(scout.windup)<=0 and not scout.has("framework_recovery") and not scout.has("framework_cooldowns")
	var saved:Variant=scout.framework_mana
	if cap<=0.0 or not saved is Dictionary or saved.size()!=7:return false
	var value:Variant=saved.get("value")
	if not (value is int or value is float) or not is_finite(float(value)) or float(value)<0.0 or float(value)>cap:return false
	if not saved.get("channel") is bool:return false
	var longest:=maxi(int(contract.rules.decision_ticks_smart),int(contract.rules.decision_ticks_dim))
	for key in ["elapsed_ticks","decision_ticks","decision_age","hold_ticks","channel_age"]:
		if not saved.get(key) is int or saved[key]<0:return false
	if not saved.channel:return saved.elapsed_ticks==0 and saved.decision_ticks==0 and saved.decision_age==0 and saved.hold_ticks==0 and saved.channel_age==0
	var channel_id:=contract.id("channel")
	return (channel_id>=0 and int(scout.windup)<=0 and saved.elapsed_ticks<=saved.channel_age and saved.elapsed_ticks<=longest
		and saved.channel_age<=MobActions.CHANNEL_OPEN-longest and saved.decision_ticks<=longest and saved.decision_age<=longest
		and saved.decision_ticks+saved.decision_age<=longest
		and saved.hold_ticks==maxi(0,MobClock.from_ms(float(contract.hold_ms[channel_id]))-saved.channel_age))


func capture_mana(slot:int,tick:int) -> void:
	if not can_mutate() or sim==null or not actor_alive(slot) or sim.pool.alive[slot]==0 or _tokens[slot]!=actor_token(slot):return
	var pool:=sim.pool
	if pool.support_strain[slot]>=0 or Wilt.copy(actor(slot)) or sim.species.mana_pool[pool.species[slot]]<=0.0:return
	var channel:=sim.actions.channeling(slot,tick)
	var snapshot:={"value":float(pool.mana[slot]),"channel":channel,"elapsed_ticks":0,"decision_ticks":0,"decision_age":0,"hold_ticks":0,"channel_age":0}
	if channel:
		snapshot.elapsed_ticks=tick-pool.channel_from[slot]
		snapshot.decision_ticks=maxi(0,pool.next_decision[slot]-tick)
		snapshot.decision_age=tick-pool.decided_at[slot]
		snapshot.hold_ticks=maxi(0,pool.hold_until[slot]-tick)
		snapshot.channel_age=tick-pool.behaviour_since[slot]
	actor(slot).framework_mana=snapshot


func capture_native_mana(tick:int) -> void:
	for slot in sim.pool.active:
		capture_mana(slot,tick)


func _adopt(slot:int,token:int) -> bool:
	if not super(slot,token):return false
	sim.pool.screens[slot]=actor(slot).get("framework_screen",{}).duplicate()
	if int(actor(slot).get("framework_dormancy",0))==2:
		sim.pool.dormancy[slot]=2
		sim.pool.wake_until[slot]=sim.clock.tick+1+_ticks_until(int(actor(slot).framework_wake_until),CombatClock.now())
	if actor(slot).has("framework_motion"):
		sim.abilities.restore_motion(slot,actor(slot).framework_motion,sim.clock.tick)
	if not sim.species.tables.species_sequence[sim.pool.species[slot]].is_empty():
		sim.pool.sequence_step[slot]=int(actor(slot).framework_sequence)
	if sim.species.tables.species_phase_shell[sim.pool.species[slot]]!=0:
		sim.pool.shell_open_until[slot]=sim.clock.tick+_ticks_until(int(actor(slot).get("framework_recovery",0)),CombatClock.now())
	if sim.species.tables.species_stationary_followup[sim.pool.species[slot]]!=0 and actor(slot).get("mode","")=="husk_ring" and int(actor(slot).get("windup",0))==0:
		sim.pool.stationary_until[slot]=sim.clock.tick+_ticks_until(int(actor(slot).get("framework_recovery",0)),CombatClock.now())
	var saved:Dictionary=actor(slot).get("framework_mana",{})
	if saved.is_empty():return true
	var pool:=sim.pool
	var tick:=sim.clock.tick
	pool.mana[slot]=float(saved.value)
	if saved.channel:
		# The original channel remains committed for its remaining hold; the
		# next native decision settles the original accrual on the new clock.
		pool.behaviour[slot]=sim.actions.channel_id
		pool.channel_until[slot]=MobActions.CHANNEL_OPEN
		pool.channel_from[slot]=tick-int(saved.elapsed_ticks)
		pool.hold_until[slot]=tick+int(saved.hold_ticks)
		pool.behaviour_since[slot]=tick-int(saved.channel_age)
		pool.hold_start[slot]=pool.behaviour_since[slot]
		pool.next_decision[slot]=tick+int(saved.decision_ticks)
		pool.decided_at[slot]=tick-int(saved.decision_age)
	return true


## The live roster retains only a bounded value snapshot of the committed
## path, receipts and unprocessed segment candidates, scoped to its token.
func _valid_motion(slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if not scout.has("framework_motion"):return not scout.has("framework_motion_committed")
	var state:Variant=scout.framework_motion
	if not state is Dictionary or not scout.get("framework_motion_committed",false) or int(scout.windup)>0:return false
	if not state.has_all(["ability","attack","origin","aim","end","point","stride","radius","brake_ticks","brake_left","damage","contacts","pending","stop_after","source"]):return false
	var identity:String=Catalog.get_kind(int(scout.kind)).id
	if not state.attack is int or ability_at(identity,state.attack)!=state.ability:return false
	var ability=Definitions.shared().ability(state.ability)
	if ability==null or ability.motion_ms<=0:return false
	var trailing:bool=ability.motion_front_depth>0.0
	if state.size()!=(18 if trailing else 15):return false
	if trailing:
		if not state.has_all(["front_depth","trail_slow","trail_cancelled"]) or not state.trail_cancelled is bool:return false
		for key in ["front_depth","trail_slow"]:
			if not (state[key] is int or state[key] is float) or not is_finite(float(state[key])):return false
		if not is_equal_approx(float(state.front_depth),ability.motion_front_depth+MobRelease.CONTACT_PADDING) or not is_equal_approx(float(state.trail_slow),ability.motion_trail_slow):return false
	for key in ["origin","aim","end","point"]:
		if not state[key] is Vector2 or not state[key].is_finite():return false
	if not Motion.valid_path(state.origin,state.aim,state.end,ability.motion_distance):return false
	for key in ["stride","radius","damage"]:
		if not (state[key] is int or state[key] is float) or not is_finite(float(state[key])) or state[key]<0:return false
	var ticks:=MobClock.from_ms(float(ability.motion_ms))
	if not is_equal_approx(float(state.stride),ability.motion_distance/float(ticks)) or not is_equal_approx(float(state.radius),ability.shape.width+MobRelease.CONTACT_PADDING):return false
	if not state.brake_ticks is int or state.brake_ticks<=0 or state.brake_ticks>MobClock.from_ms(12000) or not state.brake_left is int or state.brake_left< -1 or state.brake_left>state.brake_ticks:return false
	if not state.stop_after is bool or not state.contacts is Array or not state.pending is Array or not state.source is Dictionary:return false
	var source:Dictionary=state.source
	if source.get("slot",-2)!=slot or source.get("token",-1)!=game.encounter.spawn_identity(slot) or source.get("epoch",-1)!=game.participation.epoch():return false
	if not source.get("target") is int or not source.get("target_life") is int or not source.get("target_identity") is String:return false
	if state.contacts.size()>4*(ticks+1) or state.pending.size()>4:return false
	var keys:=[]
	for key in state.contacts:
		if not key is int or key<=0 or keys.has(key):return false
		keys.append(key)
	for candidate in state.pending:
		if not candidate is Dictionary or candidate.size()!=2 or not candidate.get("key") is int or not candidate.get("origin") is Vector2:return false
		var key:int=candidate.key
		if key<=0 or keys.has(key) or not candidate.origin.is_finite() or candidate.origin.distance_to(Geometry2D.get_closest_point_to_segment(candidate.origin,state.origin,state.end))>Motion.EPSILON:return false
		keys.append(key)
	if state.brake_left>=0:
		if trailing and not state.trail_cancelled and state.point.distance_to(Geometry2D.get_closest_point_to_segment(state.point,state.origin,state.end))>Motion.EPSILON:return false
		return state.stop_after and state.pending.is_empty()
	return state.point.distance_to(Geometry2D.get_closest_point_to_segment(state.point,state.origin,state.end))<=Motion.EPSILON


func _valid_capture(slot: int) -> bool:
	var scout: Dictionary = game.encounter.combat_body(slot)
	if int(scout.windup)<=0:
		return true
	var plan: Dictionary = scout.get("attack",{})
	var capture: Dictionary = plan.get("framework_release",{})
	var source: Dictionary = plan.get(Attacks.SCOUT_COMMIT,{})
	if (int(source.get("slot",-2))!=slot
		or int(source.get("token",-1))!=game.encounter.spawn_identity(slot) or int(source.get("epoch",-1))!=game.participation.epoch()):
		return false
	var identity: String=Catalog.get_kind(int(scout.kind)).id
	if identity=="graft_thief" and plan.get("mode","")=="trophy_grab":
		# The exact drop identity and host commitment remain authoritative
		# even if another player has picked up that drop before release.
		return (not str(plan.get("drop_id","")).is_empty() and plan.get("drop_id")==scout.get("drop_target")
			and plan.get("from") is Vector3 and plan.from.is_finite() and plan.get("to") is Vector3 and plan.to.is_finite())
	var allowed:=ability_at(identity,int(capture.get("attack",-1)))
	if (allowed.is_empty() or capture.get("ability","")!=allowed
		or not capture.get("points") is PackedVector2Array):
		return false
	var points: PackedVector2Array = capture.points
	var expected_slots:=1 if allowed in ["colossus_boulder_slam","spore_widow_web"] else points.size() if identity in ["orchid","nightbloom"] else 0
	if not capture.get("hazard_slots",points.size()) is int or int(capture.get("hazard_slots",points.size()))!=expected_slots:
		return false
	for key in ["origin","aim","landing"]:
		if not capture.get(key) is Vector2 or not capture[key].is_finite():
			return false
	if allowed=="pallbearer_tether":
		var record:Variant=capture.get("revival")
		var spec=Definitions.shared().ability(allowed)
		if not Grave.Rite.valid(record,capture.origin,float(scout.max_hp),spec.revival):return false
		var projected:Dictionary=record.duplicate()
		projected.point=Grave.v3(record.point);projected.origin=Grave.v3(record.origin)
		return record.slot!=slot and record.slot<game.encounter.scout_count() and capture.landing==capture.origin and capture.aim==record.point and points.size()==1 and points[0]==capture.origin and plan.get("revival")==projected and plan.get("corpse")=={"token":record.token,"point":projected.point} and plan.get("to")==projected.point and plan.get("from")==projected.origin and plan.get("role")=="corpse_tether" and plan.get("mode")=="chant" and plan.get("cue")==spec.cue
	if allowed=="support_desperate_lash":
		var spec=Definitions.shared().ability(allowed)
		var circle:Dictionary=capture.get("circle",{})
		return points.size()==1 and points[0]==capture.origin and capture.landing==capture.origin and circle.get("center")==capture.origin and is_equal_approx(float(circle.get("radius",0)),spec.shape.radius) and plan.get("role")=="desperate" and plan.get("mode")=="desperate" and plan.get("from")==Grave.v3(capture.origin) and plan.get("to")==plan.from and is_equal_approx(float(plan.get("radius",0)),spec.shape.radius)
	if allowed=="broodmother_hatch":
		var hatch:Variant=capture.get("hatch")
		var spec=Definitions.shared().ability(allowed)
		return hatch is PackedVector2Array and hatch.size()==1 and Brood.Hatch.valid_site(capture.origin,hatch[0]) and capture.landing==capture.origin and points.size()==1 and points[0]==capture.origin and plan.get("hatch")==[Vector3(hatch[0].x,0,hatch[0].y)] and plan.get("mode")=="brood" and plan.get("role")=="brood" and plan.get("cue")==spec.cue
	if identity=="glasscap":
		var spec=Definitions.shared().ability(allowed)
		var mode:String=spec.manifest.get("mode","")
		var record:Variant=capture.get("manifest")
		if not Manifest.valid(record,mode,capture.origin):return false
		var nodes:Array=record.swaps.duplicate()
		var sim_slot:int=game.encounter.framework_sim_slot(slot)
		if record.swaps.any(func(node):return int(node.slot)==sim_slot):return false
		for edge in record.links:
			nodes.append(edge.a);nodes.append(edge.b)
		for node in nodes:
			var world_slot:int=game.encounter.framework_game_slot(int(node.slot))
			if world_slot>=game.encounter.scout_count() or (node.slot==sim_slot and node.token!=game.encounter.spawn_identity(slot)):return false
			if node.slot!=sim_slot and game.encounter.alive(world_slot,node.token) and not Wilt.belongs(game.encounter.combat_body(world_slot),sim_slot,game.encounter.spawn_identity(slot)):return false
		if mode=="link":
			return capture.landing==capture.origin and points.is_empty() and plan.get("manifest_links")==record.links and plan.get("mode")=="wilt_link" and plan.get("role")=="wilt_link" and plan.get("cue")==spec.cue and is_equal_approx(float(plan.get("width",0)),spec.shape.width)
		var sites:Array=plan.get("manifest_sites",[])
		if sites.size()!=record.sites.size() or plan.get("mode")!="volley" or plan.get("cue")!=spec.cue or not is_equal_approx(float(plan.get("radius",0)),spec.shape.spot_radius):return false
		for i in sites.size():
			if sites[i]!=Wilt.v3(record.sites[i]):return false
	if allowed=="spore_widow_web":
		var spec:=Definitions.shared().ability(allowed)
		var pattern:Variant=capture.get("runner_pattern")
		var path:Array=plan.get("runner_points",[])
		if not pattern is int or capture.landing!=capture.origin or not Runner.valid_path(points,capture.origin,capture.aim,pattern,float(spec.runner.length),game.encounter.framework_sim_slot(slot)%2==1) or path.size()!=points.size() or plan.get("role")!="runner_path" or plan.get("mode")!="runner" or plan.get("runner_pattern")!=pattern or not is_equal_approx(float(plan.get("width",0)),spec.shape.width):return false
		for i in points.size():
			if path[i]!=Vector3(points[i].x,0,points[i].y):return false
		return plan.get("from")==path[0] and plan.get("to")==path[-1]
	if allowed in ["rootbound_sweep","gallhorn_charge"]:
		var spec=Definitions.shared().ability(allowed)
		var motion_value:Variant=capture.get("motion")
		if not motion_value is Dictionary:return false
		var motion:Dictionary=motion_value
		var front:bool=spec.motion_front_depth>0.0
		if front and (not is_equal_approx(float(motion.get("front_depth",0)),spec.motion_front_depth+MobRelease.CONTACT_PADDING) or not is_equal_approx(float(motion.get("trail_slow",0)),spec.motion_trail_slow) or not is_equal_approx(float(plan.get("front_depth",0)),spec.motion_front_depth+MobRelease.CONTACT_PADDING)):return false
		if not front and (motion.has("front_depth") or motion.has("trail_slow") or plan.has("front_depth")):return false
		return (points.is_empty() and Motion.valid_path(capture.origin,capture.aim,capture.landing,spec.motion_distance)
			and is_equal_approx(float(motion.get("distance",0)),spec.motion_distance) and motion.get("duration_ms") == spec.motion_ms
			and is_equal_approx(float(motion.get("radius",0)),spec.shape.width+MobRelease.CONTACT_PADDING)
			and motion.get("target_identity") is String
			and plan.get("role")==("mould_rush" if front else "charge") and plan.get("mode")==("mould_rush" if front else "bramble_roll") and plan.get("cue")==spec.cue
			and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y) and plan.get("to")==Vector3(capture.landing.x,0,capture.landing.y)
			and is_equal_approx(float(plan.get("width",0)),spec.shape.width) and is_equal_approx(float(plan.get("radius",0)),spec.shape.radius))
	if allowed=="lantern_lure_pull":
		var pull:Dictionary=capture.get("pull",{})
		return (points.is_empty() and pull.get("center") is Vector2 and pull.center==capture.aim
			and pull.get("anchor") is Vector2 and pull.anchor==capture.origin
			and float(pull.get("radius",0))>0.0 and plan.get("role","")=="lure"
			and is_equal_approx(float(pull.radius),float(plan.radius))
			and plan.get("to")==Vector3(pull.center.x,0,pull.center.y)
			and plan.get("anchor")==Vector3(pull.anchor.x,0,pull.anchor.y))
	if allowed=="thornmaw_perch_launch":
		var spec=Definitions.shared().ability(allowed)
		var circle:Dictionary=capture.get("circle",{})
		var perch:Dictionary=scout.get("framework_perch",{})
		var reach:float=spec.reach+(Pool.REACH_BONUS if int(scout.get("mutations",0))&Catalog.REACH else 0.0)
		return (scout.get("framework_perched",false) and perch.get("anchor")==Perches.v3(capture.origin)
			and capture.aim==capture.landing and Motion.valid_path(capture.origin,capture.aim,capture.landing,reach)
			and points.size()==1 and points[0]==capture.landing and circle.get("center")==capture.landing and is_equal_approx(float(circle.get("radius",0)),spec.shape.radius)
			and plan.get("role")=="pounce" and plan.get("mode")=="perch_spring" and plan.get("cue")==spec.cue and is_equal_approx(float(plan.get("radius",0)),spec.shape.radius)
			and plan.get("from")==Perches.v3(capture.origin) and plan.get("to")==Perches.v3(capture.landing))
	if allowed=="seamroot_burrow":
		var circle: Dictionary=capture.get("circle",{})
		return (points.size()==1 and points[0]==capture.landing and circle.get("center")==capture.landing
			and circle.get("radius",0) is float and float(circle.radius)>0.0
			and plan.get("role","")=="burrow" and plan.get("mode","")=="burrow"
			and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y)
			and plan.get("to")==Vector3(capture.landing.x,0,capture.landing.y)
			and is_equal_approx(float(circle.radius),float(plan.radius)))
	if allowed in ["wasp_skirmish","stalkling_lunge"]:
		var circle:Dictionary=capture.get("circle",{})
		var shape=preload("res://mob_sim/definitions/definition_loader.gd").shared().ability(allowed).shape
		return (points.size()==1 and points[0]==capture.landing and circle.get("center")==capture.landing
			and capture.landing.distance_to(capture.aim)<=.05
			and is_equal_approx(float(circle.get("radius",0)),shape.radius) and is_equal_approx(float(plan.get("radius",0)),shape.radius)
			and plan.get("role","")=="pounce" and plan.get("mode","")==("husk_drop" if allowed=="wasp_skirmish" else "pounce")
			and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y) and plan.get("to")==Vector3(capture.landing.x,0,capture.landing.y))
	if allowed=="cinderbole_threshold_blast":
		var circle:Dictionary=capture.get("circle",{})
		var spec:=Definitions.shared().ability(allowed)
		return points.size()==1 and points[0]==capture.origin and capture.landing==capture.origin and Vector2(capture.aim).is_equal_approx(Vector2(capture.origin)+Vector2.RIGHT) and circle.get("center")==capture.origin and is_equal_approx(float(circle.get("radius",0)),spec.shape.radius) and plan.get("role")=="stomp" and plan.get("mode")=="threshold_blast" and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y) and plan.get("to")==plan.from and is_equal_approx(float(plan.get("radius",0)),spec.shape.radius)
	if allowed=="colossus_boulder_slam":
		var circle:Dictionary=capture.get("circle",{})
		var ability=Definitions.shared().ability(allowed)
		var authored=ability.effects[1]
		var wave:Dictionary=capture.get("wave",{})
		var reach:float=ability.reach+(Pool.REACH_BONUS if int(scout.get("mutations",0))&Catalog.REACH else 0.0)
		return (points.size()==1 and points[0]==capture.aim and circle.get("center")==capture.aim
			and wave.size()==3 and is_equal_approx(float(wave.get("outer",0)),float(authored.radius)) and wave.get("duration")==authored.duration_ms and is_equal_approx(float(wave.get("scale",0)),float(authored.scale)) and is_equal_approx(float(plan.get("outer_radius",0)),float(authored.radius))
			and capture.landing==capture.origin and capture.origin.distance_to(capture.aim)<=reach+.001
			and is_equal_approx(float(circle.get("radius",0)),ability.shape.radius) and is_equal_approx(float(plan.get("radius",0)),ability.shape.radius)
			and plan.get("mode","")=="stomp" and plan.get("role","")=="slam" and plan.get("cue","")==ability.cue
			and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y)
			and plan.get("to")==Vector3(capture.aim.x,0,capture.aim.y) and plan.get("face")==plan.to)
	if identity=="root_choir":
		var sector: Dictionary=capture.get("sector",{})
		var ability=Definitions.shared().ability(allowed)
		var shape=ability.shape
		var forward:Vector2=(capture.aim-capture.origin).normalized()
		var relay_value:Variant=capture.get("relay")
		if not relay_value is Dictionary or not SonicRelay.valid(relay_value,capture.origin,capture.aim,float(shape.radius),float(ability.relay.extension)):return false
		var relay:Dictionary=relay_value
		if not relay.is_empty():
			if relay.slot>=game.encounter.scout_count() or relay.slot==slot or (relay.mode=="bend" and (allowed!="root_choir_split_chorus" or int(capture.get("chain_before",0))<=0)):return false
			var leg:Dictionary=plan.get("relay_path",{})
			var point:=Vector3(relay.point.x,0,relay.point.y)
			if leg.get("point")!=point or leg.get("face")!=point+Vector3(relay.facing.x,0,relay.facing.y)*float(ability.relay.extension) or not is_equal_approx(float(leg.get("radius",0)),float(ability.relay.extension)) or not is_equal_approx(float(leg.get("span",0)),float(shape.span)):return false
		elif plan.has("relay_path"):return false
		var mode:="choir_chain" if allowed=="root_choir_split_chorus" else "choir_charged" if allowed=="root_choir_charged" else "choir"
		return (points.is_empty() and not forward.is_zero_approx() and sector.get("from")==capture.origin
			and sector.get("facing") is Vector2 and sector.facing.is_equal_approx(forward)
			and is_equal_approx(float(sector.get("radius",0)),float(shape.radius)) and is_equal_approx(float(sector.get("span",0)),float(shape.span))
			and plan.get("role","")=="enemy_sweep" and plan.get("mode","")==mode
			and plan.get("from")==Vector3(capture.origin.x,0,capture.origin.y) and plan.get("to")==plan.from
			and plan.get("face")==Vector3(capture.aim.x,0,capture.aim.y)
			and is_equal_approx(float(plan.get("radius",0)),float(shape.radius)) and is_equal_approx(float(plan.get("span",0)),float(shape.span)))
	if allowed=="mantlefern_grasp":
		var circle:Dictionary=capture.get("circle",{})
		var shape=Definitions.shared().ability(allowed).shape
		return points.size()==1 and points[0]==capture.origin and circle.get("center")==capture.origin and is_equal_approx(float(circle.get("radius",0)),float(shape.radius)) and plan.get("mode")=="mantle_grasp" and plan.get("to")==Vector3(capture.origin.x,0,capture.origin.y) and is_equal_approx(float(plan.get("radius",0)),float(shape.radius))
	if allowed=="willow_snare":
		var sector:Dictionary=capture.get("sector",{})
		var shape=Definitions.shared().ability(allowed).shape
		var direction:Vector2=(capture.aim-capture.origin).normalized()
		return points.is_empty() and not direction.is_zero_approx() and sector.get("from")==capture.origin and sector.get("facing")==direction and is_equal_approx(float(sector.get("radius",0)),float(shape.radius)) and is_equal_approx(float(sector.get("span",0)),float(shape.span)) and plan.get("mode")=="mantle_plant" and plan.get("face")==Vector3(capture.aim.x,0,capture.aim.y) and plan.get("to")==Vector3(capture.origin.x,0,capture.origin.y)
	if identity in ["graft_thief","colossus","thornmaw","ashen_hart","hollowback"] or allowed in ["lantern_lure_bite","seamroot_root_arc"]:
		var sector: Dictionary=capture.get("sector",{})
		return (points.is_empty() and sector.get("from") is Vector2 and sector.from==capture.origin
			and sector.get("facing") is Vector2 and sector.facing.is_finite() and is_equal_approx(sector.facing.length(),1.0)
			and float(sector.get("radius",0))>0.0 and float(sector.get("span",0))>0.0 and float(sector.span)<=TAU
			and plan.get("role","")=="enemy_sweep" and is_equal_approx(float(sector.radius),float(plan.radius))
			and is_equal_approx(float(sector.span),float(plan.span)))
	var patches: Array = plan.get("patches",[])
	if points.is_empty() or points.size()>(8 if allowed=="huskwhorl_shell_ring" else 3) or points.size()!=patches.size():
		return false
	if allowed=="huskwhorl_shell_ring":
		var shape=preload("res://mob_sim/definitions/definition_loader.gd").shared().ability(allowed).shape
		var forward:Vector2=(capture.aim-capture.origin).normalized()
		if forward.is_zero_approx() and allowed=="huskwhorl_shell_ring":forward=Vector2.RIGHT
		var mode:="husk_ring" if allowed=="huskwhorl_shell_ring" else "runner"
		if points.size()!=shape.offsets.size() or plan.get("mode","")!=mode or forward.is_zero_approx() or not is_equal_approx(float(plan.get("radius",0.0)),shape.spot_radius):
			return false
		if mode=="husk_ring" and (not Vector2(capture.aim).is_equal_approx(Vector2(capture.origin)+Vector2.RIGHT) or plan.get("role","")!="shell_ring" or plan.get("from")!=Vector3(capture.origin.x,0,capture.origin.y) or plan.get("to")!=plan.from):return false
		var midpoint:Vector2=capture.origin.lerp(capture.aim,shape.along)
		var side:=Vector2(-forward.y,forward.x)*(-1.0 if game.encounter.framework_sim_slot(slot)%2==1 else 1.0)
		for index in points.size():
			var offset:Vector2=shape.offsets[index]
			if not points[index].is_equal_approx(midpoint+side*offset.x+forward*offset.y):return false
	if identity=="nightbloom":
		var ability=preload("res://mob_sim/definitions/definition_loader.gd").shared().ability(allowed)
		if (points.size()!=1 or not points[0].is_equal_approx(capture.aim) or plan.get("mode","")!="volley"
			or plan.get("role","")!="volley" or plan.get("cue","")!=ability.cue
			or not is_equal_approx(float(plan.get("radius",0)),ability.shape.spot_radius)
			or not is_equal_approx(float(plan.get("spot_radius",0)),ability.shape.spot_radius)
			or plan.get("from")!=Vector3(capture.origin.x,0,capture.origin.y) or plan.get("to")!=Vector3(capture.aim.x,0,capture.aim.y)):
			return false
	if identity=="glasscap" and (points.size()!=1 or not points[0].is_equal_approx(capture.aim)):
		return false
	for i in points.size():
		if not points[i].is_finite() or not patches[i] is Vector3 or not patches[i].is_equal_approx(Vector3(points[i].x,0,points[i].y)):
			return false
	return true


func _mirror_slot(slot:int,next:int,now:int) -> void:
	super(slot,next,now)
	if not actor_alive(slot) or sim.pool.alive[slot]==0:return
	# The common bridge supplies the historical floor-three elite signature.
	# A redesigned elite has the same legal kit as a regular redesign.
	if slot==leader_slot:sim.pool.mutations[slot]&=~UNLOCKS
	var scout:Dictionary=actor(slot)
	if scout.has("framework_pressure"):sim.pool.pressure[slot]=scout.framework_pressure.duplicate()
	if scout.has("framework_runner_phase"):sim.pool.runner_phase[slot]=int(scout.framework_runner_phase)
	if scout.has("framework_chorus_remaining"):sim.pool.chorus_remaining[slot]=int(scout.framework_chorus_remaining)
	sim.pool.concealment[slot]=int(Lantern.concealed(scout) or Wilt.copy(scout))
	sim.pool.copy_parent[slot]=int(scout[Wilt.KEY].slot) if Wilt.copy(scout) else -1
	sim.pool.screens[slot]=scout.get("framework_screen",{}).duplicate()
	var cooldowns:Dictionary=scout.get("framework_cooldowns",{})
	if cooldowns.is_empty():return
	var identity:String=Catalog.get_kind(int(scout.kind)).id
	for attack in Species.ATTACKS:
		var deadline:int=int(cooldowns.get(ability_at(identity,attack),0))
		if deadline>now:
			var index:=slot*sim.pool.attacks+attack
			sim.pool.cooldown_until[index]=maxi(sim.pool.cooldown_until[index],next+_ticks_until(deadline,now))


func invalidate() -> void:
	# Rollback can happen inside a resolved combat callback. Do not free an
	# adapter that is currently on the stack; prevent further host writes.
	_invalidated = true


func can_mutate() -> bool:
	return not _invalidated and game.multiplayer.is_server() and game.participation.active() \
		and _field == game.battlefield and _epoch == game.participation.epoch() and not game.persistence_session.is_blocked()


func persist_locked_releases() -> bool:
	return true


func allows_host_release(slot: int, scout: Dictionary) -> bool:
	return (marked(scout) and Catalog.get_kind(int(scout.kind)).id=="graft_thief"
		and scout.get("attack",{}).get("mode","")=="trophy_grab" and _valid_capture(game_slot(slot)))


func drives_elite() -> bool:
	return super() and owns(-1) and marked(game.encounter.leader_tactics())


func actor_alive(slot: int) -> bool:
	var world_slot:=game_slot(slot)
	return owns(world_slot) and marked(game.encounter.combat_body(world_slot)) and super(slot)


func _unlocks(_kind: int, _floor_number: int, _evidence: int) -> int:
	# This checkpoint admits base attacks only, not the legacy learned moves.
	return 0

func _speed(scout:Dictionary,now:int)->float:
	var speed:=super(scout,now)
	return speed*Frost.motion_scale(game.tactics.memory,now) if scout.get("gate_elite",false) else speed

func _write_back() -> void:
	super()
	if not drives_elite():return
	var body:Dictionary=game.encounter.leader_tactics()
	game.tactics.position=body.pos
	game.tactics.ready_at=int(body.ready)
	game.tactics.engaged=bool(body.engaged)


func _host_turn(slot: int, delta: float, now: int) -> bool:
	# Trophy custody and escape are existing host-owned actions; this is the
	# same handler port used by the Arena, not an alternate reward system.
	if not actor_alive(slot):return false
	if Lantern.active(actor(slot)):return Lantern.tick(game,slot,now)
	if int(actor(slot).kind)==Wilt.KIND:return Wilt.copy(actor(slot))
	if int(actor(slot).kind)!=Thief.KIND:return false
	var scout:Dictionary=actor(slot)
	if scout.get("stolen",[]).is_empty():return super(slot,delta,now)
	# A captured rake remains committed even if the opponent leaves the
	# corridor. Only the shared executor may release its locked attack.
	if int(scout.windup)>0:return false
	# Ordinary flee starts immediately after a trophy grab as before. A
	# completed defensive rake, however, has its own real recovery opening.
	if scout.get("mode","")=="skirmish" and now<int(scout.get("framework_recovery",0)):return true
	if now<int(scout.rooted_until) or now<int(scout.stagger_until):return super(slot,delta,now)
	if Thief.cut_off(game,scout):
		# No reset/retarget or attack request is manufactured here. Give the
		# normal scripted brain its legal rake once overall recovery ends.
		return now<int(scout.ready)
	return super(slot,delta,now)


func _admit_movement(slot:int,from:Vector3,to:Vector3) -> Vector3:
	# Only Thief.tick may move a carrying actor; while that owner yields a
	# blocked route to the legal strike controller, no chase/approach motion
	# can invalidate the existing waypoint, tunnel or recovery promise.
	if actor_alive(slot) and int(actor(slot).kind)==Thief.KIND and not actor(slot).get("stolen",[]).is_empty():return from
	if actor_alive(slot) and Lantern.concealed(actor(slot)):return from
	if actor_alive(slot) and Wilt.copy(actor(slot)):return from
	if actor_alive(slot) and actor(slot).has("framework_pressure") and game.is_practice_world() and not game.session.settings.movement:return from
	if _huskwhorl_flier(slot):
		# Native motion supplies the candidate, never permission to cross a
		# wall. Preserve real host movement restrictions in this preview.
		var scout:Dictionary=actor(slot)
		var now:=CombatClock.now()
		if (game.is_practice_world() and not game.session.settings.movement) or now<int(scout.rooted_until) or Frost.rooted(scout,now):return from
		if int(scout.get("framework_sequence",0))==1 or (scout.get("mode","")=="husk_ring" and now<int(scout.get("framework_recovery",0))):return from
		return to if huskwhorl_air_clear(slot,from,to) else from
	return super(slot,from,to)

func _after_movement(slot:int,from:Vector3,to:Vector3)->void:
	if not can_mutate() or not actor_alive(slot):return
	var scout:Dictionary=actor(slot)
	if not scout.has("framework_pressure"):return
	if (game.is_practice_world() and (not game.session.settings.movement or not game.session.settings.attacks)) or sim.locomotion.is_holding(slot) or sim.locomotion.commands[slot*sim.locomotion.STRIDE+sim.locomotion.AT_SPEED]<=0.0:return
	var now:=CombatClock.now()
	if int(scout.windup)>0 or now<int(scout.ready) or int(scout.framework_pressure.spent)<int(scout.framework_pressure.reached):return
	var config:Dictionary=Definitions.shared().species[int(scout.kind)].health_pressure
	var step:=Pressure.advance(Vector2(from.x,from.z),Vector2(to.x,to.z),float(scout.framework_pressure.distance),float(config.spacing))
	scout.framework_pressure.distance=step.distance
	var source:={"slot":game_slot(slot),"token":actor_token(slot),"epoch":game.participation.epoch(),"target":0,"target_life":0}
	for point in step.points:
		var world:=Vector3(point.x,0,point.y)
		if not game.battlefield.occupied(world,float(config.radius)):
			var serial:int=game.enemy_hazard_serial
			game.Bosses.hazard(game,world,float(config.radius),now,int(config.duration_ms),"ember",int(config.delay_ms),1.0,"",source,float(config.damage_scale))
			if game.enemy_hazard_serial!=serial:
				game.Journal.event("combat","cinderbole_ember_step",{"actor":actor_token(slot),"floor":game.participation.floor(),"hazard":game.enemy_hazard_serial})


func _huskwhorl_flier(slot:int) -> bool:
	if sim==null or not actor_alive(slot):return false
	var scout:Dictionary=actor(slot)
	var kind:int=scout.kind
	return marked(scout) and Catalog.get_kind(kind).id=="wasp" and sim.species.layer[kind]!=0


## Same tall-cover/arena geometry as the shared native air layer, queried
## continuously at the actual body clearance instead of the approximate grid.
## Water and explicitly low rubble do not obstruct air. Authored tall Nest
## ribs are already represented by the floor's solid projectile cover.
func huskwhorl_air_clear(slot:int,from:Vector3,to:Vector3) -> bool:
	if not _huskwhorl_flier(slot) or not from.is_finite() or not to.is_finite():return false
	var clearance:=maxf(game.Battlefield.CLEARANCE,sim.species.hit_radius[int(actor(slot).kind)])
	return game.battlefield.projectile_clear(from,to,clearance)


## Air travel never makes an inaccessible or wet landing legal. The actual
## ground certificate must be valid both when the drop locks and releases.
func huskwhorl_landing_clear(slot:int,from:Vector3,to:Vector3) -> bool:
	return huskwhorl_air_clear(slot,from,to) and game.battlefield.can_spawn(to)
