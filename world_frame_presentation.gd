extends RefCounted
## Gather live host/guest facts in frame order for the existing presentation owners.
## Lifecycle and session gates run in Game before this integration is called.
const Bestiary = preload("res://wilds_bestiary.gd")
const Campaign = preload("res://campaign.gd")
const CombatClock = preload("res://combat_clock.gd")
const Conditions = preload("res://player_hit_conditions.gd")
const Cooldowns = preload("res://player_cooldowns.gd")
const InventoryModel = preload("res://inventory_model.gd")
const Items = preload("res://item_catalog.gd")
const Gate = preload("res://gate_interaction.gd")
const Lanternmaw = preload("res://enemy_lanternmaw.gd")
const LeaderBehavior = preload("res://leader_behavior.gd")
const Life = preload("res://expedition_life.gd")
const Participation = preload("res://expedition_participation.gd")
const PlayerLifecycle = preload("res://player_lifecycle.gd")
const PlayerVitals = preload("res://player_vitals.gd")
const Progress = preload("res://progress.gd")
const ReturningRoot = preload("res://returning_root.gd")
const ResolvedBuild = preload("res://resolved_combat_build.gd")
const Classes = preload("res://class_catalog.gd")
const Skills = preload("res://skill_catalog.gd")
const Stage = preload("res://stage.gd")
const WeaponActions = preload("res://player_weapon_actions.gd")
const WorldGuidance = preload("res://ui/gameplay/world_guidance.gd")
const WorldPresentation = preload("res://world_presentation.gd")

var _world: WeakRef
var _resonance_floor := ""
var _resonance_until := 0


func _init(world: Node) -> void:
	_world = weakref(world)


func present(delta: float) -> void:
	var world: Node = _world.get_ref()
	var local_id := world.multiplayer.get_unique_id()
	var modal_open: bool = (is_instance_valid(world.settings_dialog) and world.settings_dialog.visible) \
		or (is_instance_valid(world.developer_workbench) and world.developer_workbench.visible)
	var view_id: int=world.spectator_view.focus_id(local_id, not modal_open)
	var observer: Vector3=world.actor_presentation.position(view_id)
	var actor: Dictionary = world.players.get(local_id, {})
	if world.ui.panel_is_open("graft"): world.ui.present_world_access("graft",world.at_graft_altar(actor))
	elif world.ui.panel_is_open("altar"): world.ui.present_world_access("altar",world.at_garden_altar(actor))
	var data: Array = world.inventory_snapshot(actor) if world.multiplayer.is_server() and not actor.is_empty() else world.guest_replication.inventory()
	var flora: Dictionary = world.wild_flora_view(local_id)
	var lures: Array =world.lantern_lures_view(local_id)
	var briar_bound: bool = CombatClock.now() < world.tactics.rooted_until if world.multiplayer.is_server() else world.guest_replication.briar_bound()
	var campaign_state: PackedInt32Array = world.campaign_snapshot() if world.multiplayer.is_server() else world.guest_replication.campaign()
	var visual_field: RefCounted = world.battlefield if world.multiplayer.is_server() else world.stage.visual_field
	if world.multiplayer.is_server(): world.stage.visual_field=world.battlefield
	var rendered_players: Dictionary=world.actor_presentation.people(local_id,CombatClock.now())
	var local_timers: Cooldowns.Timers = actor.get(Cooldowns.STATE)
	var cooldown_now := CombatClock.now()
	var wild: bool = Participation.is_wild(actor)
	var warnings: Array=world.attack_hints_snapshot() if world.multiplayer.is_server() and wild else actor.get("attack_hints",[]) if wild else []
	var current_floor := true
	if not world.multiplayer.is_server():
		current_floor = world.guest_replication.details_key() == str([world.participation.route(), world.participation.floor(), world.participation.seed()])
		warnings = WorldPresentation.warnings_for_floor(warnings,current_floor)
	world.world_view.prepare(warnings)
	var rendered_pack: PackedFloat32Array = world.scout_snapshot(cooldown_now) if world.multiplayer.is_server() else world.guest_replication.scouts()
	world.stage.draw_state(rendered_players, local_id, world.tactics.position, world.enemy_health(), world.tactics.winding_up, LeaderBehavior.strike_radius(world), data[3], world.participation.depth(), world.graft_altar_open(), briar_bound, world.tactics.longlimb, campaign_state,
		rendered_pack, delta,view_id)
	world.stage.show_wild_flora(flora, observer, wild)
	world.stage.show_lantern_lures(lures,observer,wild)
	var actionable_flora:=Lanternmaw.select(flora,lures,actor.get("pos",Vector3.INF),visual_field.clear_line)
	var returning := ReturningRoot.view(world,local_id,actor)
	var root_access := ReturningRoot.nearby(returning,actor,visual_field)
	world.stage.show_returning_root(returning,observer,wild)
	if flora.get("resonance",false) and flora.identity != _resonance_floor and Life.alive(actor) and not world.ui.is_overlay_open():
		_resonance_floor = flora.identity
		_resonance_until = Time.get_ticks_msec() + 5000
	var travel: Dictionary = world.party_travel_state()
	_present_travel(world, travel, local_id, actor, visual_field, current_floor, modal_open)
	var ground_items: Array=world.inventory_floor_snapshot(actor) if world.multiplayer.is_server() else actor.get("ground_items",[])
	world.world_view.present_effects({"site":world.participation.route(),"floor":world.participation.floor(),"seed":world.participation.seed(),
		"wild":wild,"local_id":local_id,"observer":observer,"advance":visual_field.advance,
		"deaths":world.death_events_snapshot() if world.multiplayer.is_server() and wild else actor.get("death_events",[]) if wild else [],
		"events":world.combat_events_snapshot() if world.multiplayer.is_server() else world.guest_combat_events(actor),"warnings":warnings,
		"thief_routes":preload("res://thief_escape.gd").map_routes(world,actor) if wild else [],
		"cache_available":not actor.get("cache_claimed",false),"overlay_open":world.ui.is_overlay_open() or modal_open,
		"graft_open":world.graft_altar_open(),"ground_items":ground_items})
	if wild and current_floor and view_id == local_id and Life.alive(actor):
		Bestiary.observe(world,lures)
	var carried: int = InventoryModel.carried_seed_count(actor) if world.multiplayer.is_server() and wild else world.guest_replication.carried_count()
	var health := PlayerVitals.current_hp(actor)
	var context := _context(world, actor, wild, visual_field, rendered_pack, campaign_state,
		warnings, actionable_flora, returning if root_access else {}, ground_items)
	var garden=world.stage.experimental_garden
	var building: bool=garden!=null and (garden.blocks_local_movement() or garden.offering_dialog.visible)
	var can_interact: bool=(not wild or current_floor) and not modal_open and not building and not world.persistence_session.is_blocked() \
		and world.network_session.role()!="Connecting"
	if wild and flora.get("resonance",false) and flora.identity == _resonance_floor and Time.get_ticks_msec() < _resonance_until:
		context.details += "\nThe Heart senses unfamiliar life nearby."
	var marker: Label3D=world.stage.avatar_models.get(local_id,{}).get("name_label")
	var player_marker:=marker.global_position if is_instance_valid(marker) else Vector3.INF
	world.ui.present_interaction(context.interaction if can_interact else {},world.stage.camera,
		Stage.WILD_OFFSET if wild else Vector3.ZERO,player_marker)
	world.refresh_feedback()

	var shared: Array = world.garden_snapshot() if world.multiplayer.is_server() else world.guest_replication.garden_progress()
	var heart: Dictionary = world.heart_state()
	world.world_view.present_garden(delta,{"plots":Progress.decode_plots(shared[12]),"heart":heart,
		"wild":wild,"site":world.participation.route(),"floor":world.participation.floor(),"boss":world.tactics.boss_kind>=0,"observer":observer,
		"knowledge":int(shared[6]),"technologies":int(shared[2])+int(shared[7])})
	_present_hud(world, actor, {
		"local_id": local_id, "wild": wild, "context": context, "travel": travel, "root_access": root_access,
		"health": health, "seed_stock": data[0], "carried": carried, "heart": heart, "knowledge": shared[6],
		"local_timers": local_timers, "cooldown_now": cooldown_now, "campaign_state": campaign_state,
	})


func _present_travel(world: Node, travel: Dictionary, local_id: int, actor: Dictionary,
		visual_field: RefCounted, current_floor: bool, modal_open: bool) -> void:
	if travel.is_empty():
		world.ui.present_travel(travel)
		return
	var vote := travel.duplicate(true)
	vote.local_id = local_id
	vote.hide_card = modal_open
	var at: Vector3 = actor.get("pos", Vector3.INF)
	var at_wilds_gate: bool = current_floor and at.distance_to(visual_field.advance) <= Gate.RANGE
	var local_member := false
	for member: Dictionary in vote.members:
		var id := int(member.id)
		local_member = local_member or id == local_id
		var player: Dictionary = world.players.get(id, {})
		var frame := clampi(int(player.get("frame", 0)), 0, Classes.DEFINITIONS.size() - 1)
		member.class_id = Classes.DEFINITIONS[frame].id
		member.class_name = Classes.DEFINITIONS[frame].name
	match vote.kind:
		"extract":
			vote.can_agree = current_floor and (PlayerLifecycle.fallen(actor) or at_wilds_gate)
		"depart":
			vote.can_ready = local_member and world.at_weapon_gate(actor)
		"advance":
			vote.hide_card = modal_open or not current_floor
			vote.can_ready = local_member and at_wilds_gate and Life.alive(actor)
			var route: int = world.participation.route()
			if world.participation.depth() == world.ROUTE_ROOMS:
				route = (route + 1) % Campaign.BIOME_COUNT
			vote.goal = "%s · Floor %d" % [Campaign.NAMES[route], world.participation.floor() + 1]
	world.ui.present_travel(vote)


func _context(world: Node, actor: Dictionary, wild: bool, visual_field: RefCounted, rendered_pack: PackedFloat32Array,
		campaign_state: PackedInt32Array, warnings: Array, actionable_flora: Dictionary, returning: Dictionary, ground_items: Array) -> Dictionary:
	var at: Vector3=actor.get("pos",Vector3.INF)
	var garden_view: Node=world.get_node("GardenInteractions")
	var garden_interaction: Dictionary=garden_view.nearby_interaction()
	var garden_facts := {}
	if not wild:
		var garden: Array=world.garden_snapshot() if world.multiplayer.is_server() else world.guest_replication.garden_progress()
		var slot: int=world.nearby_plot(at)
		var beds := Progress.decode_plots(garden[12])
		var has_bed := slot>=0 and slot<beds.size()
		var development=world.stage.experimental_garden
		garden_facts={"bed":beds[slot].duplicate(true) if has_bed else {},
			"water_shortcut":has_bed and garden_view.water_shortcut_visible(),
			"bed_position":world.stage.bed_position(slot) if has_bed else Vector3.INF,
			"altar":world.stage.altar_position(),"gate":world.stage.gate_position(),"heart":Stage.HEART,
			"near_altar":world.at_garden_altar(actor),"near_gate":world.at_weapon_gate(actor),"near_heart":world.at_heart(actor),
			"dormant_near":not world.heart_awakened() and at.distance_to(Stage.HEART)<=1.7,
			"development":development!=null and development.can_view_development(),
			"deepest_clear":campaign_state[12],"best_extraction":campaign_state[13]}
	var rescue_id := Life.nearest(world,actor,visual_field)
	var rescue := {}
	if rescue_id!=0:
		var ally: Dictionary=world.players[rescue_id]
		var maximum := Life.native_maximum(world,ally) if world.multiplayer.is_server() else PlayerVitals.maximum_hp(ally,Life.Preview.hp(world.MAX_HEALTH))
		var display: Dictionary = world.stage.avatar_models.get(rescue_id, {})
		var model: Node3D = display.get("model")
		var at_ally: Vector3 = ally.pos
		if is_instance_valid(model):
			# The pose tips around the feet. Mark the body’s center on the ground.
			var center := model.to_global(Vector3.UP * .85) - Stage.WILD_OFFSET
			at_ally = Vector3(center.x, at_ally.y, center.z)
		rescue={"name":ally.get("display_name",ally.get("character",{}).get("name","Ally")), "position":at_ally,
			"allowed":Life.Vitals.can_revive(maximum,Life.Preview.scale()),"cost":Life.Preview.revive_cost()}
	var pickup := {}
	var ground_id: String=world.nearest_inventory_drop(actor) if world.multiplayer.is_server() else world.nearest_visible_inventory_drop(actor)
	if not ground_id.is_empty():
		for entry: Dictionary in ground_items:
			if entry.id!=ground_id: continue
			var coordinates: Array=entry.position
			var name_text: String=Items.get_item(entry.item).name
			if int(entry.quantity)>1: name_text+=" ×%d"%int(entry.quantity)
			pickup=WorldGuidance.cue(name_text,"Pick up",Vector3(coordinates[0],coordinates[1],coordinates[2]),.71,.37)
			break
	return WorldGuidance.project({"wild":wild,"position":at,"fallen":PlayerLifecycle.fallen(actor),
		"spectator_visible":world.spectator_view.panel.visible,"floor":world.participation.floor(),
		"role":world.network_session.role(),"party_size":world.players.size(),"host_port":world.network_session.port() if world.network_session.role()=="Host" else 0,
		"cleared":world.encounter_cleared(),"flora":actionable_flora,"root":returning,
		"leader":{"boss_kind":world.tactics.boss_kind,"winding_up":world.tactics.winding_up,"landing":world.tactics.landing,"attack_mode":world.tactics.attack_mode,"position":world.tactics.position,"radius":LeaderBehavior.strike_radius(world)},
		"scouts":rendered_pack,"campaign":campaign_state,"warnings":warnings,
		"gate":visual_field.advance,"gate_distance":visual_field.advance.distance_to(at),
		"upgrade_open":wild and world.upgrade_checkpoint_open(),"extraction_open":wild and world.extraction_checkpoint_open(),
		"offer_floor":(int(world.checkpoint_ready.get(world.local_player_id(),0)) if world.multiplayer.is_server() else int(actor.get("last_offer",0))) if wild else 0,
		"cache":visual_field.cache,"cache_near":wild and visual_field.has_seed_cache() and not actor.get("cache_claimed",false) and visual_field.cache.distance_to(at)<=1.55,
		"graft":visual_field.graft,"graft_near":wild and world.at_graft_altar(actor) and Gate.shrine_preferred(visual_field,at),
		"garden":garden_facts,"garden_interaction":garden_interaction,"rescue":rescue,"pickup":pickup})


func _present_hud(world: Node, actor: Dictionary, frame: Dictionary) -> void:
	var local_id: int = frame.local_id
	var wild: bool = frame.wild
	var local_timers: Cooldowns.Timers = frame.local_timers
	var cooldown_now: int = frame.cooldown_now
	var host_side := world.multiplayer.is_server()
	var ready_skill := (local_timers == null or local_timers.ready(Cooldowns.Q, cooldown_now)) if host_side else bool(actor.get("skill_ready", false))
	var second_ready := (local_timers == null or local_timers.ready(Cooldowns.R, cooldown_now)) if host_side else bool(actor.get("skill_two_ready", false))
	var resolved: ResolvedBuild.Snapshot = world.combat_build(actor,not wild)
	var skills: Array=resolved.class_skills()
	var has_resolved_skills: bool=skills.size()==2 and not skills.any(func(skill): return skill.is_empty())
	if not has_resolved_skills:
		var profile := Classes.expedition_profile(actor, world.guest_character.data)
		skills=[Skills.resolve_in_world(world,int(actor.get("frame",0)),0,profile),
			Skills.resolve_in_world(world,int(actor.get("frame",0)),1,profile)]
	var cooldowns: Array = local_timers.skill_seconds(cooldown_now) if host_side and local_timers != null else actor.get("skill_cooldowns", [0.0, 0.0])
	var skill_tips: Array=resolved.tooltips() if wild and has_resolved_skills else [skills[0].name+"\n"+skills[0].description,skills[1].name+"\n"+skills[1].description]
	var quake_prepared:=false
	if skills[0].has("warden_focus"):
		var warden=preload("res://warden_combat.gd")
		quake_prepared=warden.prepared_until(world,actor,CombatClock.now())>0 if host_side else bool(actor.get("warden_quake_prepared",false))
		if quake_prepared:skill_tips[1]+="\nQuake prepared."
	var ready_dodge := (local_timers == null or local_timers.configure_dodge(world.combat_build(actor).dodge_capacity(),cooldown_now).ready(Cooldowns.DODGE,cooldown_now)) if host_side else bool(actor.get("dodge_ready", false))
	var dodge_state: Dictionary = local_timers.configure_dodge(world.combat_build(actor).dodge_capacity(),cooldown_now).dodge_projection(cooldown_now) if host_side and local_timers!=null else actor.get("dodge_state",{}).duplicate()
	var attack_recovery: Dictionary = actor[WeaponActions.STATE].recovery(cooldown_now) if host_side and actor.has(WeaponActions.STATE) else actor.get("attack_recovery",{}).duplicate()
	var party_hud = preload("res://party_hud.gd")
	var disconnected: Array = []
	if wild and host_side:
		disconnected = party_hud.disconnected_seats(world.parked_explorers, world.participation.run_id())
	if not host_side:
		var floor_key := str([world.participation.route(),world.participation.floor(),world.participation.seed()])
		if wild: disconnected = world.guest_replication.disconnected_party(floor_key,world.players)
		var age: int = world.guest_replication.details_age_ms(cooldown_now)
		for recovery in [attack_recovery,dodge_state]:
			var remaining := int(recovery.get("remaining_ms",0))
			recovery.remaining_ms = maxi(0,remaining-age) if world.guest_replication.details_key()==floor_key else 0
	world.ui.present_menu({"session_text":"Developer Garden · Single player" if world.has_meta("developer_garden") else frame.context.session_text,
		"role":world.network_session.role(),"can_host":not world.has_meta("developer_garden") and world.network_session.role() in ["Host","Solo"] and not (world.network_session.role()=="Solo" and wild),
		"can_join":not world.has_meta("developer_garden") and world.network_session.role()=="Solo" and not wild,
		"only_absent_explorers":not world.parked_explorers.is_empty() and not world.participation.active(),
		"returning_root_unlocked":frame.heart.get("unlocked",[]).has("checkpoint_deposit"),
		"can_resume_exit":world._continuable() or world.network_session.role()=="Guest" and wild,"can_leave":world.network_session.role()!="Solo","can_save":world.multiplayer.is_server(),"can_bank":frame.root_access,"wild":wild})
	world.ui.present_context(frame.context.prompt,frame.context.details)
	var gate_members: Array = [] if frame.travel.get("kind","") == "extract" else frame.travel.get("members",[])
	world.ui.present_hud({"party":party_hud.members(world.players,local_id,gate_members,disconnected),
		"boss":preload("res://boss_discovery.gd").view(world,frame.campaign_state,wild),
		"location": Campaign.NAMES[world.participation.route()] if wild else "Mystical Garden",
		"floor":world.participation.floor(),
		"encounter": "%d foes" % [int(world.enemy_health() > 0) + world.living_scout_count()] if wild else "Your living sanctuary",
		"damage_flash":maxf(0,(int(actor[Conditions.STATE].grace_until_ms() if host_side else actor.get("client_hurt_until",0))-CombatClock.now())/250.0),"hp": frame.health, "max_hp": PlayerVitals.maximum_hp(actor,world.MAX_HEALTH), "lost_health":actor.get("lost_health",0),"fallen":PlayerLifecycle.fallen(actor), "wild": wild, "frame": actor.get("frame", 0),
		"skill_ready": ready_skill,"skill_two_ready":second_ready,"skill_names":[skills[0].name,skills[1].name+(" •" if quake_prepared else "")],"skill_cooldowns":cooldowns, "spirit_prepared":{"echoes":actor.get("spirit_card_echoes",[]).size(),"shadows":actor.get("spirit_card_shadows",[]).size()} if host_side else actor.get("spirit_prepared",{}),"dodge_ready": ready_dodge,"dodge_state":dodge_state,"attack_recovery":attack_recovery,"weapon_kind":actor.get("weapon_kind",0),
		"core":preload("res://core_combat.gd").hud_state(world,actor),
		"card_actions":preload("res://card_active_actions.gd").hud_state(world,actor),
		"skill_tooltips":skill_tips,
		"affinity_feedback":preload("res://combat_status.gd").affinity_feedback(world,actor) if host_side and wild else str(actor.get("affinity_feedback","")) if wild else "",
		"garden_hud":world.app_settings.values.garden_hud,
		"water_carried":not wild and world.cultivation.water_carried(local_id),
		"reduced_motion":world.app_settings.values.graphics.get("reduced_motion", false),
		"carried": frame.carried if wild else frame.seed_stock,
		"pouch": actor.get("pouch", false) if host_side else world.guest_replication.pouch_filled(),
		"wallet": world.run_wallet(actor) if host_side and wild else int(actor.get("wallet", 0)) if wild else 0,
		"insight":frame.heart.get("insight",0), "knowledge": frame.knowledge},world.world_view.map_expanded())
