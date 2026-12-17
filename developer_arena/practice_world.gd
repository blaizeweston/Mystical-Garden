extends "res://game.gd"
## Ordinary combat in a local, unsaved world. Garden state is never borrowed.
const Developer = preload("res://developer_mode.gd")
var session: CanvasLayer
var workbench: Control
const BuildPlan = preload("res://developer_arena/build_plan.gd")
const PracticeEncounter = preload("res://developer_arena/practice_encounter.gd")
var practice_targets := false
var encounter_selection := {}
var replay_effect := false
var next_effect := 0
var round_elapsed_ms := 0.0

class MemoryGarden extends Progress:
	func load_garden(_recover := true) -> Error: return OK
	func save_garden() -> Error: return ERR_UNAUTHORIZED

class MemoryCharacter extends Character:
	func load_profile(_recover := true) -> Error: return OK
	func save_profile() -> Error: return ERR_UNAUTHORIZED

class PracticeAccess extends GuardedTitleSession:
	func can_write() -> bool: return false

func is_practice_world() -> bool:
	return Developer.authorized_build() and is_instance_valid(session) and session.authorized(self) and Developer.is_solo(self)

func _ready() -> void:
	if not is_practice_world():
		process_mode = Node.PROCESS_MODE_DISABLED
		queue_free()
		return
	developer_tuning = session.garden.developer_tuning
	progress = MemoryGarden.new()
	local_character = MemoryCharacter.new()
	local_character.identity=session.practice_identity
	guest_character = MemoryCharacter.new()
	progress.path = ""
	local_character.path = ""
	guest_character.path = ""
	local_character.data = session.garden.local_character.data.duplicate(true)
	encounter = PracticeEncounter.Targets.new()
	persistence_session = PracticeAccess.new()
	settings_path = session.garden.settings_path
	super()
	developer_tuning.sync_scene(self)
	ui.configure_arena_menu(false)
	_initialize_round()
	var overlay := CanvasLayer.new()
	overlay.layer = 10
	add_child(overlay)
	workbench = load("res://developer_arena/workbench.gd").new()
	workbench.world = self
	overlay.add_child(workbench)
	ui.get_node("%MenuButton").hide()
	ui.get_node("Surface/Prompts").hide()
	var open_button:=Button.new()
	open_button.text="Workbench"
	open_button.theme=ui.get_node("Surface").theme
	overlay.add_child(open_button)
	open_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	open_button.offset_left=-132
	open_button.offset_right=-14
	open_button.offset_top=12
	open_button.offset_bottom=48
	open_button.pressed.connect(workbench.toggle)

func _initialize_round() -> void:
	if not is_practice_world(): return
	var actor: Dictionary = players[HOST]
	participation.leave(HOST)
	participation.reset_run()
	participation.enter(HOST)
	for step in range(1,session.encounter_depth):
		participation.advance(participation.epoch(),ROUTE_ROOMS)
		participation.begin_floor(0)
	boss_floors[str(participation.floor())] = -1
	reset_encounter(session.terrain_seed)
	encounter.clear_scouts()
	encounter.set_hp(-1,0)
	actor.pos = Vector3.ZERO if session.terrain_seed==0 else battlefield.entry
	actor.still_point = actor.pos
	var first_round: bool=session.build.is_empty()
	if first_round: session.build=BuildPlan.initial(actor)
	var plan:=BuildPlan.plan(self,session.build)
	if not plan.error.is_empty() or not plan.removed.is_empty():
		session.close()
		return
	plan.profile.name=actor.character.name
	plan.profile.appearance=actor.character.appearance.duplicate(true)
	local_character.data=plan.profile
	actor.character=local_character.data
	restore_class_loadout(actor)
	actor.weapon=actor.prepared
	actor.secondary=actor.prepared_secondary
	actor.catalyst=actor.prepared_catalyst
	actor[AffinityCards.STATE]=plan.cards
	actor[BuildPlan.Grafts.STATE]=plan.grafts
	actor[PlayerVitals.STATE]=actor[PlayerVitals.STATE].with_native_max_hp(Life.native_maximum(self,actor)).refilled()
	status = "Developer Testing Arena"
	# Normal ability admission requires an active encounter. Begin with a
	# stationary, inexhaustible target; subsequent resets honor the saved setup.
	if first_round:
		var reason:=spawn_selection("Target",0,1,"Single",true)
		if not reason.is_empty(): status=reason
	reset_statistics()

func _input(event: InputEvent) -> void:
	if workbench != null and (Developer.workbench_input(event) or event.is_action_pressed("session_menu")):
		workbench.toggle()
		get_viewport().set_input_as_handled()
	elif is_instance_valid(workbench) and not workbench.opened and preload("res://ability_aim.gd").release_event(self,event):
		get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if is_instance_valid(workbench) and not workbench.opened:
		super(event)

func _physics_process(delta: float) -> void:
	if is_practice_world() and is_instance_valid(workbench) and not workbench.opened:
		round_elapsed_ms+=delta*1000.0
		if session.settings.no_cooldowns: reset_abilities()
		if replay_effect and Time.get_ticks_msec()>=next_effect:
			preview_effect()
		super(delta)

func _handle_ui_request(_command: String, _data: Dictionary) -> void:
	pass

func _act(id: int, strike: bool) -> void:
	if strike and is_practice_world(): super(id,true)

func garden_action(id: int, action: String) -> void:
	if not is_practice_world() or id!=HOST: return
	var actor: Dictionary=players[HOST]
	if session.settings.no_cooldowns and CombatClock.now()<maxi(int(actor.get("cast_until",0)),int(actor.get("core_cast_until",0))): return
	if action in ["class_skill","class_skill_two"]:
		action=preload("res://ability_aim.gd").request_native(self,actor,0 if action=="class_skill" else 1)
	if action.begins_with("class_cast:") or action.begins_with("core_cast:") or action.begins_with("card_cast:"):
		super(id,action)

func finish_combat(_id: int, _position: Vector3) -> void:
	encounter_rewarded = true

func _queue_monster_reward(_spawn_token: String, _kind: int, _mask: int, _position: Vector3, _leader: bool, _summoned := false, _brood_trophy := false) -> bool:
	return is_practice_world()

func return_to_main_menu(_message: String = "") -> void:
	if is_practice_world(): session.close()

func spawn_selection(type: String, kind: int, count: int, formation: String, endless: bool) -> String:
	var reason := PracticeEncounter.place(self,type,kind,count,formation,endless)
	if reason.is_empty():
		encounter_selection={"type":type,"kind":kind,"count":count,"formation":formation,"endless":endless,"origin":players[HOST].pos,"facing":players[HOST].facing}
	return reason

func clear_enemies() -> void:
	if not is_practice_world(): return
	encounter_selection.clear()
	if preload("res://matriarch_moves.gd").modern(self):
		enemy_hazards.clear();preload("res://matriarch_fight.gd").refresh_rows(self,false)
	if preload("res://drowned_moves.gd").modern(self):
		battlefield=Battlefield.new();battlefield.configure(participation.route(),participation.depth(),participation.seed())
		if battlefield.occupied(players[HOST].pos,.40):players[HOST].pos=battlefield.entry
	encounter.begin_floor(0)
	tactics.begin_boss(-1)
	tactics.stop_attack()
	enemy_hazards.clear()

func capture_round(mode: String) -> Dictionary:
	if not is_practice_world(): return {}
	var saved := {"selection":encounter_selection.duplicate(),"mode":mode}
	if mode=="effects":
		saved.boss_discovered=preload("res://boss_discovery.gd").revealed(self)
		if preload("res://orchard_moves.gd").modern(self):
			saved.orchard={"phase":tactics.boss_phase,"moves":tactics.boss_moves,"start":tactics.memory.get("orchard_phase_start",0),"middle":tactics.memory.get("orchard_middle_slam",false)}
		if preload("res://bloom_moves.gd").modern(self):
			saved.bloom={"phase":tactics.boss_phase,"moves":tactics.boss_moves,"beat":tactics.memory.bloom_beat,"cursor":tactics.memory.bloom_cursor,"middle":tactics.memory.bloom_middle_casts,"cycles":tactics.memory.get("bloom_cycles",0)}
		if preload("res://matriarch_moves.gd").modern(self):
			saved.matriarch={"phase":tactics.boss_phase,"moves":tactics.boss_moves,"cursor":tactics.memory.nursery_cursor,"bed":tactics.memory.nursery_bed_cursor,"middle":tactics.memory.nursery_middle_casts}
		if preload("res://drowned_moves.gd").modern(self):
			saved.drowned={"phase":tactics.boss_phase,"moves":tactics.boss_moves,"lobe":tactics.memory.drowned_lobe,"cursor":tactics.memory.drowned_cursor,"hatch":tactics.memory.drowned_hatch_cursor,"intercept":tactics.memory.get("last_intercept",false)}
		saved.statistics=expedition_statistics.savepoint()
		saved.elapsed=round_elapsed_ms
		saved.roster=[]
		for slot in range(-1,encounter.scout_count()):
			var data: Dictionary=encounter.combat_body(slot)
			saved.roster.append({"hp":encounter.hp(slot),"pos":enemy_position(slot),"kind":data.get("kind",enemy_kind),"route":data.get("route",0),
				"temporary_manifest":data.has("framework_copy"),"brood":data.get("framework_brood",{}).duplicate(true),"summons":data.get("summons",0),
				"pollen_strain":data.get("framework_support_strain",-1),
				"mould_dormancy":data.get("framework_dormancy",-1),"mould_wake_remaining":maxi(0,int(data.get("framework_wake_until",0))-CombatClock.now()),
				"wicker_perched":data.get("framework_perched",false),"wicker_perch":data.get("framework_perch",{}).duplicate(true),
				"mutations":data.get("mutations",0),"growth":data.get("growth",0),"summoned":data.get("summoned",false),"max_hp":data.get("max_hp",0),"orchard_wall":data.get("orchard_wall",{}).duplicate(true),
				"bloom_guardian":data.get("bloom_guardian",{}).duplicate(true),"bloom_regrow_remaining":maxi(0,int(data.get("bloom_guardian",{}).get("regrow_at",0))-CombatClock.now()),
				"matriarch_sapling":data.get("matriarch_sapling",{}).duplicate(true),"drowned_minion":data.get("drowned_minion",{}).duplicate(true)})
		saved.cooldowns=players[HOST][Cooldowns.STATE]
		saved.position=players[HOST].pos
		saved.health=players[HOST][PlayerVitals.STATE]
		saved.fallen=PlayerLifecycle.fallen(players[HOST])
	return saved

func restore_round(saved: Dictionary) -> void:
	if not is_practice_world(): return
	var selection: Dictionary=saved.get("selection",{})
	if not selection.is_empty():
		if selection.has("origin") and selection.has("facing"):
			players[HOST].pos=selection.origin
			players[HOST].facing=selection.facing
		spawn_selection(selection.type,selection.kind,selection.count,selection.formation,selection.endless)
	if saved.has("statistics"):
		if saved.get("boss_discovered",false): tactics.memory["boss_discovered"]=true
		if saved.has("orchard") and preload("res://orchard_moves.gd").modern(self):
			tactics.boss_phase=int(saved.orchard.phase);tactics.boss_moves=int(saved.orchard.moves)
			tactics.memory.orchard_phase_start=saved.orchard.start;tactics.memory.orchard_middle_slam=saved.orchard.middle
			battlefield.configure(participation.route(),participation.depth(),participation.seed(),tactics.boss_kind,tactics.boss_phase)
		if saved.has("bloom") and preload("res://bloom_moves.gd").modern(self):
			tactics.boss_phase=int(saved.bloom.phase);tactics.boss_moves=int(saved.bloom.moves)
			tactics.memory.bloom_beat=saved.bloom.beat;tactics.memory.bloom_cursor=saved.bloom.cursor;tactics.memory.bloom_middle_casts=saved.bloom.middle
			tactics.memory.bloom_cycles=saved.bloom.get("cycles",0)
			battlefield.boss_phase=tactics.boss_phase
		if saved.has("matriarch") and preload("res://matriarch_moves.gd").modern(self):
			tactics.boss_phase=int(saved.matriarch.phase);tactics.boss_moves=int(saved.matriarch.moves)
			tactics.memory.nursery_cursor=saved.matriarch.cursor;tactics.memory.nursery_bed_cursor=saved.matriarch.bed;tactics.memory.nursery_middle_casts=saved.matriarch.middle
			battlefield.boss_phase=tactics.boss_phase
		if saved.has("drowned") and preload("res://drowned_moves.gd").modern(self):
			const Drowned=preload("res://drowned_moves.gd")
			# Clearing temporary effects finishes an already committed collapse;
			# it never leaves an unattackable, planless transitional colony.
			tactics.boss_phase=Drowned.FINAL if saved.drowned.phase==Drowned.WHIRLPOOL else int(saved.drowned.phase)
			tactics.boss_moves=int(saved.drowned.moves);tactics.memory.drowned_lobe=int(saved.drowned.lobe);tactics.memory.drowned_cursor=int(saved.drowned.cursor);tactics.memory.drowned_hatch_cursor=int(saved.drowned.hatch)
			tactics.memory.last_intercept=saved.drowned.get("intercept",false)
			battlefield.configure(participation.route(),participation.depth(),participation.seed(),tactics.boss_kind,tactics.boss_phase)
		expedition_statistics.restore_savepoint(saved.statistics)
		round_elapsed_ms=saved.elapsed
		players[HOST][Cooldowns.STATE]=saved.cooldowns
		players[HOST].pos=saved.position
		players[HOST][PlayerVitals.STATE]=saved.health
		if saved.fallen: players[HOST][PlayerLifecycle.STATE]=players[HOST][PlayerLifecycle.STATE].fall()
		encounter.clear_scouts()
		encounter.anchors.clear()
		for slot in range(-1,saved.roster.size()-1):
			var row: Dictionary=saved.roster[slot+1]
			if slot==-1:
				encounter.set_hp(slot,row.hp)
				if row.pos.is_finite(): tactics.position=row.pos
				if encounter.leader_tactics().has("framework_kit"):
					encounter.leader_tactics().pos=tactics.position
					encounter.leader_tactics().summons=row.summons
				continue
			# Clear Effects removes spell manifestations; they must never be
			# reconstructed as ordinary rewarding originals.
			if row.temporary_manifest:continue
			var body:=make_scout(row.kind,row.pos,row.route,row.mutations,row.growth)
			if not row.get("orchard_wall",{}).is_empty():
				body.orchard_wall=row.orchard_wall.duplicate(true);body.variant="";body.engaged=true;body.ranged=false
			elif not row.get("bloom_guardian",{}).is_empty():
				body.bloom_guardian=row.bloom_guardian.duplicate(true);body.variant="";body.engaged=true;body.ranged=false
				body.bloom_guardian.regrow_at=0 if row.hp>0 else CombatClock.now()+maxi(1,int(row.bloom_regrow_remaining))
			elif not row.get("matriarch_sapling",{}).is_empty():
				body.matriarch_sapling=row.matriarch_sapling.duplicate(true);body.variant="";body.engaged=true;body.ranged=false
			elif not row.get("drowned_minion",{}).is_empty():
				body.drowned_minion=row.drowned_minion.duplicate(true);body.variant="";body.engaged=true;body.ranged=false
			elif not practice_targets: preload("res://enemy_framework_encounter.gd").mark_new(body,true)
			if body.has("framework_support_strain") and preload("res://mob_sim/abilities/sustained_support.gd").valid_strain(row.get("pollen_strain")):
				body.framework_support_strain=row.pollen_strain
			if body.has("framework_dormancy") and int(row.get("mould_dormancy",-1)) in [0,1,2]:
				body.framework_dormancy=row.mould_dormancy
				if body.framework_dormancy==2:
					body.framework_wake_until=CombatClock.now()+maxi(1,int(row.mould_wake_remaining))
					body.ready=body.framework_wake_until
			if body.has("framework_perched") and not row.get("wicker_perch",{}).is_empty():
				body.framework_perch=row.wicker_perch.duplicate(true)
				body.framework_perched=bool(row.get("wicker_perched",false))
			body.hp=row.hp
			body.max_hp=row.max_hp
			body.summoned=row.summoned
			body.summons=row.summons
			if not row.brood.is_empty():body.framework_brood=row.brood
			encounter.register_scout(body)
			if practice_targets: encounter.anchors[encounter.token(slot)]=row.pos

func tick_enemies(delta: float, now: int) -> void:
	if not is_practice_world(): return
	if practice_targets:
		for body in encounter.scout_tactics():
			var token:=encounter.token_for(body)
			if encounter.anchors.has(token): body.pos=encounter.anchors[token]
		return
	var allow_attacks: bool=session.settings.attacks
	var allow_motion: bool=session.settings.movement
	if not allow_attacks: cancel_enemy_attacks()
	if not allow_attacks and preload("res://bloom_moves.gd").modern(self):
		preload("res://boss_discovery.gd").observe(self)
		return
	var old_leader := tactics.position
	var stationary := {}
	if not allow_motion:
		for body in encounter.scout_tactics(): stationary[encounter.token_for(body)]=body.pos
	super(delta if allow_motion else 0.0,now)
	if not allow_attacks: cancel_enemy_attacks()
	if not allow_motion:
		if not preload("res://orchard_moves.gd").anchored(self,-1) and not preload("res://drowned_moves.gd").anchored(self,-1):tactics.position=old_leader
		if encounter.leader_tactics().has("framework_kit"):encounter.leader_tactics().pos=tactics.position
		for body in encounter.scout_tactics():
			var token := encounter.token_for(body)
			if stationary.has(token) and (not preload("res://drowned_moves.gd").modern(self) or not battlefield.occupied(stationary[token],.64)):body.pos=stationary[token]

func cancel_enemy_attacks() -> void:
	if not is_practice_world(): return
	tactics.stop_attack()
	if preload("res://orchard_moves.gd").modern(self):
		for key in ["lair_plan","orchard_rock_launch","orchard_recovery_start","orchard_spin_recovery","lair_open"]:tactics.memory.erase(key)
		battlefield.orchard_cage_radius=0.0
	if preload("res://bloom_moves.gd").modern(self):
		for key in ["phase_plan","bloom_pulse_until","lair_open"]:tactics.memory.erase(key)
	enemy_hazards.clear()
	if preload("res://matriarch_moves.gd").modern(self):
		for key in ["phase_plan","lair_open"]:tactics.memory.erase(key)
		preload("res://matriarch_fight.gd").refresh_rows(self,false)
	if preload("res://drowned_moves.gd").modern(self):
		const Drowned=preload("res://drowned_moves.gd")
		for key in ["phase_plan","lair_open"]:tactics.memory.erase(key)
		if tactics.boss_phase==Drowned.WHIRLPOOL:preload("res://drowned_fight.gd").change_basin(self,Drowned.FINAL,true)
	var bodies:Array=encounter.scout_tactics()
	if encounter.leader_tactics().has("framework_kit"):bodies.append(encounter.leader_tactics())
	for body in bodies:
		if int(body.windup)>0 and body.has("framework_sequence"):body.framework_sequence=0
		if int(body.windup)>0 and body.has("framework_chorus_remaining"):body.framework_chorus_remaining=0
		body.windup=0
		body.erase("attack")
		if body.has("orchard_wall"):
			body.erase("orchard_lash_released")

func set_control(key: String, enabled: bool) -> void:
	if not is_practice_world() or not session.settings.has(key): return
	session.settings[key]=enabled
	if key=="attacks" and not enabled: cancel_enemy_attacks()
	if key=="no_cooldowns" and enabled: reset_abilities()

func reset_abilities() -> void:
	if not is_practice_world(): return
	var actor: Dictionary=players[HOST]
	actor[Cooldowns.STATE]=actor[Cooldowns.STATE].with_deadline(Cooldowns.Q,0).with_deadline(Cooldowns.R,0)
	actor.core_ready_at=0
	for action in actor.get("card_active_state",{}).get("actions",{}).values(): action.ready=0

func restore_health() -> void:
	if not is_practice_world(): return
	var actor: Dictionary=players[HOST]
	if not Life.alive(actor):
		session.rebuild()
		return
	actor[PlayerVitals.STATE]=actor[PlayerVitals.STATE].refilled()

func reset_statistics() -> void:
	if not is_practice_world(): return
	round_elapsed_ms=0.0
	expedition_statistics=preload("res://expedition_statistics.gd").new()
	var actor: Dictionary=players[HOST]
	expedition_statistics.bind_session(session.practice_identity)
	expedition_statistics.admit(participation.run_id(),expedition_stat_identity(HOST),actor.character.name,Classes.DEFINITIONS[actor.frame].name,participation.floor(),0)

func round_stats() -> Dictionary:
	if not is_practice_world(): return {}
	return expedition_statistics.current_report(participation.run_id(),expedition_stat_identity(HOST),roundi(round_elapsed_ms))

func preview_effect() -> void:
	if not is_practice_world(): return
	next_effect=Time.get_ticks_msec()+1200
	developer_tuning.replay(self)

func apply_build(spec: Dictionary, removal_preview: Array) -> String:
	if not is_practice_world() or session.replacing: return "Practice round unavailable."
	var resolved:=BuildPlan.plan(self,spec)
	if not resolved.error.is_empty(): return resolved.error
	if resolved.removed!=removal_preview: return "The dependency preview changed. Review the build again."
	session.build=spec.duplicate(true)
	session.build.upgrades=resolved.accepted.duplicate(true)
	session.rebuild("build")
	return ""
