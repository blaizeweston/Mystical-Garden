extends Node3D

const WeaponMotion=preload("res://weapon_motion.gd")
const GardenScenery=preload("res://garden_scenery.gd")
const Frames = preload("res://weapon_frames.gd")
const Battlefield = preload("res://battlefield.gd")
const WildsLandmarks = preload("res://assets/structures/wilds_landmark_art.gd")
const EncounterConfig=preload("res://encounter_config.gd")
const PACK_STRIDE := EncounterConfig.PACK_STRIDE

const WILD_OFFSET := Vector3(80, 0, 0)
const Enemies = preload("res://enemy_catalog.gd")
var enemy_scenes := {}
const ROCK = preload("res://assets/root_stone.glb")
const PINE = preload("res://assets/root_tree.glb")
const SNAG = preload("res://assets/root_snag.glb")
const RUIN = preload("res://assets/wild_ruin.glb")
const Classes = preload("res://class_catalog.gd")
const Seeds = preload("res://seed_catalog.gd")
const FLAGSTONES = preload("res://assets/wild_path.glb")
const WILD_BOUNDS := Vector2(25.0, 23.0)
const WILD_ENTRY := Vector3(0, 0, -11.8)
const WILD_EXIT := Vector3(0, 0, -13.9)
const SUPPORT_SPAWNS := [Vector3(-5.9, 0, 3.0), Vector3(6.5, 0, 2.5),
	Vector3(-9.5, 0, 7.0), Vector3(9.5, 0, 7.0), Vector3(0, 0, 10.2),
	Vector3(-13.5, 0, 3.3), Vector3(13.5, 0, 3.3), Vector3(5.4, 0, 11.3)]
const SPAWN := Vector3(0, 0, 5)
const GATE := Vector3(0, 0, -6)
const GRAFT_ALTAR := Vector3(-4.6, 0, 2.4)
const DEEPER_GATE := Vector3(0, 0, 13.2)
const HEART := Vector3(0, 0, 0)
const HEART_STATIONS := {"seed_archive":Vector3(7.2,0,-4.2),"monster_studies":Vector3(-7.8,0,1),"living_archive":Vector3(0,0,9.2)}
const ALTAR := preload("res://garden_structure_catalog.gd").ORIGINAL_ALTAR
const PLOTS := preload("res://garden_structure_catalog.gd").ORIGINAL_BEDS
const ENEMY_START := Vector3(0, 0, 5.4)

@onready var camera: Camera3D = $Camera
var avatars := {}
var avatar_models := {}
var foe_model: Dictionary
var scout_models: Array[Dictionary] = []
var crops: Array[Node3D] = []
var foe: Node3D
var support_models: Array[Node3D] = []
var support_rings: Array[MeshInstance3D] = []
var support_binds: Array[MeshInstance3D] = []
var support_hp: Array[int] = []
var terrain: Node3D
var experimental_garden: Node3D
var scenery_materials: Dictionary={}
var trail: MeshInstance3D
var visual_field := Battlefield.new()
var seed_cache: Node3D
var cache_kernels: Array[Node3D] = []
var cache_label: Label3D
var terrain_key := Vector3i(-1, -1, -1)
var support_hit_until: Array[int] = []
var last_foe_hp := 0
var foe_hit_until := 0
var _root_mesh: Node3D
var _root_identity := ""
var _root_confirmed := -1
var _root_pulse_until := 0
var _specimen_light: OmniLight3D
var _wild_specimen: Node3D
var _wild_specimen_id := ""
var _wild_specimen_picked := false
var _lantern_visuals:Dictionary={}
var attack_ring: MeshInstance3D
var garden_portal: Node3D
var wild_portal: Node3D
var deeper_gate: Node3D
var experimental_exit: Node3D
var graft_altar: Node3D
var briar_vines: MeshInstance3D
var longlimb_legs: Node3D
var heart_phase := 0
var heart_development := 0
var heart_stations := {}
var heart_unlocked: Array=[]
var heart_size := 0.9
var heart_tree: Node3D
var garden_edge: Node3D
var garden_tier := -1
var active_plots := 3
var garden_extent := 11.5
var garden_beds: Node3D
var rendered_plot_data: Array = []
var plot_key := ""
var rendered_beds := {} # Crop-slot view cache. Layout changes can move or store an individual bed.
var scenery: Array[Node3D] = []
var crown: Node3D
var foe_surface: StandardMaterial3D
const FLOORS := [Color("#66503a"), Color("#514735"), Color("#4d433c"), Color("#4c3632")]
const FOE_COLORS := [Color("#dc618b"), Color("#91a054"), Color("#b78de8"), Color("#fc9d73")]


static func make_environment() -> Environment:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#1c2f33")
	sky_mat.sky_horizon_color = Color("#3b4a3a")
	sky_mat.sky_curve = 0.12
	sky_mat.ground_bottom_color = Color("#141d17")
	sky_mat.ground_horizon_color = Color("#2a3528")
	sky_mat.ground_curve = 0.2
	sky_mat.sun_angle_max = 40.0
	sky_mat.energy_multiplier = 0.85
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.6
	env.ambient_light_color = Color("#9fb4c4")
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.08
	env.tonemap_white = 1.3
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("#2d3c38")
	env.fog_sun_scatter = 0.1
	env.fog_density = 0.9
	env.fog_depth_begin = 34.0
	env.fog_depth_end = 92.0
	env.fog_depth_curve = 1.6
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.02
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 0.88
	return env


const VisualPreferences = preload("res://visual_preferences.gd")
var local_graphics := VisualPreferences.normalize({})
var reference_shadow_mode: int

func apply_local_visuals(prefs: Dictionary) -> void:
	local_graphics = prefs
	var sun := get_node_or_null("Sun") as DirectionalLight3D
	if sun != null:
		sun.shadow_enabled = prefs.shadows != 0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if prefs.shadows == 1 else reference_shadow_mode
	set_wilds_art(wilds_art_values)

var wilds_art_values: Dictionary = {}
const WildsAtmosphere = preload("res://assets/terrain_m02/wilds_atmosphere.gd")
var wilds_air: WildsAtmosphere
var wilds_actor_fill: DirectionalLight3D
const WILDS_ACTOR_FILL_LAYER := 20

func set_wilds_art(values: Dictionary) -> void:
	wilds_art_values = values
	var applied := VisualPreferences.wilds(values, local_graphics)
	if is_instance_valid(wilds_air): wilds_air.tune(applied)
	var floor_surface := terrain.get_node_or_null("Wilds/Ground") as MeshInstance3D if terrain != null else null
	if floor_surface != null:
		preload("res://assets/terrain_m02/wilds_surface_art.gd").apply(floor_surface.material_override, applied)

var production_sun_energy: float
var preview_sun_energy := NAN

func apply_scene_sun(production: float) -> void:
	production_sun_energy = production
	$Sun.light_energy = production if is_nan(preview_sun_energy) else preview_sun_energy

func _ready() -> void:
	wilds_actor_fill=DirectionalLight3D.new()
	wilds_actor_fill.name="WildsActorFill"
	wilds_actor_fill.light_energy=.42
	wilds_actor_fill.light_color=Color("#e6e2d5")
	wilds_actor_fill.light_cull_mask=1<<(WILDS_ACTOR_FILL_LAYER-1)
	wilds_actor_fill.shadow_enabled=false
	add_child(wilds_actor_fill)
	wilds_actor_fill.rotation=Vector3(-.95,.39,0.)
	if has_node("WorldEnvironment"):
		$WorldEnvironment.environment = make_environment()
	if has_node("Sun"):
		var sun := $Sun as DirectionalLight3D
		sun.light_color = Color("#ffe9c6")
		apply_scene_sun(1.35)
		reference_shadow_mode = sun.directional_shadow_mode
		sun.shadow_enabled = true
		sun.shadow_bias = 0.04
		sun.shadow_blur = 1.4
		sun.light_angular_distance = 1.2
	garden_edge = Node3D.new()
	garden_edge.name = "GardenLandmarks"
	add_child(garden_edge)
	deeper_gate = build_wild_gateway(DEEPER_GATE, "GO DEEPER", Color("#ef9690"))
	wild_portal=build_gate_swirl(deeper_gate,WILD_OFFSET+DEEPER_GATE)
	build_tactical_cover()
	graft_altar = Node3D.new()
	add_child(graft_altar)
	preload("res://assets/structures/structure_art.gd").mount(graft_altar,"graft")
	graft_altar.position = WILD_OFFSET + GRAFT_ALTAR
	marker(Vector3.UP * 2.2, "GRAFTING SHRINE", graft_altar)
	graft_altar.hide()
	seed_cache = build_cache_model()
	seed_cache.hide()
	garden_beds = Node3D.new()
	add_child(garden_beds)
	foe = Node3D.new()
	add_child(foe)
	foe.position = WILD_OFFSET + ENEMY_START
	foe_model = {}
	ensure_enemy(foe, foe_model, 0)
	foe_surface = foe_model.tint
	crown = Node3D.new()
	foe.add_child(crown)
	longlimb_legs = Node3D.new()
	foe.add_child(longlimb_legs)
	longlimb_legs.hide()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.90
	ring.outer_radius = 1.0
	attack_ring = mesh(ring, Vector3.ZERO, Color("#ff7854"))
	var material := attack_ring.material_override as StandardMaterial3D
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	attack_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	attack_ring.hide()
	for i in EncounterConfig.MAX_SCOUTS:
		var scout := Node3D.new()
		add_child(scout)
		scout.scale = Vector3.ONE * 0.73
		support_models.append(scout)
		var actor := {}
		ensure_enemy(scout, actor, 0)
		scout_models.append(actor)
		support_hp.append(0)
		support_hit_until.append(0)
		var warning := mesh(ring, Vector3.ZERO, Color("#ffa862"))
		warning.material_override = material.duplicate()
		warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		support_rings.append(warning)
	var bind_mesh := TorusMesh.new()
	bind_mesh.inner_radius = 0.67
	bind_mesh.outer_radius = 0.8
	briar_vines = mesh(bind_mesh, Vector3.ZERO, Color("#7cdbdb"))
	briar_vines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	briar_vines.hide()
	for i in EncounterConfig.MAX_SCOUTS:
		var bind := mesh(bind_mesh, Vector3.ZERO, Color("#7cdbdb"))
		bind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		support_binds.append(bind)
	focus(Vector3.ZERO, false)


func focus(origin: Vector3, wild: bool, delta: float = 1.0) -> void:
	if is_instance_valid(wilds_actor_fill):wilds_actor_fill.visible=wild
	if has_node("Sun"):
		$Sun.light_color=Color("#ffe9c6") if wild else Color("#fff4dc")
		$Sun.shadow_opacity=.60 if wild else 1.0
		apply_scene_sun(1.35 if wild else 1.05)
	if has_node("WorldEnvironment"):
		$WorldEnvironment.environment.adjustment_saturation=.88 if wild else .98
		$WorldEnvironment.environment.ambient_light_energy=.9 if wild else 1.05
	var target := origin
	if not wild:
		if experimental_garden!=null and is_instance_valid(experimental_garden.forest):
			experimental_garden.forest.observe(origin)
			experimental_garden._features.observe(origin)
		target = origin if experimental_garden != null else garden_camera_target(origin, garden_extent)
	var shot: Dictionary=get_meta("garden_growth_camera",{}) if not wild else {}
	var build_shot := false
	if not wild and shot.is_empty() and experimental_garden != null:
		shot = experimental_garden.placement_camera(delta)
		build_shot = not shot.is_empty()
	if not shot.is_empty():target=shot.target
	var desired := target + Vector3(3.3, 14, 14)*float(shot.get("distance_scale",1.0))
	var blend := 1.0 if build_shot or camera.position.distance_to(desired) > 28.0 else 1.0 - exp(-(6.0 if wild else 3.0) * delta)
	camera.size = lerpf(camera.size, float(shot.get("size",16.5)), blend)
	camera.position = camera.position.lerp(desired, blend)
	camera.look_at(camera.position - Vector3(3.3, 14, 14))
	if build_shot: experimental_garden.refresh_placement_pointer()


func draw_state(players: Dictionary, local_id: int, enemy: Vector3, hp: int,
		winding_up: bool, strike_radius: float, _planted: Array, depth: int, show_graft_altar: bool, briar_bound: bool, longlimb: bool, campaign: PackedInt32Array, pack: PackedFloat32Array, delta: float, view_id: int=-1) -> void:
	var now := preload("res://combat_clock.gd").now()
	for id in avatars.keys():
		if not players.has(id):
			avatars[id].queue_free()
			avatars.erase(id)
			avatar_models.erase(id)
	for id in players:
		if not avatars.has(id):
			var avatar := Node3D.new()
			add_child(avatar)
			avatars[id] = avatar
			var avatar_model := preload("res://traveller_avatar.gd").build(avatar)
			avatar_model.look_key = ""
			avatar_models[id] = avatar_model
			marker(Vector3.UP * 1.85, "YOU" if id == local_id else "ALLY", avatar)
			avatar_model.name_label=avatar.find_children("*","Label3D",true,false)[0]
		var p: Dictionary = players[id]
		var offset := WILD_OFFSET if bool(p.wild) else Vector3.ZERO
		var actor: Dictionary = avatar_models[id]
		actor.living_in_wilds=bool(p.wild) and not bool(p.fallen)
		actor.name_label.text="YOU" if id==local_id else str(p.name)
		if bool(p.fallen): actor.name_label.text+=" · FALLEN"
		actor.name_label.modulate=[Color("d8edb3"),Color("a3d5ef"),Color("e5bcf2"),Color("efcf9f")][clampi(int(p.party_slot),0,3)]
		var floor_view:=Vector3i(campaign[0],depth,campaign[8])
		actor.trail_floor_changed=actor.get("trail_floor",floor_view)!=floor_view
		actor.trail_floor=floor_view
		update_avatar(avatars[id], actor, p, offset + p.pos, delta)
		var effect: Dictionary=p.get("skill_fx",{})
		if bool(p.wild) and not effect.is_empty() and not effect.get("event_driven",false) and int(effect.get("seq",0))!=int(actor.get("skill_fx_seq",-1)):
			actor.skill_fx_seq=int(effect.seq)
			emit_skill_effect(WILD_OFFSET+Vector3(effect.pos),float(effect.radius),Color(effect.color))

	var camera_id:=view_id if view_id>=0 else local_id
	if players.has(camera_id):
		var wild: bool = bool(players[camera_id].wild)
		if experimental_garden != null:
			experimental_garden.visible = not wild
			terrain.visible = wild
		var player_position: Vector3 = avatars[camera_id].position - WILD_OFFSET
		var center: Vector3 = WILD_OFFSET + Vector3(player_position.x,
			0, player_position.z) if wild else avatars[camera_id].position
		focus(center, wild, delta)
	graft_altar.visible = show_graft_altar
	if garden_portal: garden_portal.visible=true
	if wild_portal:
		var cleared: bool=hp<=0
		for index in range(0,pack.size(),PACK_STRIDE):
			if pack[index+2]>0: cleared=false
		wild_portal.visible=cleared
	var site := campaign[0]
	var boss: int=campaign[EncounterConfig.BOSS_KIND] if campaign.size()>EncounterConfig.BOSS_PHASE else -1
	var phase_word: int=campaign[EncounterConfig.BOSS_PHASE] if campaign.size()>EncounterConfig.BOSS_PHASE else 0
	const Matriarch=preload("res://matriarch_moves.gd")
	var phase:=Matriarch.view_phase(boss,phase_word)
	var rendered_lair := Vector2i(boss,phase_word)
	var map_key := Vector3i(site, depth, campaign[8])
	# The same authoritative marker distinguishes the old Orchard from the
	# walking grove; historical phase 0/1/2 expeditions retain their view.
	var orchard_environment:=boss==20 and campaign.size()>18 and Enemies.orchard_presentation(campaign[18])
	var orchard_changed:bool=get_meta("orchard_environment",false)!=orchard_environment
	set_meta("orchard_environment",orchard_environment)
	if terrain_key != map_key or get_meta("rendered_lair",Vector2i(-2,-2)) != rendered_lair or orchard_changed:
		terrain_key = map_key
		redraw_terrain(site, depth, campaign[8],boss,phase_word)
		set_meta("rendered_lair",rendered_lair)
	if is_instance_valid(experimental_exit) and is_instance_valid(wild_portal):
		preload("res://assets/structures/structure_art.gd").set_gate(experimental_exit,wild_portal.visible)
	var claimed: bool = players.get(local_id, {}).get("cache_claimed", false)
	show_seed_cache(visual_field.has_seed_cache() and bool(players.get(camera_id, {}).get("wild",false)), claimed)

	if bool(players.get(camera_id, {}).get("wild",false)) and not visual_field.generated.is_empty():
		var climate: Dictionary=visual_field.generated.climate
		$Sun.light_color=preload("res://assets/terrain_m02/wilds_surface_art.gd").sunlight(climate.weights)
		apply_scene_sun(climate.sun_energy)
		$WorldEnvironment.environment.ambient_light_color=preload("res://assets/terrain_m02/wilds_surface_art.gd").skylight(climate.weights)
		$WorldEnvironment.environment.ambient_light_energy=climate.ambient_energy*1.35
	else:
		$WorldEnvironment.environment.ambient_light_color=Color("#9fb4c4")
	ensure_enemy(foe, foe_model, campaign[18] if campaign.size() > 18 else 0)
	preload("res://elite_enemy.gd").decorate(self,foe_model,boss<0 and not foe_model.get("botanical",false))
	foe_surface = foe_model.tint
	if hp > 0 and hp < last_foe_hp:
		foe_hit_until = now + 115
	elif hp > last_foe_hp:
		foe_hit_until = 0
	last_foe_hp = hp
	foe_model.hit_until = foe_hit_until
	foe_surface.albedo_color = Color.WHITE if now < foe_hit_until else foe_model.get("botanical_core_tint",Color(Enemies.get_kind(foe_model.kind).core))
	var guardian := depth == EncounterConfig.BIOME_LENGTH
	var expedition_boss: bool=boss>=0
	crown.visible = guardian and hp>0
	foe.scale = Vector3.ONE * (float(Enemies.get_kind(foe_model.kind).get("model_scale",1.0)) if expedition_boss else 1.9 if guardian else (1.0 if depth == 1 else 1.22))
	longlimb_legs.visible = longlimb and not foe_model.get("botanical",false)
	foe.visible = hp > 0
	var attack_poses: Dictionary=get_meta("enemy_attack_poses",{})
	var closing_radius:=preload("res://orchard_moves.gd").projected_radius(boss,phase,orchard_environment,winding_up,campaign[6]/100.0)
	if not multiplayer.is_server():visual_field.orchard_cage_radius=closing_radius
	if orchard_environment:preload("res://orchard_arena_environment.gd").update_rise(self,closing_radius)
	if preload("res://bloom_moves.gd").modern_phase(boss,phase):preload("res://bloom_arena_visuals.gd").update_beds(terrain,phase,pack,PACK_STRIDE)
	foe_model.orchard_phase=phase
	foe_model.bloom_phase=phase
	foe_model.matriarch_phase=phase
	foe_model.drowned_phase=phase
	animate_enemy(foe, foe_model, WILD_OFFSET + enemy, winding_up, delta,attack_poses.get(-1,{}))
	attack_ring.visible = winding_up and hp > 0 and boss>=22 and not foe_model.get("bloom_presentation",false) and not foe_model.get("matriarch_presentation",false)
	var warning_position := Vector3(campaign[EncounterConfig.LANDING_X] / 100.0, 0, campaign[EncounterConfig.LANDING_Z] / 100.0) if campaign.size() > EncounterConfig.ATTACK_MODE and campaign[EncounterConfig.ATTACK_MODE] != 0 else enemy
	attack_ring.position = WILD_OFFSET + warning_position + Vector3.UP * 0.06
	attack_ring.scale = Vector3(strike_radius, 0.25, strike_radius)
	briar_vines.visible = briar_bound and hp > 0
	briar_vines.position = WILD_OFFSET + enemy + Vector3.UP * 0.13
	for i in support_models.size():
		var start := i * PACK_STRIDE
		var health := int(pack[start + 2]) if start < pack.size() else 0
		var active := health > 0
		if active and health < support_hp[i]:
			support_hit_until[i] = now + 115
		elif health > support_hp[i]:
			support_hit_until[i] = 0
		support_hp[i] = health
		var actor: Dictionary = scout_models[i]
		ensure_enemy(support_models[i], actor, campaign[19 + i] if campaign.size() > 19 + i else 0)
		actor.bloom_phase=phase
		actor.matriarch_phase=phase
		actor.drowned_phase=phase
		actor.hit_until = support_hit_until[i]
		var surface: StandardMaterial3D = actor.tint
		var ranged := active and pack[start + 5] > 0.0
		var hasted := active and (int(pack[start + 4]) & 2) != 0
		var ranged_glow: bool=ranged and not actor.get("botanical",false)
		surface.emission_enabled = ranged_glow or hasted
		surface.emission = Color("#72a745") if hasted else Color(Enemies.get_kind(actor.kind).glow) if ranged_glow else Color.BLACK
		surface.emission_energy_multiplier = 0.65 if hasted else 0.45 if ranged_glow else 0.0
		surface.albedo_color = Color("#fff0d8") if now < support_hit_until[i] else (
			actor.get("botanical_core_tint",Color(Enemies.get_kind(actor.kind).core)))
		support_models[i].visible = active
		# Authored warnings already show the actual shape and reach of the attack.
		support_rings[i].visible = active and pack[start + 3] > 0.0 and not attack_poses.has(i)
		support_binds[i].visible = active and (int(pack[start + 4]) & 1) != 0
		if active:
			var p := WILD_OFFSET + Vector3(pack[start], 0.0, pack[start + 1])
			animate_enemy(support_models[i], actor, p, pack[start + 3] > 0.0, delta,attack_poses.get(i,{}))
			var impact := WILD_OFFSET + Vector3(pack[start + 6], 0.06, pack[start + 7])
			var radius := Enemies.radius(int(actor.kind), int(actor.mask))
			(support_rings[i].material_override as StandardMaterial3D).albedo_color = Color("#99ca76") if Enemies.get_kind(actor.kind).role == "chant" else Color("#ffa862")
			support_rings[i].position = impact
			support_rings[i].scale = Vector3(radius, 0.25, radius)
			support_binds[i].position = p + Vector3.UP * 0.13


## Draw the same mature silhouette as a Garden crop. Each viewer sees shorter,
## picked growth after their own harvest. Flora uses no marker or physics body.
func show_wild_flora(view: Dictionary, observer: Vector3, wild: bool) -> void:
	var identity := str(view.get("identity", "")) if wild else ""
	var picked := bool(view.get("claimed", false))
	if _wild_specimen != null and (identity != _wild_specimen_id or picked != _wild_specimen_picked):
		_wild_specimen.free()
		_wild_specimen = null
	if identity.is_empty():
		return
	var at: Vector3 = view.position
	var nearby := at.distance_squared_to(observer) <= preload("res://exploration.gd").SIGHT ** 2
	if nearby and _wild_specimen == null:
		var species := int(view.species)
		if species < 0 or species >= Seeds.DEFINITIONS.size():
			return
		_wild_specimen = build_crop(species, 2 if picked else 3, false)
		_wild_specimen.name = "WildSpecimen"
		_wild_specimen.position = WILD_OFFSET + at
		_wild_specimen.scale = Vector3.ONE * (0.72 if picked else 1.25)
		_wild_specimen_id = identity
		_wild_specimen_picked = picked
		_specimen_light = OmniLight3D.new()
		_specimen_light.light_color = Color("#c0deb0")
		_specimen_light.light_energy = 0.95
		_specimen_light.omni_range = 1.15
		_specimen_light.position.y = 0.48
		_wild_specimen.add_child(_specimen_light)
	if _wild_specimen != null:
		_wild_specimen.visible = nearby
		_specimen_light.visible = nearby and preload("res://wild_flora.gd").aware(view,observer,visual_field.clear_line)


## The appendage belongs to the real Lanternmaw and is drawn separately
## from its attackable body. It never creates another pickup/hurtbox.
func show_lantern_lures(views:Array,observer:Vector3,wild:bool)->void:
	var present:Array=[]
	var sight:float=preload("res://exploration.gd").SIGHT
	if wild:
		for view in views:
			var key:String=view.identity
			var index:int=view.slot
			if index<0 or index>=scout_models.size():continue
			var actor:Dictionary=scout_models[index]
			if actor.get("kind",-1)!=12 or not actor.get("botanical",false):continue
			var model:Node3D=actor.model
			model.get_node("LureStalk").visible=false
			var body:Node3D=model.get_node("PitcherBody")
			body.position.y=.10 if bool(view.concealed) else .38
			var at:Vector3=view.position
			if not at.is_finite():continue
			present.append(key)
			var visible_now:=at.distance_to(observer)<=sight and visual_field.clear_line(observer,at)
			if not _lantern_visuals.has(key) and visible_now:
				_lantern_visuals[key]=make_lantern_lure(int(view.species))
			if not _lantern_visuals.has(key):continue
			var parts:Dictionary=_lantern_visuals[key]
			parts.root.visible=visible_now
			if not visible_now:continue
			parts.crop.visible=bool(view.concealed)
			parts.bulb.visible=not bool(view.concealed)
			parts.crop.position=WILD_OFFSET+at
			parts.bulb.position=WILD_OFFSET+at+Vector3.UP*.53
			var glow:float=float(actor.get("windup",0.0)) if actor.get("lantern_pose","")=="lure" else 0.0
			parts.bulb.scale=Vector3.ONE*(1.0+.45*glow)
			parts.bulb.material_override.emission_energy_multiplier=.45+.40*glow
			var from:Vector3=WILD_OFFSET+Vector3(view.body)+Vector3.UP*(.20 if view.concealed else .48)
			var end:Vector3=WILD_OFFSET+at+Vector3.UP*.16
			var delta:=end-from
			var bend:=from.lerp(end,.48)+Vector3.UP*(.06 if view.concealed else .48)+delta.cross(Vector3.UP).normalized()*.22
			lantern_segment(parts.first,from,bend)
			lantern_segment(parts.second,bend,end)
	for key in _lantern_visuals.keys():
		if not key in present:
			_lantern_visuals[key].root.queue_free()
			_lantern_visuals.erase(key)


func make_lantern_lure(species:int)->Dictionary:
	var root:=Node3D.new()
	root.name="LanternmawAppendage"
	add_child(root)
	var crop:=build_crop(species,3,false)
	crop.reparent(root,false);crop.scale=Vector3.ONE*1.25
	var bulb_shape:=SphereMesh.new();bulb_shape.radius=.19;bulb_shape.height=.42
	var bulb:=mesh(bulb_shape,Vector3.ZERO,Color("#c8d67b"))
	bulb.reparent(root,false)
	bulb.material_override.emission_enabled=true
	bulb.material_override.emission=Color("#d5c77d")
	bulb.material_override.emission_energy_multiplier=.45
	var stem:=CylinderMesh.new();stem.top_radius=.038;stem.bottom_radius=.066;stem.height=1.0;stem.radial_segments=7
	var first:=mesh(stem,Vector3.ZERO,Color("#586137"));first.reparent(root,false)
	var second:=mesh(stem,Vector3.ZERO,Color("#6c7441"));second.reparent(root,false)
	return {"root":root,"crop":crop,"bulb":bulb,"first":first,"second":second}


static func lantern_segment(segment:MeshInstance3D,from:Vector3,to:Vector3)->void:
	var axis:=to-from
	segment.position=from.lerp(to,.5)
	segment.basis=Basis(Quaternion(Vector3.UP,axis.normalized()))*Basis.from_scale(Vector3(1.0,axis.length(),1.0))

func landmark_climate() -> Vector3:
	return visual_field.generated.get("climate", {}).get("weights", Vector3.RIGHT)


func show_seed_cache(present: bool, claimed: bool, pending_seeds: int = 1) -> void:
	seed_cache.visible = present
	if not present: return
	WildsLandmarks.tint(seed_cache, landmark_climate())
	# Existing cache settlement awards exactly one seed. A future quantity
	# roll must supply an authoritative count; never roll it in this view.
	for i in cache_kernels.size():
		cache_kernels[i].visible = not claimed and i < clampi(pending_seeds,0,cache_kernels.size())
	cache_label.text = "SEARCHED POD" if claimed else "ABANDONED SEED POD"
	seed_cache.position = WILD_OFFSET + visual_field.cache


func show_returning_root(view: Dictionary, observer: Vector3, wild: bool) -> void:
	var identity := str(view.get("identity","")) if wild else ""
	if identity != _root_identity:
		if _root_mesh != null:
			_root_mesh.free()
			_root_mesh = null
		_root_identity = identity
		_root_confirmed = -1
		_root_pulse_until = 0
	if identity.is_empty(): return
	var nearby := observer.distance_squared_to(view.position) <= preload("res://exploration.gd").SIGHT ** 2
	var confirmed := int(view.get("confirmed", 0))
	var now := Time.get_ticks_msec()
	if nearby and _root_mesh != null and _root_mesh.visible and _root_confirmed >= 0 and confirmed > _root_confirmed:
		_root_pulse_until = now + 650
	_root_confirmed = confirmed
	if _root_mesh == null and nearby:
		_root_mesh = Node3D.new()
		_root_mesh.name = "ReturningRoot"
		_root_mesh.position = WILD_OFFSET + view.position
		add_child(_root_mesh)
		WildsLandmarks.mount(_root_mesh, "returning_root")
		WildsLandmarks.tint(_root_mesh, landmark_climate())
	if _root_mesh != null:
		_root_mesh.visible = nearby
		if not nearby: _root_pulse_until = 0
		WildsLandmarks.root_feedback(_root_mesh, view.remaining > 0, clampf((_root_pulse_until-now)/650.0, 0.0, 1.0))


func build_actor(parent: Node3D, scene: PackedScene, leg_prefix: String, count: int) -> Dictionary:
	var model := scene.instantiate() as Node3D
	parent.add_child(model)
	var legs: Array[Node3D] = []
	for i in count:
		var leg := model.find_child(leg_prefix + str(i), true, false) as Node3D
		if leg != null:
			legs.append(leg)
	var arms: Array[Node3D] = []
	var hand_names := ["AdventurerHand", "AdventurerHand_001"]
	for i in 2:
		var sleeve := model.find_child("AdventurerSleeve" + str(i), true, false) as Node3D
		if sleeve == null:
			continue
		var pivot := Node3D.new()
		sleeve.get_parent().add_child(pivot)
		pivot.position = sleeve.position + Vector3(0, 0.13, 0)
		sleeve.reparent(pivot, true)
		var hand := model.find_child(hand_names[i], true, false) as Node3D
		if hand != null:
			hand.reparent(pivot, true)
		arms.append(pivot)
	return {"model": model, "legs": legs, "arms": arms, "phase": 0.0, "pace": 0.0,
		"last": Vector3.INF, "windup": 0.0}


func tint_mesh(root: Node3D, mesh_name: String, color: Color) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = 0.83
	var target := root.find_child(mesh_name, true, false) as MeshInstance3D
	if target != null:
		target.material_override = surface
	return surface


func slide_actor(root: Node3D, actor: Dictionary, target: Vector3, delta: float,velocity_hint: Vector3=Vector3.INF) -> Vector3:
	var rendered_before:=root.position
	var previous: Vector3 = actor.last
	if previous == Vector3.INF or root.position.distance_to(target) > 4.0:
		root.position = target
	else:
		root.position = root.position.lerp(target, 1.0 - exp(-28.0 * delta))
	var visible_motion:=root.position-rendered_before if previous!=Vector3.INF and previous.distance_to(target)<=4.0 else Vector3.ZERO
	var speed := velocity_hint.length() if velocity_hint!=Vector3.INF else visible_motion.length()/maxf(delta,.001)
	actor.speed = lerpf(float(actor.get("speed", 0.0)), speed, minf(1.0, 12.0 * delta))
	actor.pace = lerpf(actor.pace, clampf(speed * 0.21, 0.0, 1.0), minf(1.0, 9.0 * delta))
	actor.phase += delta * (3.0 + float(actor.pace) * 11.0)
	actor.last = target
	return visible_motion


var weapon_vfx_values := {}

func update_avatar(root: Node3D, actor: Dictionary, player: Dictionary, world_position: Vector3, delta: float) -> void:
	var teleport: bool=actor.last!=Vector3.INF and Vector3(actor.last).distance_squared_to(world_position)>4.
	var speed_hint: Vector3=player.get("velocity",Vector3.INF)
	var travel:=slide_actor(root,actor,world_position,delta,Vector3.INF if speed_hint.is_zero_approx() else speed_hint)
	actor.gait_vector=travel
	actor.gait_phase=fposmod(float(actor.get("gait_phase",0.0))+travel.length()/2.0,1.0)
	actor.gait_travel=travel.length()
	var previous_look: String=actor.get("look_key","")
	apply_appearance(actor, Array(player.appearance))
	if previous_look!=actor.get("look_key",""):
		_mark_wilds_actor(actor.model)
	actor.spectral_appearance=player.appearance
	var yaw:=float(player.yaw)
	var swing:=float(player.swing)
	var animation: Dictionary=player.attack_anim
	var fallen:=bool(player.fallen)
	var rendered_animation:=WeaponMotion.advance(actor,animation,delta)
	var active: bool=rendered_animation.active
	var attack_phase: float=rendered_animation.phase
	if animation.is_empty() and not active and swing>0: active=true;attack_phase=1.0-swing
	var motion_form: String="staff" if rendered_animation.form=="cast" else str(player.weapon_form)
	var motion:=WeaponMotion.pose(motion_form,attack_phase,active,int(animation.get("combo",0)))
	motion.equipped=bool(player.wild);motion.reach=animation.get("reach",2.0);motion.clip=animation.get("clip","")
	motion.delivery=animation.get("delivery",WeaponMotion.profile(motion_form).delivery);motion.span=animation.get("span",WeaponMotion.profile(motion_form).span)
	motion.ability=rendered_animation.form=="cast"
	motion.charging=bool(animation.get("charging",false))
	motion.maintaining=bool(animation.get("maintaining",false))
	if player.weapon_form=="ring":motion.disc_away=bool(animation.get("disc_away",false))
	var direction: Variant=animation.get("direction")
	if animation.get("aim_live",false) and player.has("aim_direction"):
		direction=player.aim_direction
	if active and direction is Vector3:
		yaw=atan2(direction.x,direction.z)
	if travel.length()>maxf(delta,.001)*.24:
		actor.travel_yaw=atan2(travel.x,travel.z)
	if not active and actor.has("travel_yaw") and (actor.speed>.24 or not bool(player.wild)):
		yaw=float(actor.travel_yaw)
	var model: Node3D = actor.model
	model.rotation.y = lerp_angle(model.rotation.y, yaw+float(motion.yaw), minf(1.0, 18.0 * delta))
	if not active:
		yaw=model.rotation.y
	motion.aim_yaw=yaw
	var dash:=clampf((float(actor.get("speed",0.0))-7.5)/8.0,0,1)
	model.position.y=0.0
	model.rotation.z=lerp_angle(model.rotation.z,PI*.48 if fallen else 0.0,minf(1.0,8.0*delta))
	model.rotation.x=0.0
	var forward:=Vector3(sin(model.rotation.y),0,cos(model.rotation.y))
	model.position.x=forward.x*dash*.5;model.position.z=forward.z*dash*.5
	preload("res://traveller_avatar.gd").animate(actor,active,attack_phase,motion_form,motion,delta)
	if fallen: model.position.y=.3
	var class_id:=clampi(int(player.frame),0,Classes.DEFINITIONS.size()-1)
	var weapon_id:=clampi(int(player.get("weapon_kind",0)),0,Classes.DEFINITIONS[class_id].weapons.size()-1)
	var visual_key: String=str(Classes.DEFINITIONS[class_id].id)+":"+str(Classes.DEFINITIONS[class_id].weapons[weapon_id].id)
	if str(actor.get("weapon_key",""))!=visual_key:
		if actor.has("visual_weapon"): actor.visual_weapon.free()
		var effect_visual:=preload("res://weapon_visuals.gd").build(self,class_id,weapon_id)
		effect_visual.reparent(actor.model,false)
		effect_visual.position=Vector3(.47,.79,.1)
		if actor.has("secondary_weapon"):actor.secondary_weapon.free();actor.erase("secondary_weapon")
		if str(player.weapon_form)=="knives":
			var other:=preload("res://weapon_visuals.gd").build(self,class_id,weapon_id,true);other.reparent(actor.model,false);actor.secondary_weapon=other
		actor.visual_weapon=effect_visual
		actor.weapon_key=visual_key
		actor.spectral_frame=class_id
		actor.spectral_weapon=weapon_id
	if str(player.weapon_form)=="bulwark":actor.bulwark_bracers=bool(preload("res://character_appearance.gd").normalize(Array(player.appearance))[preload("res://character_appearance.gd").BRACERS])
	preload("res://weapon_visuals.gd").animate(actor,str(player.weapon_form),attack_phase,active,yaw,float(motion.reach),motion)
	if str(player.weapon_form)=="bulwark":
		var bulwark=preload("res://living_bulwark_visuals.gd")
		var front_direction:Vector3=animation.direction if animation.get("direction") is Vector3 else forward
		bulwark.update_front(actor,root.global_position,front_direction,float(motion.reach),attack_phase,active and motion.maintaining and not fallen and motion.equipped,visual_field,WILD_OFFSET)
	if str(player.weapon_form)=="threadbloom":
		var point:Vector3=animation.get("tether_point",Vector3.INF)
		preload("res://threadbloom_visuals.gd").update(actor.visual_weapon,WILD_OFFSET+point,attack_phase,active and motion.maintaining and not fallen and motion.equipped,bool(animation.get("tether_pulsed",false)))
	if str(player.weapon_form)=="ring":
		preload("res://briar_disc_visuals.gd").project(actor.visual_weapon,WILD_OFFSET+Vector3(animation.get("disc_point",Vector3.INF)),bool(animation.get("disc_away",false)) and not fallen and motion.equipped,delta)
	if str(player.weapon_form)=="hammer":preload("res://plant_polearms.gd").charge_glow(actor.visual_weapon,active and motion.charging,attack_phase)
	motion.interrupt=fallen or not motion.equipped or motion.ability or teleport or actor.get("trail_floor_changed",false)
	preload("res://weapon_motion_trail.gd").sample_actor(actor,str(player.weapon_form),attack_phase,active and not animation.is_empty(),motion,delta,weapon_vfx_values)


func spectral_body(actor_id:int) -> Dictionary:
	var actor:Dictionary=avatar_models.get(actor_id,{})
	if not actor.has("spectral_frame"):return {}
	return {"frame":actor.spectral_frame,"weapon_kind":actor.spectral_weapon,"appearance":actor.spectral_appearance,"yaw":actor.model.rotation.y}


func attack_material(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.albedo_color = tint
	return material


func animate_enemy(root: Node3D, actor: Dictionary, world_position: Vector3, winding: bool, delta: float, cue: Dictionary={}) -> void:
	world_position = preload("res://glasscap_visuals.gd").motion(self,root,actor,world_position)
	var previous: Vector3=actor.last
	var motion := slide_actor(root, actor, world_position, delta)
	var model: Node3D = actor.model
	var facing:=motion
	var last_cue: Dictionary=actor.get("attack_cue",{})
	if winding and cue.has("target"):
		actor.attack_cue=cue
		if int(cue.get("pulse",0))>1 and cue.get("pulse")!=last_cue.get("pulse"):actor.windup=0.0
		facing=WILD_OFFSET+Vector3(cue.target)-world_position
	elif not winding and not last_cue.is_empty():
		if world_position.distance_to(WILD_OFFSET+Vector3(last_cue.target))<.15 and previous.distance_to(world_position)>.2:
			if last_cue.mode in ["pounce","vault"]:actor.jump_until=preload("res://combat_clock.gd").now()+350
			if last_cue.mode=="husk_drop" and actor.get("botanical",false):root.position=world_position
			if last_cue.mode=="perch_spring" and actor.get("botanical",false):root.position=world_position
			if last_cue.mode=="burrow":
				if actor.get("botanical",false):
					# The marked emergence has already landed. Never leave
					# its visible body behind the actual accepted impact.
					root.position=world_position
				else:
					actor.burrow={"elapsed":0.0,"from":previous,"to":world_position,"via":WILD_OFFSET+Vector3(last_cue.via) if last_cue.has("via") else previous.lerp(world_position,.5)}
		actor.erase("attack_cue")
	elif not winding and motion.length()>1.5 and int(actor.mask)&Enemies.MOBILITY and get_meta("enemy_attack_poses",{}).is_empty():
		actor.jump_until=preload("res://combat_clock.gd").now()+350
	if facing.length_squared()>0.00002:
		model.rotation.y=lerp_angle(model.rotation.y,atan2(facing.x,facing.z),minf(1.0,10.0*delta))
	var brace := lerpf(float(actor.windup), 1.0 if winding else 0.0, minf(1.0, 9.0 * delta))
	actor.windup = brace
	var pace: float = actor.pace
	var phase: float = actor.phase
	model.rotation.x = 0.14 * maxf(0.0,(int(actor.get("hit_until",0)) - preload("res://combat_clock.gd").now()) / 115.0)
	var gait: String = Enemies.get_kind(actor.kind).motion
	if actor.get("orchard_presentation",false):
		if int(actor.kind)==20:preload("res://orchard_model.gd").pose(actor,cue,world_position,WILD_OFFSET,delta)
		else:preload("res://orchard_model.gd").pose_wall(actor,cue,world_position,WILD_OFFSET,delta)
		return
	if actor.get("bloom_presentation",false):
		preload("res://bloom_model.gd").pose(actor,cue,world_position,WILD_OFFSET)
		return
	if actor.get("matriarch_presentation",false):
		preload("res://matriarch_model.gd").pose(model,cue,phase,pace,int(actor.get("matriarch_phase",3)))
		return
	if actor.get("drowned_presentation",false):
		preload("res://drowned_model.gd").pose(model,cue,phase,pace,int(actor.get("drowned_phase",3)))
		return
	if actor.get("botanical",false) and int(actor.kind)==0:
		model.position=Vector3.ZERO;model.rotation=Vector3.ZERO
		model.scale=Vector3.ONE*(1.+int(actor.growth)*.07)
		model.get_node("BrambleknotPresentation").live_pose(winding,cue,root.position-WILD_OFFSET,motion,root.scale.x*model.scale.x,actor.botanical_recovery,brace,int(actor.get("hit_until",0))>preload("res://combat_clock.gd").now())
		return
	if actor.get("botanical",false) and int(actor.kind)==1:
		# A movement sample uses actual planar displacement relative to aim.
		# Committed cast facing is exact, so the visible tip matches the
		# captured socket regardless of observer or replication interpolation.
		var aim:Vector3=cue.get("target",cue.get("lob_target",cue.get("aim",Vector3.INF)))
		if aim.is_finite():
			var heading:=WILD_OFFSET+aim-world_position;heading.y=0.
			if heading.length_squared()>.00001:
				actor.nightbloom_aim=atan2(heading.x,heading.z)
		if actor.has("nightbloom_aim"):model.rotation.y=actor.nightbloom_aim
		model.position=Vector3.ZERO;model.rotation.x=0.;model.rotation.z=0.
		# The imported model is already authored at its ordinary world scale;
		# cancel the legacy .73 placeholder scout multiplier. Gate leaders
		# retain their actual visual scaling, also used by the socket capture.
		model.scale=Vector3.ONE*(1.+int(actor.growth)*.07)/(root.scale.x if root!=foe else 1.)
		var travel:=motion.rotated(Vector3.UP,-model.rotation.y);travel.y=0.
		actor.nightbloom_distance=fposmod(float(actor.get("nightbloom_distance",0.))+travel.length()/maxf(.01,model.global_basis.get_scale().x),.70)
		var progress:float=1.-clampf(float(cue.get("remaining",1.1))/maxf(.001,float(cue.get("total",1.1))),0.,1.) if winding else -1.
		var side:int=1 if cue.get("cue","")=="Spore lob II" else int(cue.get("lob_side",0))
		var lob_age:float=cue.get("lob_age",-1.)
		if lob_age>=0.:actor.nightbloom_recovery=lob_age;actor.nightbloom_side=side
		elif actor.has("nightbloom_recovery"):
			actor.nightbloom_recovery+=delta
			if actor.nightbloom_recovery>=.85:actor.erase("nightbloom_recovery")
			else:lob_age=actor.nightbloom_recovery;side=int(actor.nightbloom_side)
		if winding:lob_age=-1.;actor.erase("nightbloom_recovery")
		model.get_node("NightbloomPresentation").pose_at(float(preload("res://combat_clock.gd").now())*.001,travel,float(actor.nightbloom_distance)/.70,clampf(float(actor.get("speed",0.))/.6,0.,1.) if not winding else 0.,progress,clampi(side,0,1),lob_age)
		return
	if actor.get("botanical",false) and int(actor.kind)==17:
		model.position=Vector3.ZERO;model.rotation.x=0.;model.rotation.z=0.
		model.scale=Vector3.ONE*(1.+int(actor.growth)*.035)*(1.08 if root==foe else 1.)/maxf(.01,root.scale.x)
		if cue.get("mode","") in ["charge","cinder_sweep_recovery"] and cue.has("target"):
			var direction:Vector3=WILD_OFFSET+Vector3(cue.target)-world_position
			if direction.length_squared()>.0001:model.rotation.y=atan2(direction.x,direction.z)
		model.get_node("CinderbolePresentation").live_pose(float(preload("res://combat_clock.gd").now())*.001,motion,delta,winding,actor.botanical_recovery,cue,int(actor.get("cinder_cracks",0)),int(actor.get("hit_until",0))>preload("res://combat_clock.gd").now())
		return
	if actor.get("botanical",false) and int(actor.kind)==4:
		preload("res://enemy_redesign_prototype_models.gd").animate_wicker(self,root,actor,world_position,previous,motion,winding,cue,delta)
		return
	if actor.get("botanical",false) and int(actor.kind)==8:
		model.position=Vector3.ZERO;model.rotation=Vector3.ZERO
		model.scale=Vector3.ONE*(1.+int(actor.growth)*.07)
		if actor.husk_grounded:root.position=world_position
		model.get_node("HuskwhorlPresentation").live_pose(float(preload("res://combat_clock.gd").now())*.001,motion,root.scale.x*model.scale.x,winding,actor.husk_grounded,cue,delta,int(actor.get("hit_until",0))>preload("res://combat_clock.gd").now())
		return
	if actor.get("botanical",false) and int(actor.kind)==14:
		model.position=Vector3.ZERO;model.rotation.x=0.;model.rotation.z=0.
		model.scale=Vector3.ONE*(1.+int(actor.growth)*.07)
		if cue.has("runner_heading"):
			var heading:Vector3=preload("res://thornweft_presentation.gd").path_heading(cue,root.scale.x*model.scale.x)
			model.rotation.y=atan2(heading.x,heading.z)
		var now:int=preload("res://combat_clock.gd").now()
		model.get_node("ThornweftPresentation").pose_event(cue,motion,delta,int(actor.get("hit_until",0))>now,float(now)*.001)
		return
	if actor.get("botanical",false):
		model.position.y = sin(phase * 0.4) * 0.025
		model.rotation.z = sin(phase * 0.35) * 0.035
		model.scale = Vector3.ONE * (1.0 + int(actor.growth) * 0.07)
		actor.recovery_pose = lerpf(float(actor.get("recovery_pose",0.0)),float(actor.botanical_recovery),minf(1.0,12.0*delta))
		var action_key: String="grab" if cue.get("mode","")=="trophy_grab" else "rake" if int(actor.kind)==16 else ""
		if int(actor.kind)==18:
			action_key="copy" if actor.get("wilt_copy",false) else "wilt_manifest" if winding and (cue.get("mode","")=="wilt_manifest" or cue.has("manifest_sites")) else "wilt_link" if winding and cue.get("mode","")=="wilt_link" else "wilt_windup" if winding else "wilt_recovery"
		if int(actor.kind)==19:
			if winding:actor.chorus_pose=str(cue.get("mode","choir"))
			elif not actor.botanical_recovery:actor.erase("chorus_pose")
			action_key=str(actor.get("chorus_pose","choir"))
		if int(actor.kind)==15:
			if winding:actor.grave_pose="grave_rite" if cue.get("mode","")=="chant" else "grave_lash"
			elif not actor.botanical_recovery:actor.erase("grave_pose")
			action_key=str(actor.get("grave_pose","grave_idle"))
		if int(actor.kind)==12:
			if winding:actor.lantern_pose=cue.get("mode","lure")
			elif not actor.botanical_recovery:actor.erase("lantern_pose")
			var biting:bool=actor.get("lantern_pose","")=="bite"
			action_key=("bite" if winding else "bite_recovery") if biting else "lantern_pull"
		var recovery_pose:float=actor.recovery_pose
		var retract:=0.0
		if int(actor.kind)==2:
			var dormancy:int=actor.get("mould_dormancy",0)
			action_key="mould_dormant" if dormancy==1 else "mould_wake" if dormancy==2 else "mould_rush" if winding else str(cue.get("mode","mould_idle"))
			if dormancy==2:
				var duration:float=preload("res://mob_sim/definitions/definition_loader.gd").shared().species[2].dormant_wake_ms/1000.0
				retract=1.0-clampf(float(cue.get("remaining",duration))/duration,0.0,1.0)
		if int(actor.kind)==5:
			action_key=str(cue.get("mode","mantle_idle"))
			if cue.has("screen_direction"):
				var screen_direction:Vector3=cue.screen_direction
				model.rotation.y=atan2(screen_direction.x,screen_direction.z)
		if int(actor.kind)==7:
			if winding:
				actor.rootwrought_pose="slam" if cue.get("role","")=="slam" else cue.get("mode","")
				actor.rootwrought_mark=cue.get("target",cue.get("to",Vector3.INF))
				actor.erase("rootwrought_pry_start")
			elif not actor.botanical_recovery:
				actor.erase("rootwrought_pose")
				actor.erase("rootwrought_mark")
				actor.erase("rootwrought_pry_start")
			if actor.get("rootwrought_pose","")=="slam":
				action_key="slam" if winding else "slam_recovery"
				if not winding:
					var now:int=preload("res://combat_clock.gd").now()
					if not actor.has("rootwrought_pry_start"):actor.rootwrought_pry_start=now
					retract=1.0-smoothstep(250.0,1200.0,float(now-int(actor.rootwrought_pry_start)))
					recovery_pose=retract
		if int(actor.kind)==11:
			if winding:
				actor.coil_pose=cue.get("mode","coil_idle")
				actor.erase("coil_retract_start")
				recovery_pose=0.0
			elif not actor.botanical_recovery:
				actor.erase("coil_pose")
				actor.erase("coil_retract_start")
				recovery_pose=0.0
			action_key=actor.get("coil_pose","coil_idle")
			if not winding and actor.botanical_recovery:
				var now:int=preload("res://combat_clock.gd").now()
				if not actor.has("coil_retract_start"):actor.coil_retract_start=now
				# The tendril retracts while the actual recovery state holds
				# the visual shell opening. This does not change damage.
				retract=smoothstep(0.0,650.0,float(now-int(actor.coil_retract_start)))
		if int(actor.kind)==13:
			if winding:
				actor.seam_pose=cue.get("mode","burrow")
				actor.erase("seam_unwind_start")
			elif not actor.botanical_recovery:
				actor.erase("seam_pose")
				actor.erase("seam_unwind_start")
			action_key="lash" if actor.get("seam_pose","")=="lash" else "emerge"
			if action_key=="lash" and not winding and actor.botanical_recovery:
				var now:int=preload("res://combat_clock.gd").now()
				if not actor.has("seam_unwind_start"):actor.seam_unwind_start=now
				# A visual-only unwind inside the actual recovery state. No
				# readiness changes, and it ends if the host ends recovery.
				recovery_pose *= 1.0-smoothstep(0.0,850.0,float(now-int(actor.seam_unwind_start)))
		preload("res://enemy_redesign_prototype_models.gd").pose(model,brace,recovery_pose,phase,
			cue.has("screen_direction") if int(actor.kind)==5 else actor.get("botanical_pollen_active",false) if int(actor.kind)==3 else actor.get("husk_grounded",false) if int(actor.kind)==8 else actor.botanical_carry,int(actor.get("cinder_cracks",0)) if int(actor.kind)==17 else 0,action_key,retract)
		if action_key=="slam_recovery" and retract>0.0 and Vector3(actor.get("rootwrought_mark",Vector3.INF)).is_finite():
			preload("res://enemy_redesign_prototype_models.gd").rootwrought_ground_contact(model,WILD_OFFSET+Vector3(actor.rootwrought_mark),retract)
		return
	model.position.y = absf(sin(phase)) * (0.15 if gait == "bound" else 0.065) * pace - 0.12 * brace
	model.rotation.z = 0.0
	var pose: String=cue.get("mode","")
	if pose=="pounce":model.position.y-=brace*.19
	if pose=="charge":model.rotation.x+=brace*.20
	if pose=="burrow":model.position.y-=brace*.48
	if int(actor.kind)==18 and pose=="volley" and winding:
		actor.tint.emission_enabled=true
		actor.tint.emission=Color("#d3f1ff")
		actor.tint.emission_energy_multiplier=1.1+2.5*(1.0-clampf(float(cue.get("remaining",1.0))/.35,0.0,1.0))
	elif int(actor.kind)==18 and root==foe:
		actor.tint.emission_enabled=false
	if gait == "hover":
		model.position.y = 0.15 + sin(phase * 0.7) * 0.07 - brace * 0.06
	elif gait == "sway":
		model.position.y = sin(phase * 0.4) * 0.025 - brace * 0.08
		model.rotation.z = sin(phase * 0.35) * 0.035
	elif gait == "crawl":
		model.rotation.z = sin(phase) * 0.025 * pace
	if actor.has("burrow"):
		var dive: Dictionary=actor.burrow
		dive.elapsed+=delta
		var t:=clampf(float(dive.elapsed)/.28,0.0,1.0)
		root.position=Vector3(dive.from).lerp(dive.via,t*2.0) if t<.5 else Vector3(dive.via).lerp(dive.to,t*2.0-1.0)
		model.position.y-=sin(t*PI)*.62
		if t>=1.0:actor.erase("burrow")
	var grow := (0.65 if int(actor.mask) & Enemies.JUVENILE else 1.0) * (1.0 + int(actor.growth) * 0.07)
	model.scale = Vector3(1.0 + 0.10 * brace, 1.0 - 0.08 * brace, 1.0 + 0.08 * brace) * grow
	if pose=="stomp" and int(actor.kind)==7:
		model.position.y+=brace*.21
		model.rotation.x-=brace*.26
	elif pose=="canopy_shift":
		model.rotation.x+=brace*.17
		model.position.y-=brace*.09
	elif pose in ["chant","shepherd","brood","lure","trophy_grab"]:
		model.rotation.x-=brace*(.25 if pose in ["chant","shepherd"] else -.16)
		if pose=="brood":model.scale.x+=brace*.13
		if pose=="shepherd" and int(actor.kind)==19:
			model.rotation.z+=sin(float(cue.get("remaining",0.0))*12.0)*brace*.10
	if int(actor.kind) in [20,21]:
		preload("res://boss_lair_visuals.gd").pose(actor,cue,brace)
	if int(actor.kind) in [22,23]:
		preload("res://boss_phase_visuals.gd").pose(actor,cue,brace)
	if int(actor.get("jump_until", 0)) > preload("res://combat_clock.gd").now():
		var t := 1.0 - (int(actor.jump_until) - preload("res://combat_clock.gd").now()) / 350.0
		model.position.y += sin(t * PI) * 0.7
	for i in actor.legs.size():
		var offset := PI if i == 1 or i == 2 else 0.0
		if gait == "hover":
			actor.legs[i].rotation.z = sin(phase * 2.0 + offset) * 0.42
		elif gait == "sway" or gait == "crawl":
			actor.legs[i].rotation.x = sin(phase * 0.55 + i * 1.5) * 0.13 - brace * 0.20
		else:
			actor.legs[i].rotation.x = sin(phase + offset) * 0.55 * pace - brace * 0.20


func ensure_enemy(parent: Node3D, actor: Dictionary, code: int) -> void:
	var data := Enemies.decode(code)
	var orchard_presentation:bool=Enemies.orchard_presentation(code)
	var bloom_presentation:bool=Enemies.bloom_presentation(code)
	var matriarch_presentation:bool=Enemies.matriarch_presentation(code)
	var drowned_presentation:bool=Enemies.drowned_presentation(code)
	var botanical := (code & Enemies.BOTANICAL_PRESENTATION) != 0 and preload("res://enemy_redesign_prototype_models.gd").supports(str(Enemies.get_kind(data.kind).id))
	if actor.is_empty() or actor.get("kind", -1) != data.kind or actor.get("botanical",false)!=botanical or actor.get("orchard_presentation",false)!=orchard_presentation or actor.get("bloom_presentation",false)!=bloom_presentation or actor.get("matriarch_presentation",false)!=matriarch_presentation or actor.get("drowned_presentation",false)!=drowned_presentation:
		if actor.has("model"):
			actor.model.free()
		var definition := Enemies.get_kind(data.kind)
		var replacement: Dictionary
		if orchard_presentation:
			var model:Node3D=preload("res://orchard_model.gd").make() if data.kind==20 else preload("res://orchard_model.gd").make_wall()
			parent.add_child(model)
			replacement={"model":model,"legs":[],"arms":[],"phase":0.0,"pace":0.0,"last":Vector3.INF,"windup":0.0}
		elif bloom_presentation:
			var model:Node3D=preload("res://bloom_model.gd").make(data.kind!=23)
			parent.add_child(model)
			replacement={"model":model,"legs":[],"arms":[],"phase":0.0,"pace":0.0,"last":Vector3.INF,"windup":0.0}
		elif matriarch_presentation:
			var model:Node3D=preload("res://matriarch_model.gd").make(data.kind!=22)
			parent.add_child(model)
			replacement={"model":model,"legs":[],"arms":[],"phase":0.0,"pace":0.0,"last":Vector3.INF,"windup":0.0}
		elif drowned_presentation:
			var model:Node3D=preload("res://drowned_model.gd").make(data.kind!=21)
			parent.add_child(model)
			replacement={"model":model,"legs":[],"arms":[],"phase":0.0,"pace":0.0,"last":Vector3.INF,"windup":0.0}
		elif botanical:
			var model := preload("res://enemy_redesign_prototype_models.gd").make_model(definition.id)
			parent.add_child(model)
			replacement = {"model":model,"legs":[],"arms":[],"phase":0.0,"pace":0.0,"last":Vector3.INF,"windup":0.0}
		else:
			if not enemy_scenes.has(data.kind):
				enemy_scenes[data.kind] = load("res://assets/enemies/%s.glb" % definition.id)
			replacement = build_actor(parent, enemy_scenes[data.kind], "Root", 8)
		_mark_wilds_actor(replacement.model)
		actor.clear()
		actor.merge(replacement)
		actor.kind = data.kind
		actor.botanical = botanical
		actor.orchard_presentation=orchard_presentation
		actor.bloom_presentation=bloom_presentation
		actor.matriarch_presentation=matriarch_presentation
		actor.drowned_presentation=drowned_presentation
		var core_tint:=Color(definition.core)
		if botanical:
			var core:=actor.model.find_child("EnemyCore",true,false) as MeshInstance3D
			if core!=null and core.material_override is StandardMaterial3D:
				core_tint=core.material_override.albedo_color
			actor.botanical_core_tint=core_tint
		actor.tint = tint_mesh(actor.model, "EnemyCore", core_tint)
	actor.botanical_recovery = (code & Enemies.BOTANICAL_RECOVERY) != 0
	actor.botanical_carry = (code & Enemies.BOTANICAL_CARRY) != 0
	if botanical and int(data.kind)==3:
		var strain:int=((code&Enemies.BOTANICAL_POLLEN_MASK)>>Enemies.BOTANICAL_POLLEN_SHIFT)-1
		if strain>=0 and strain<3 and actor.get("pollen_strain",-1)!=strain:
			preload("res://enemy_redesign_prototype_models.gd").pollen_strain(actor.model,strain)
			actor.pollen_strain=strain
		actor.botanical_pollen_active=(code&Enemies.BOTANICAL_POLLEN_ACTIVE)!=0
	if botanical and int(data.kind)==2:
		actor.mould_dormancy=1 if (code&Enemies.BOTANICAL_MOULD_DORMANT)!=0 else 2 if (code&Enemies.BOTANICAL_MOULD_WAKING)!=0 else 0
	if botanical and int(data.kind)==8:actor.husk_grounded=(code&Enemies.BOTANICAL_HUSK_GROUNDED)!=0
	if botanical and int(data.kind)==17:actor.cinder_cracks=(code&Enemies.BOTANICAL_CINDER_CRACK_MASK)>>Enemies.BOTANICAL_CINDER_CRACK_SHIFT
	if botanical and int(data.kind)==18:
		actor.wilt_copy=(code&Enemies.BOTANICAL_WILT_COPY)!=0
		actor.botanical_core_tint=Color("#8d819c") if actor.wilt_copy else Color("#615d71")
		actor.model.get_node("TwistedTree/WiltCrown/OriginalBloom").visible=not actor.wilt_copy
	actor.mask = data.mask
	actor.growth = data.tier
	for group in ["Growth1", "Growth2", "AdaptReach", "AdaptBark", "AdaptSpore", "AdaptMobility"]:
		var node := actor.model.find_child(group, true, false) as Node3D
		if node == null:
			continue
		match group:
			"Growth1": node.visible = data.tier >= 1
			"Growth2": node.visible = data.tier >= 2
			"AdaptReach": node.visible = (int(data.mask) & Enemies.REACH) != 0
			"AdaptBark": node.visible = (int(data.mask) & Enemies.BARK) != 0
			"AdaptSpore": node.visible = (int(data.mask) & Enemies.SPORES) != 0
			"AdaptMobility": node.visible = (int(data.mask) & Enemies.MOBILITY) != 0

func _mark_wilds_actor(model:Node3D)->void:
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		mesh.set_layer_mask_value(WILDS_ACTOR_FILL_LAYER,true)

func build_tactical_cover() -> void:
	terrain = Node3D.new()
	add_child(terrain)



func has_floor() -> bool:
	return visual_field != null and visual_field.configured_key.x>=0 and not visual_field.generated.is_empty()


func redraw_terrain(site: int, depth: int, map_seed: int, boss: int = -1, phase: int = 0) -> void:
	var started := Time.get_ticks_usec()
	const Matriarch=preload("res://matriarch_moves.gd")
	var actual_phase:=Matriarch.view_phase(boss,phase)
	var rib_mask:=Matriarch.view_mask(boss,phase)
	var old_orchard:Node=terrain.get_node_or_null("TornOrchard")
	if boss==20 and get_meta("orchard_environment",false) and old_orchard!=null and old_orchard.get_meta("map_key",Vector3i(-1,-1,-1))==Vector3i(site,depth,map_seed) and actual_phase==1 and old_orchard.get_meta("phase",-1)==0:
		# Opening and middle phase share the exact same floor. Keep the
		# artwork and authoritative field rather than rebuilding on 65% HP.
		visual_field.boss_phase=actual_phase;old_orchard.set_meta("phase",actual_phase);return
	const Bloom=preload("res://bloom_moves.gd")
	var old_bloom:=terrain.get_node_or_null("BloomRootGarden")
	if Bloom.modern_phase(boss,actual_phase) and old_bloom!=null and old_bloom.get_meta("map_key",Vector3i(-1,-1,-1))==Vector3i(site,depth,map_seed):
		# Guardian defeat/restoration changes life presentation, never terrain.
		visual_field.boss_phase=actual_phase;old_bloom.set_meta("phase",actual_phase);return
	const Drowned=preload("res://drowned_moves.gd")
	var old_basin:Node=terrain.get_node_or_null("DrownedBasin")
	if boss==Drowned.KIND and old_basin!=null and old_basin.get_meta("map_key",Vector3i(-1,-1,-1))==Vector3i(site,depth,map_seed):
		# The host already points visual_field at its new authoritative object.
		# Use the rendered basin identity, not the current field's phase, to
		# avoid a second full host bake for the same floor transition.
		var previous:int=old_basin.get_meta("phase",-1)
		if actual_phase==Drowned.FLOODED and previous==Drowned.OPENING:
			if visual_field.boss_phase!=actual_phase:visual_field.configure(site,depth,map_seed,boss,phase)
			if preload("res://drowned_basin_visuals.gd").update(self,visual_field):
				preload("res://game_metrics.gd").record("drowned_basin_visual_update",{"phase":actual_phase,"milliseconds":(Time.get_ticks_usec()-started)/1000.0})
				return
		if actual_phase==Drowned.FINAL and previous==Drowned.WHIRLPOOL:
			# The vortex and emerged colony share identical physical terrain.
			visual_field.boss_phase=actual_phase;old_basin.set_meta("phase",actual_phase);return
	if Matriarch.modern_phase(boss,actual_phase) and visual_field.configured_key==Vector3i(site,depth,map_seed) and Matriarch.modern_phase(visual_field.boss_kind,visual_field.boss_phase):
		# Row changes are collision and a few root bodies, not a complete
		# Wilds texture/scenery rebuild. Phase-only updates awaken beds.
		if visual_field.matriarch_mask!=rib_mask:visual_field.configure(site,depth,map_seed,boss,phase)
		else:visual_field.boss_phase=actual_phase
		if preload("res://matriarch_arena_visuals.gd").update(self,visual_field):return
	for child in terrain.get_children():
		terrain.remove_child(child)
		child.queue_free()
	if visual_field.configured_key!=Vector3i(site,depth,map_seed) or visual_field.boss_kind!=boss or visual_field.boss_phase!=actual_phase or visual_field.matriarch_mask!=rib_mask:
		visual_field.configure(site,depth,map_seed,boss,phase)
	deeper_gate.position=visual_field.advance-DEEPER_GATE
	graft_altar.position=WILD_OFFSET+visual_field.graft
	for detail: Node3D in deeper_gate.get_children():
		if detail!=wild_portal and not detail is Label3D:detail.hide()
	experimental_exit=preload("res://assets/terrain_m02/experimental/experiment_terrain_view.gd").draw_wilds(terrain,WILD_OFFSET,visual_field.generated,map_seed)
	wild_portal.global_transform=experimental_exit.global_transform
	wilds_air = terrain.get_node("Wilds/Features").atmosphere
	set_wilds_art(wilds_art_values)
	if boss>=0:preload("res://boss_lair_visuals.gd").build(self,terrain,visual_field)
	preload("res://game_metrics.gd").record("floor_generation",{"seed":map_seed,"biome":site,"depth":depth,
		"terrain":Battlefield.SIGNATURE,"layout_kind":visual_field.generated.layout.get("layout_kind","generated"),
		"entry":[visual_field.entry.x,visual_field.entry.z],"exit":[visual_field.advance.x,visual_field.advance.z],
		"milliseconds":(Time.get_ticks_usec()-started)/1000.0})


func gate_position() -> Vector3:
	if experimental_garden != null and not experimental_garden.game.heart_awakened(): return Vector3.INF
	return GATE if experimental_garden == null else experimental_garden.landmark("wilds_entrance")

func altar_position() -> Vector3:
	return ALTAR if experimental_garden == null else experimental_garden.station_position("altar")

func bed_position(index: int) -> Vector3:
	if experimental_garden != null: return experimental_garden.bed_position(index)
	return PLOTS[index] if index >= 0 and index < PLOTS.size() else Vector3.INF

func bed_positions() -> Array:
	return PLOTS if experimental_garden == null else range(active_plots).map(bed_position)

func station_position(id: String) -> Vector3:
	return HEART_STATIONS.get(id, Vector3.INF) if experimental_garden == null else experimental_garden.station_position(id)

func place_asset(parent: Node3D, source: PackedScene, p: Vector3, size: Vector3, yaw: float) -> Node3D:
	var prop := source.instantiate() as Node3D
	natural_materials(prop)
	parent.add_child(prop)
	prop.position = WILD_OFFSET + p
	prop.scale = size
	prop.rotation.y = yaw
	return prop


# glTF base colours are linear; explicit scenery palettes avoid pale stone
# and tan bark under the game's warm light. Materials are shared, not per tree.
func natural_materials(node: Node) -> void:
	if node is MeshInstance3D:
		for i in node.mesh.get_surface_count():
			var original=node.mesh.surface_get_material(i)
			if not original: continue
			var key: String=original.resource_name
			if not scenery_materials.has(key):
				var material=original.duplicate() as StandardMaterial3D
				if material:
					if "bark" in key or "grain" in key: material.albedo_color=Color("#241c13") if "bark" in key else Color("#3d3020")
					elif "Leaf" in key: material.albedo_color=Color("#26351d").lightened(float(i%3)*.012)
					elif "stone" in key: material.albedo_color=Color("#37382f") if "edge" in key else Color("#2e322b")
					material.roughness=.97
					var noise:=FastNoiseLite.new();noise.seed=721;noise.frequency=.09
					var texture:=NoiseTexture2D.new();texture.noise=noise;texture.width=128;texture.height=128;texture.as_normal_map=true;texture.bump_strength=2.0;texture.seamless=true
					material.normal_enabled=true;material.normal_texture=texture;material.normal_scale=.6
					scenery_materials[key]=material
			if scenery_materials.has(key): node.set_surface_override_material(i,scenery_materials[key])
	for child in node.get_children(): natural_materials(child)


func build_wild_gateway(p: Vector3, title: String, tint: Color) -> Node3D:
	var gate := Node3D.new()
	add_child(gate)
	for side in [-1.0, 1.0]:
		place_asset(gate, RUIN, p + Vector3(side * 1.55, 0, 0.15), Vector3(0.36, 1.46, 0.8), side * 0.13)
		place_asset(gate, ROCK, p + Vector3(side * 1.85, 0, -0.55), Vector3.ONE * 0.65, side)
		place_asset(gate, SNAG, p + Vector3(side * 2.25, 0, 0.58), Vector3.ONE * 0.72, side * 0.7)
		var glow := sphere(WILD_OFFSET + p + Vector3(side * 1.07, 0.42, 0.3), 0.16, tint)
		var glow_material := glow.material_override as StandardMaterial3D
		glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.reparent(gate)
	marker(WILD_OFFSET + p + Vector3.UP * 2.65, title, gate)
	return gate


func tree(p: Vector3, _tint: Color, size: float) -> Node3D:
	var model := PINE.instantiate() as Node3D
	add_child(model)
	model.position = p
	model.scale = Vector3.ONE * size * 0.82
	return model

func marker(p: Vector3, title: String, parent: Node3D = self) -> void:
	var label := Label3D.new()
	label.text = title
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 44
	label.pixel_size = 0.009
	label.outline_size = 12
	label.no_depth_test = true
	parent.add_child(label)
	label.position = p


func box(p: Vector3, size: Vector3, tint: Color) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(shape, p, tint)


func sphere(p: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2
	shape.radial_segments = 9
	shape.rings = 5
	return mesh(shape, p, tint)


func mesh(shape: Mesh, p: Vector3, tint: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.88
	model.mesh = shape
	model.material_override = material
	add_child(model)
	model.position = p
	return model


# Trace the shared floor boundary instead of clipping the old per-path roots.
# Every chain follows the actual connected floor, including merged junctions.
func root_tube(surface: SurfaceTool, points: Array[Vector3], radius_start: float, radius_end: float) -> void:
	const SIDES := 12
	for i in range(points.size() - 1):
		var axis := (points[i + 1] - points[i]).normalized()
		var side := axis.cross(Vector3.UP).normalized()
		for j in SIDES:
			var vertices: Array[Vector3] = []
			var normals: Array[Vector3] = []
			for pair in [[i, j], [i + 1, j], [i, j + 1], [i + 1, j + 1]]:
				var angle := float(pair[1]) / SIDES * TAU
				var normal := side * cos(angle) + Vector3.UP * sin(angle)
				var along := float(pair[0]) / (points.size() - 1)
				var radius := lerpf(radius_start, radius_end, along) * (1.0 + 0.18 * sin(along * 31.0) + 0.08 * sin(along * 73.0))
				vertices.append(points[pair[0]] + normal * radius)
				normals.append(normal)
			for index in [0, 2, 1, 1, 2, 3]:
				surface.set_normal(normals[index])
				var pair= [[i,j],[i+1,j],[i,j+1],[i+1,j+1]][index]
				surface.set_uv(Vector2(float(pair[0])*.3,float(pair[1])/SIDES))
				var grain := 0.78 + 0.22 * absf(sin(float(j) * 2.1))
				surface.set_color(Color(grain, grain, grain))
				surface.add_vertex(vertices[index])

func apply_exploration_sight(world_position: Vector3, wild: bool, radius: float, gate_seen: bool = true) -> void:
	if not wild:
		return
	var observer := WILD_OFFSET + world_position
	for actor:Dictionary in avatar_models.values():
		if is_instance_valid(actor.get("visual_weapon")):
			preload("res://threadbloom_visuals.gd").apply_sight(actor.visual_weapon,observer,radius)
			preload("res://briar_disc_visuals.gd").apply_sight(actor.visual_weapon,observer,radius)
	if is_instance_valid(wilds_air): wilds_air.observe(Vector2(observer.x, observer.z),radius)
	if is_instance_valid(experimental_exit):
		experimental_exit.visible = gate_seen
		deeper_gate.visible = gate_seen
	var modern: bool = foe_model.get("orchard_presentation",false) or foe_model.get("bloom_presentation",false) or foe_model.get("matriarch_presentation",false) or foe_model.get("drowned_presentation",false)
	foe.visible = foe.visible and foe.position.distance_to(observer) <= radius+preload("res://boss_discovery.gd").body_margin(int(foe_model.kind),int(foe_model.get("drowned_phase",3)),modern)
	var poses:Dictionary=get_meta("enemy_attack_poses",{})
	if foe.visible and screen_hidden(observer,foe.position,-1,poses):foe.visible=false
	attack_ring.visible = attack_ring.visible and attack_ring.position.distance_to(observer) <= radius
	briar_vines.visible = briar_vines.visible and briar_vines.position.distance_to(observer) <= radius
	for i in support_models.size():
		var nearby := support_models[i].position.distance_to(observer) <= radius
		support_models[i].visible = support_models[i].visible and nearby
		if support_models[i].visible and screen_hidden(observer,support_models[i].position,i,poses):support_models[i].visible=false
		support_rings[i].visible = support_rings[i].visible and support_rings[i].position.distance_to(observer) <= radius
		support_binds[i].visible = support_binds[i].visible and nearby
	seed_cache.visible = seed_cache.visible and seed_cache.position.distance_to(observer) <= radius


## Presentation uses the exact replicated active curtain. A concealed body
## does not erase its existing warning or modify any gameplay hit geometry.
func screen_hidden(observer:Vector3,point:Vector3,target:int,poses:Dictionary)->bool:
	return preload("res://boss_discovery.gd").screen_hidden(observer-WILD_OFFSET,point-WILD_OFFSET,target,poses)

static func garden_growth(knowledge: int, technologies: int) -> int:
	return preload("res://garden_growth_catalog.gd").level(knowledge,technologies)


static func garden_radius(knowledge: int, technologies: int) -> float:
	return 11.5 + garden_growth(knowledge, technologies) * 1.05


func update_garden(knowledge: int, technologies: int) -> void:
	var radius := garden_radius(knowledge,technologies)
	garden_extent=preload("res://garden_layout.gd").extent(self,radius)
	var tier := garden_growth(knowledge,technologies)*16+active_plots
	if garden_tier==tier:return
	garden_tier=tier
	for child in garden_edge.get_children():child.free()


func apply_appearance(actor: Dictionary,look: Array) -> void:
	preload("res://character_appearance.gd").apply(actor,look)

func build_gate_swirl(parent: Node3D,at: Vector3) -> Node3D:
	var root:=Node3D.new();root.name="GateSwirl";parent.add_child(root);root.position=at
	var plane:Mesh=preload("res://assets/structures/portal.res")
	var portal:=MeshInstance3D.new();root.add_child(portal);portal.mesh=plane;portal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new();material.shader=preload("res://assets/shaders/gate_swirl.gdshader");portal.material_override=material
	var light:=OmniLight3D.new();root.add_child(light);light.position.y=1.25;light.light_color=Color("#68b5e6");light.light_energy=.28;light.omni_range=3.0
	return root


func build_garden_plot(world_position: Vector3, parent: Node3D = self) -> void:
	var group:=Node3D.new();group.name="GardenBed";parent.add_child(group);group.position=world_position;group.set_meta("garden_plot_position",world_position)
	parent=group;world_position=Vector3.ZERO
	var soil := CylinderMesh.new()
	soil.top_radius = 1.0
	soil.bottom_radius = 1.07
	soil.height = 0.08
	soil.radial_segments = 28
	var earth := mesh(soil, world_position + Vector3.UP * 0.02, Color("#43301d"))
	earth.reparent(parent,false)
	var soil_material:=ShaderMaterial.new();soil_material.shader=preload("res://assets/shaders/forest_soil.gdshader");earth.material_override=soil_material
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3] = []
	for i in 33:
		var angle := TAU * i / 32.0
		var radius := 1.02 + sin(angle * 5.0) * 0.055
		points.append(world_position + Vector3(cos(angle) * radius, 0.09, sin(angle) * radius))
	root_tube(surface, points, 0.08, 0.065)
	var rim := MeshInstance3D.new()
	parent.add_child(rim)
	rim.mesh = surface.commit()
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("#66502e")
	rim.material_override = bark

func update_heart_progress(state: Dictionary) -> void:
	if experimental_garden == null: return
	var unlocked: Array = state.get("unlocked", [])
	if heart_unlocked != unlocked:
		garden_tier = -1
		heart_unlocked = unlocked.duplicate()
	heart_phase = clampi(int(get_meta("garden_growth_phase", state.get("phase", 0))), 0, preload("res://heart_catalog.gd").STAGES.size()-1)
	heart_development = int(state.get("development",unlocked.size()-1))
	experimental_garden.show_heart_stage(heart_phase)
	preload("res://heart_growth_visuals.gd").sync(self, state)


static func garden_camera_target(player: Vector3, radius: float) -> Vector3:
	var extent := maxf(1.2, radius - 11.8)
	var point := (Vector2(player.x, player.z) * 0.48).limit_length(extent)
	return Vector3(point.x, 0, point.y)

func update_plots(beds: Array) -> void:
	if garden_beds == null: return
	if not plot_key.is_empty() and rendered_plot_data == beds: return
	rendered_plot_data = beds.duplicate(true)
	plot_key = "current"
	active_plots = beds.size()
	for i: int in rendered_beds.keys():
		if i < beds.size() and bed_position(i).is_finite(): continue
		if is_instance_valid(rendered_beds[i].node):
			preload("res://assets/structures/structure_art.gd").release_receivers(rendered_beds[i].node)
			rendered_beds[i].node.free()
		rendered_beds.erase(i)
	for i in beds.size():
		var p := bed_position(i)
		if not p.is_finite(): continue
		var bed: Dictionary = beds[i]
		var yaw := 0.0 if experimental_garden == null else float(experimental_garden.bed_yaw(i))
		var signature := [bed.species, bed.stage, bed.flowering, p, yaw]
		var cached: Dictionary = rendered_beds.get(i,{})
		if not cached.is_empty() and is_instance_valid(cached.node):
			if cached.signature == signature: continue
			preload("res://assets/structures/structure_art.gd").release_receivers(cached.node)
			cached.node.free()
		var bed_group: Node3D
		if experimental_garden == null:
			build_garden_plot(p, garden_beds)
			bed_group = garden_beds.get_child(garden_beds.get_child_count() - 1)
		else:
			bed_group = experimental_garden.make_bed(i)
			garden_beds.add_child(bed_group)
		rendered_beds[i] = {"node":bed_group,"signature":signature}
		if bed.species >= 0:
			var plant := build_crop(int(bed.species), int(bed.stage), bool(bed.flowering))
			plant.reparent(bed_group, false)
			plant.position = Vector3.ZERO if experimental_garden == null else Vector3.UP * experimental_garden.Stations.BED_SOIL_HEIGHT
		var label := Label3D.new()
		bed_group.add_child(label)
		label.position = Vector3(0, 0.18, 0.95)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 28
		label.pixel_size = 0.008
		label.outline_size = 7
		label.text = "EMPTY" if bed.species < 0 else ["SEED", "SPROUT", "YOUNG", "READY"][bed.stage]
		label.modulate = Color("#d4d5ad") if bed.stage < 3 else Color("#f3dc92")


## Presentation only: swap the shared soil mesh, preserving the bed and crop.
func display_plot_water(index: int, wet: bool) -> void:
	var bed: Node3D = rendered_beds.get(index, {}).get("node")
	if not is_instance_valid(bed): return
	if experimental_garden != null:
		experimental_garden.display_bed_water(bed, wet)
	elif bed.get_child_count() > 0:
		var soil := bed.get_child(0) as MeshInstance3D
		if soil != null and soil.material_override is ShaderMaterial:
			var tint := Vector3(0.60, 0.60, 0.60) if wet else Vector3.ONE
			soil.material_override.set_shader_parameter("biome_tint", tint)


func plant_blob(parent: Node3D, world_position: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 16
	shape.rings = 8
	var blob := MeshInstance3D.new()
	parent.add_child(blob)
	blob.mesh = shape
	blob.position = world_position
	blob.scale = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.85
	blob.material_override = material
	return blob


func build_seed_model() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	plant_blob(root, Vector3.ZERO, Vector3(0.14,0.22,0.12), Color("#71502d"))
	var seam := plant_blob(root, Vector3(0,-0.015,0.115), Vector3(0.045,0.13,0.018), Color("#bcb571"))
	var material := seam.material_override as StandardMaterial3D
	material.emission_enabled = true
	material.emission = Color("#625e21")
	material.emission_energy_multiplier = 0.5
	return root


func build_cache_model() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var art := WildsLandmarks.mount(root, "abandoned_seed_pod")
	for i in 4:
		var seedling := build_seed_model()
		seedling.reparent(root, false)
		seedling.position = WildsLandmarks.socket(art, "Seed%d" % (i+1)) + Vector3(3.3,14,14).normalized() * 0.034
		seedling.scale = Vector3.ONE * 0.78
		seedling.rotation.z = -0.32
		seedling.hide()
		cache_kernels.append(seedling)
	cache_label = Label3D.new()
	root.add_child(cache_label)
	cache_label.position = Vector3.UP * 1.34
	cache_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cache_label.font_size = 36
	cache_label.pixel_size = 0.008
	cache_label.outline_size = 8
	cache_label.text = "ABANDONED SEED POD"
	return root


func build_crop(kind: int, stage: int, flowering: bool) -> Node3D:
	if kind >= 3:
		return build_lineage_crop(kind, stage, flowering)
	var plant := Node3D.new()
	add_child(plant)
	if stage == 0:
		var kernel := build_seed_model()
		kernel.reparent(plant, false)
		kernel.position.y = 0.14
		kernel.rotation.z = 0.9
		return plant
	var height: float = [0.0,0.25,0.57,0.88][stage]
	var stem := CylinderMesh.new()
	stem.top_radius = 0.025
	stem.bottom_radius = 0.045
	stem.height = height
	stem.radial_segments = 8
	var stalk := mesh(stem, Vector3(0,height*0.5,0), Color("#446037"))
	stalk.reparent(plant, false)
	for i in (2 if stage == 1 else 5):
		var side := -1.0 if i % 2 == 0 else 1.0
		var y: float = height * (0.35 + (i / 5.0) * 0.45)
		var leaf := plant_blob(plant, Vector3(side * 0.13,y,0), Vector3(0.20,0.042,0.095), Color("#638446"))
		leaf.rotation.z = side * 0.4
	if stage == 1:
		return plant
	if kind == 0:
		if stage == 3 and not flowering:
			for i in 8:
				var angle := TAU * i / 8.0
				var petal := plant_blob(plant, Vector3(cos(angle)*0.18,height,sin(angle)*0.18),
					Vector3(0.18,0.06,0.10), Color("#b96570"))
				petal.rotation.y = -angle
			plant_blob(plant, Vector3(0,height+0.06,0), Vector3(0.11,0.09,0.11), Color("#d0ba6a"))
		else:
			plant_blob(plant, Vector3(0,height,0), Vector3(0.10,0.15,0.10), Color("#70904b"))
	elif kind == 1:
		for i in 5:
			var angle := TAU * i / 5.0
			plant_blob(plant, Vector3(cos(angle)*0.22,0.16,sin(angle)*0.22), Vector3(0.22,0.16,0.22), Color("#597c43"))
		if stage == 3 and not flowering:
			var lantern := plant_blob(plant, Vector3(0,height,0), Vector3(0.19,0.24,0.19), Color("#d1ce72"))
			var material := lantern.material_override as StandardMaterial3D
			material.emission_enabled = true
			material.emission = Color("#7b8534")
			material.emission_energy_multiplier = 0.3
	else:
		var width := 0.32 if stage == 3 else 0.18
		plant_blob(plant, Vector3(0,height,0), Vector3(width,0.12,width), Color("#8c789f"))
		plant_blob(plant, Vector3(0,height-0.06,0), Vector3(width*0.8,0.025,width*0.8), Color("#b6a7bb"))
	if flowering and stage == 3:
		for i in 3:
			var angle := TAU * i / 3.0
			var kernel := build_seed_model()
			kernel.reparent(plant, false)
			kernel.position = Vector3(cos(angle)*0.13,height+0.12,sin(angle)*0.13)
	return plant

func build_lineage_crop(kind: int, growth: int, flowering: bool) -> Node3D:
	var entry: Dictionary = Seeds.DEFINITIONS[kind]
	var plant := Node3D.new()
	add_child(plant)
	var color := Color(entry.color)
	if growth == 0:
		var kernel := build_seed_model()
		kernel.reparent(plant, false)
		kernel.position.y = 0.08
		kernel.scale = Vector3.ONE * 0.6
		return plant
	var height := (0.28 + growth * 0.20) * (1.0 + int(entry.tier) * 0.06)
	var stem := CylinderMesh.new()
	stem.height = height
	stem.top_radius = 0.025
	stem.bottom_radius = 0.055
	stem.radial_segments = 10
	mesh(stem, Vector3(0,height/2,0), Color("#50633c")).reparent(plant,false)
	var count := 3 + growth * 2
	for i in count:
		var angle := i * 2.4 + kind
		var y := height * (0.15 + 0.7 * i / count)
		var leaf := plant_blob(plant,Vector3(cos(angle)*0.15,y,sin(angle)*0.15),Vector3(0.23,0.04,0.09),color.darkened(0.32))
		leaf.rotation = Vector3(0,-angle,0.35)
	if growth == 1:
		return plant
	var radius := 0.16 if growth == 2 else 0.32
	match str(entry.form):
		"root", "crown":
			for i in (7 if entry.form=="crown" else 5):
				var angle:=i*2.4
				var points: Array[Vector3]=[Vector3(cos(angle)*.38,.03,sin(angle)*.38),Vector3(cos(angle)*.17,height*.45,sin(angle)*.17),Vector3(cos(angle)*.23,height+.10,sin(angle)*.23)]
				var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES);root_tube(surface,points,.065,.015)
				mesh(surface.commit(),Vector3.ZERO,color).reparent(plant,false)
		"mirror", "whisper":
			for i in 6:
				var angle:=i*2.4
				var leaf:=plant_blob(plant,Vector3(cos(angle)*radius*.7,height-i*.065,sin(angle)*radius*.7),Vector3(.20,.025,.09),color)
				leaf.rotation=Vector3(.3,-angle,.35)
				if entry.form=="mirror": (leaf.material_override as StandardMaterial3D).metallic=.65
		"grave":
			for i in 9:
				var angle:=i*2.4
				plant_blob(plant,Vector3(cos(angle)*radius,.12+i*.035,sin(angle)*radius),Vector3(.18,.09,.17),color)
		"tide":
			for i in 8:
				var angle:=i*TAU/8
				var petal:=plant_blob(plant,Vector3(cos(angle)*radius*.5,height-.03,sin(angle)*radius*.5),Vector3(.23,.04,.11),color)
				petal.rotation=Vector3(.3,-angle,.3)
			plant_blob(plant,Vector3(0,height,.0),Vector3(.19,.025,.19),Color("#8ce1ef"))
		"hush", "dream":
			for i in 6:
				var angle:=i*TAU/6
				var petal:=plant_blob(plant,Vector3(cos(angle)*radius*.4,height,sin(angle)*radius*.4),Vector3(.21,.09,.12),color)
				petal.rotation.y=-angle
			plant_blob(plant,Vector3(0,height+.06,0),Vector3(.13,.06,.13),color.darkened(.65))
		"bell":
			for i in 5:
				var angle:=i*TAU/5
				var bell:=plant_blob(plant,Vector3(cos(angle)*radius*.65,height-.07*i,sin(angle)*radius*.65),Vector3(.1,.16,.1),color)
				bell.rotation.z=.4*sin(angle)
				plant_blob(plant,bell.position-Vector3(0,.13,0),Vector3(.12,.025,.12),color.lightened(.2))
		"cap":
			plant_blob(plant,Vector3(0,height,0),Vector3(radius,0.13,radius),color)
		"fern":
			for i in 7:
				var y := height * (0.3+i*0.1)
				for side in [-1.0,1.0]:
					var frond := plant_blob(plant,Vector3(side*radius*0.55,y,0),Vector3(radius,0.035,0.065),color)
					frond.rotation.z=side*(0.18+i*0.055)
		"reed":
			for i in 4:
				plant_blob(plant,Vector3((i-1.5)*0.13,height+i*0.08,0),Vector3(0.065,0.25,0.07),color)
		"willow", "vine":
			for i in 5:
				var a := TAU*i/5.0
				var points: Array[Vector3] = [Vector3(0,height,0),Vector3(cos(a)*radius,height+0.17,sin(a)*radius),Vector3(cos(a)*radius*1.4,height*0.4,sin(a)*radius*1.4)]
				var geometry := SurfaceTool.new()
				geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
				root_tube(geometry,points,0.045,0.012)
				var tendril := mesh(geometry.commit(),Vector3.ZERO,color)
				tendril.reparent(plant,false)
		_:
			var petals := 9 if entry.form == "lotus" else 6
			for i in petals:
				var a := TAU*i/petals
				var leaf := plant_blob(plant,Vector3(cos(a)*radius*0.6,height,sin(a)*radius*0.6),Vector3(radius*0.8,0.055,0.11),color)
				leaf.rotation.y = -a
			plant_blob(plant,Vector3(0,height+0.04,0),Vector3(0.1,0.1,0.1),color.lightened(0.35))
	if growth == 3 and flowering:
		for i in 3:
			var seedling := build_seed_model()
			seedling.reparent(plant,false)
			seedling.scale = Vector3.ONE*0.6
			seedling.position = Vector3(cos(i*TAU/3)*0.15,height+0.12,sin(i*TAU/3)*0.15)
	return plant


func emit_skill_effect(at: Vector3,radius: float,color: Color) -> void:
	var shape:=TorusMesh.new()
	shape.inner_radius=.90
	shape.outer_radius=1.0
	shape.rings=32
	shape.ring_segments=8
	var effect:=MeshInstance3D.new()
	add_child(effect)
	effect.mesh=shape
	effect.position=at+Vector3.UP*.075
	effect.scale=Vector3(.12,.10,.12)
	color.a=.65
	var material:=attack_material(color)
	effect.material_override=material
	effect.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tween:=create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect,"scale",Vector3(radius,.10,radius),.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material,"albedo_color:a",0.0,.65)
	tween.chain().tween_callback(effect.queue_free)





## Read-only rendering query. Reliable release facts survive a skipped pose frame;
## the current matching pose uses its visible marker. Collision stays host-owned.
func weapon_release_point(event: Dictionary) -> Vector3:
	var release: Variant=event.get("weapon_release",{})
	if not release is Dictionary:return Vector3.INF
	var release_position: Variant=release.get("position",[])
	if not release_position is Array or release_position.size()!=3:return Vector3.INF
	for value in release_position:
		if not (value is float or value is int) or not is_finite(float(value)):return Vector3.INF
	var body:=int(release.get("body",-1))
	var height:=float(release.get("height",0))
	var yaw:=float(release.get("yaw",NAN))
	var clip:=str(event.get("clip",""))
	var form: String="wand" if clip in ["Attack_wand_forward","Attack_wand_sweep"] else "staff" if clip in ["Attack_staff_forward","Attack_staff_side"] else ""
	var focus_cast := clip in ["Attack_focus_push","Attack_focus_gather"]
	if focus_cast: form="orb"
	var reviewed_form := str(event.get("form",""))
	if reviewed_form in ["bow","crossbow","ring","fan"] and clip.begins_with("Attack_"+reviewed_form+"_"): form=reviewed_form
	if body not in [0,1] or not is_finite(yaw) or not is_finite(height) or height<.92 or height>1.08 or form.is_empty():return Vector3.INF
	var actor: Dictionary=avatar_models.get(int(event.get("owner",0)),{})
	if form in ["bow","crossbow","ring","fan"]:
		var contact := preload("res://reviewed_weapon_attacks.gd").release_offset(body,clip,height,int(release.get("rim",1)))
		if not contact.is_finite():return Vector3.INF
		return WILD_OFFSET+Vector3(release_position[0],release_position[1],release_position[2])+Basis(Vector3.UP,yaw)*contact
	if focus_cast:
		var local_center := preload("res://seed_focus_animation.gd").contact_offset(body,clip,height)
		var captured := WILD_OFFSET+Vector3(release_position[0],release_position[1],release_position[2])+Basis(Vector3.UP,yaw)*local_center
		if actor.is_empty() or actor.get("rig_kind",-1)!=body or actor.get("motion_key","")!="weapon:"+str(event.get("combo",-1)):
			return captured
		if actor.field_rig.player.current_animation==clip and actor.field_rig.focus.has("offset"):
			var held := preload("res://seed_focus_animation.gd").held_center(actor.field_rig)
			# A late event can arrive while the same actor is already moving away.
			if held.distance_to(captured)<=float(event.projectile_radius): return held
		return captured
	if not actor.is_empty() and actor.get("rig_kind",-1)==body and actor.get("motion_key","")=="weapon:"+str(event.get("combo",-1)) and actor.field_rig.get(form+"_active",false):
		var weapon: Node3D=actor.get("visual_weapon")
		if is_instance_valid(weapon) and weapon.has_node("WeaponTip"):return weapon.get_node("WeaponTip").global_position
	var offset: Vector3=preload("res://wand_animation.gd").release_offset(body,clip,height) if form=="wand" else preload("res://staff_animation.gd").release_offset(body,clip,height)
	if not offset.is_finite():return Vector3.INF
	return WILD_OFFSET+Vector3(release_position[0],release_position[1],release_position[2])+Basis(Vector3.UP,yaw)*offset
