extends Node3D

const Participation = preload("res://expedition_participation.gd")

const PlayerLifecycle = preload("res://player_lifecycle.gd")

const Generator = preload("res://assets/terrain_m02/terrain_generator.gd")
const Layout = preload("res://assets/terrain_m02/terrain_feature_layout.gd")
const Art = preload("res://assets/terrain_m02/terrain_art_direction.gd")
const Enclosure = preload("res://assets/terrain_m02/terrain_enclosure.gd")
const Canopy = preload("res://garden_canopy.gd")
const Garden = preload("res://assets/terrain_m02/garden_expansion.gd")
const Forest = preload("res://assets/terrain_m02/garden_forest_barrier.gd")
const Heart = preload("res://assets/terrain_m02/terrain_heart_preview.gd")
const Roots = preload("res://assets/terrain_m02/garden_heart_roots.gd")
const Build = preload("res://assets/terrain_m02/garden_construction.gd")
const Surface = preload("res://assets/terrain_m02/experimental/experiment_terrain_view.gd")
const Stations = preload("res://assets/terrain_m02/garden_station_art.gd")
const StructureArt=preload("res://assets/structures/structure_art.gd")
const Offerings = preload("res://assets/terrain_m02/garden_offerings.gd")
const OfferView = preload("res://assets/terrain_m02/garden_offerings_view.gd")
const SalvageCard = preload("res://ui/gameplay/salvage_card.gd")
const FrontierMap = preload("res://ui/gameplay/garden_frontier_map.gd")
const Journal = preload("res://diagnostic_journal.gd")
const Tx = preload("res://game_transaction.gd")
const Catalog = preload("res://heart_catalog.gd")
const Shapes = preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Bark = preload("res://assets/terrain_m02/heart_bark.gdshader")
const SavedGarden = preload("res://garden_development_state.gd")
const Spacing := SavedGarden.SPACING
const Radius := SavedGarden.RADIUS
const Seed := SavedGarden.SEED
const STATIONS := {"altar": "altar", "study": "monster_studies", "archive": "seed_archive"}

var game: Node
var stage: Node3D
var state: Garden
var water_sources := preload("res://garden_water.gd").new()
var barrier: Forest
var forest: Canopy
var _features: Node3D
var _shown_props: Array = []
var gate_art := Node3D.new()
var _opening_gate_revealed := false
var facilities_visible := false
var has_starter_inventory := false
var opening_roots: Dictionary = {}
var heart: Heart
var roots: Node3D
var network: Array[Dictionary] = []
var fitted_frontiers: Array[Dictionary] = [] # Display paths in saved parent order.
var material: ShaderMaterial
var base_rim: PackedFloat32Array
const Ambient = preload("res://assets/terrain_m02/garden_ambient.gd")
var ambient_values := {}
var infrastructure := preload("res://garden_infrastructure_view.gd").new()
var remote_irrigation := preload("res://garden_irrigation.gd").new()
var coverage_preview := MeshInstance3D.new()
var placed_info := Label.new()
var construction: Build
var bed_ids := {}
var station_ids := {}
var structure_nodes := {}
var funds := Offerings.new()
var reclaim_glow := 0.0
var offering_dialog: OfferView
var development_dialog: AcceptDialog
var frontier_map: FrontierMap
var grow: Button
var review: Label
var plans := {}
var construction_kind: OptionButton
var build_button: Button
var building_picker: OptionButton
var ghost: Node3D
var ghost_tint: StandardMaterial3D
var placement_overlay := preload("res://assets/terrain_m02/garden_placement_overlay.gd").new()
var build_kind := ""
var build_moving := 0
var build_purchase := false
var build_repeat := false
var build_remaining := 0
var build_target := Vector2.INF
var build_yaw := 0.0
var build_camera_center := Vector2.ZERO
var build_camera_bounds := Rect2()
var build_zoom := 1.0
var build_dragging := false
var build_pointer := false
var build_return_pending := false
var build_overlay_revision := -1
var build_preview_players := {}
const BUILD_VIEW_OFFSET := Vector3(3.3,14,14)
const BUILD_LEGEND := "Amber: reserved space · Pale blue: walking outline · Green/red: placement."
var reveal: Tween
var growth_preview: MeshInstance3D
var layout_revision := 0
const RECLAIM_SECONDS := 2.45
var remote_revision := -1
var inventory_revision := -1
var build_revision := -1
var menu_revision := -1
var sanctuary_mode := OptionButton.new()
var inventory_info := Label.new()
var inventory_picker: OptionButton
var inventory_refund_button: Button
var management_tabs: TabContainer
var store_button: Button
var dismantle_button: Button
var refund_dialog: SalvageCard
var refund_request := {}
var preview_viewport: SubViewport
var preview_model: Node3D
var construct_info: Label
var construct_button: Button
var construct_place_button: Button
var construct_quote: Label
var geometry := {}
var remote_development := {}
var development_controls: ScrollContainer
var guest_scroll: ScrollContainer
var last_review_revision := -1
var funds_on_review := -1
var guest_review: Label

var habitat_beds := 3
var legacy_clearing := false

func _generate_habitat(inventory: Dictionary) -> void:
	habitat_beds = inventory.get("legacy_prop_beds",3)
	legacy_clearing = inventory.legacy_clearing
	var starting_margin := 0.0 if legacy_clearing else SavedGarden.STARTING_MARGIN_M
	var cells := Generator.generate(Seed, Radius, preload("res://assets/terrain_m02/garden_clearing.tres"), Surface.Catalog)
	var layout := Layout.build(cells, Spacing, Radius, Seed, true, true)
	# The inner habitat (gate, water, rocks and trees) keeps its original seed and extent.
	var outer := Generator.generate(Seed, SavedGarden.FRONTIER_RADIUS, preload("res://assets/terrain_m02/garden_clearing.tres"), Surface.Catalog)
	outer.merge(cells,true)
	cells = outer
	var protections: Array = []
	for index in 3:
		var point: Vector3 = stage.PLOTS[index]
		protections.append(Shapes.disk("bed_%d" % index, "plot", planar(point), 1.06))
	protections.append(Shapes.disk("altar", "station", Vector2(-3.5, -2), 0.88))
	for id: String in stage.HEART_STATIONS:
		var reserved_station := Shapes.disk("native_station_"+id,"station",planar(stage.HEART_STATIONS[id]),0.65)
		reserved_station.requires_access=false
		reserved_station.blocks_movement=(id=="living_archive")
		protections.append(reserved_station)
	var cleared_beds: Array=protections.duplicate()
	# Retain the generated terrain clearings on saved Gardens. These bare areas
	# have no interaction, destination, or placement reservation.
	for center in [Vector2(-1.8,4.8),Vector2(6.0,1.5),Vector2(4.1,.45),Vector2(-7,-5.5)]:
		cleared_beds.append({"center":center,"radius":.65})
	for index in range(3,habitat_beds):
		var owned_bed := Shapes.disk("owned_bed_%d"%index,"plot",planar(stage.PLOTS[index]),1.3)
		owned_bed.blocks_movement=false # The construction record supplies its actual footprint.
		cleared_beds.append(owned_bed)
		protections.append(owned_bed)
	for row: Dictionary in cleared_beds:
		layout.rocks = layout.rocks.filter(func(rock): return not Shapes.in_any([rock], row.center, row.radius + 0.55))
		layout.plants = layout.plants.filter(func(plant): return plant.center.distance_to(row.center) > row.radius + 0.65)
	layout = Art.placements(Enclosure.build(layout, cells, Spacing, Seed, true), 0)
	state = Garden.new(cells, layout, Spacing, Seed, SavedGarden.FRONTIER_RADIUS, protections, starting_margin)
	state.release_structure_landmarks()

func configure(world_node: Node, presentation: Node3D) -> void:
	game = world_node
	stage = presentation
	stage.experimental_garden = self
	stage.visual_field = preload("res://battlefield.gd").new()
	game.progress.player_placed_beds = true
	# The shared stash stores canonical components. Do not offer an alias of the same stack.
	for id: String in funds.items.keys():
		if funds.Items.part_id(funds.items[id].legacy_part) != id:
			funds.items.erase(id)
	_generate_habitat(game.progress.structures)
	barrier = Forest.new()
	add_child(barrier)
	barrier.bind(state, false) # Movement boundary only; complete trees present the edge.
	construction = Build.new(barrier)
	_project_inventory(game.progress.structures)
	var profile := Art.profile(0)
	material = Surface.material(state.terrain, state.layout, Seed, SavedGarden.FRONTIER_RADIUS, Spacing)
	material.set_shader_parameter("art_mode", 1)
	material.set_shader_parameter("garden_frontier", true)
	material.set_shader_parameter("scenic_cover", Vector3(0.10, 0.89, 0.01))
	material.set_shader_parameter("botanical_ground", profile.ground)
	material.set_shader_parameter("botanical_water", profile.water)
	Surface.plane(self, material, 92.0)
	_features = Surface.Features.new()
	add_child(_features)
	_refresh_revealed_props()
	forest = Canopy.new()
	add_child(forest)
	forest.configure(barrier.visible_outline)
	base_rim = state.enclosure_support()
	_update_rim()
	heart = Heart.new()
	heart.sculpt_only = true
	add_child(heart)
	stage.heart_tree = heart
	stage.heart_size = 1.0 # Imported sculpt uses its authored scale during growth cues.
	heart.set_sculpt(true)
	roots = Node3D.new()
	add_child(roots)
	growth_preview = MeshInstance3D.new()
	growth_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var highlight := StandardMaterial3D.new()
	highlight.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	highlight.cull_mode = BaseMaterial3D.CULL_DISABLED
	highlight.no_depth_test = true
	highlight.albedo_color = Color("#dfbd5860")
	growth_preview.material_override = highlight
	add_child(growth_preview)
	add_child(gate_art)
	gate_art.position=landmark("wilds_entrance")
	StructureArt.gate(gate_art)
	stage.build_gate_swirl(gate_art.get_node("Restored"),Vector3.ZERO)
	add_child(infrastructure)
	add_child(coverage_preview)
	add_child(placement_overlay)
	visibility_changed.connect(func():
		if not visible and not build_kind.is_empty(): _cancel_placement())
	var coverage_tint := StandardMaterial3D.new()
	coverage_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	coverage_tint.no_depth_test = true
	coverage_preview.material_override = coverage_tint
	_initialize_controls()
	if not game.progress.garden_development.is_empty():
		_restore_development(game.progress.garden_development)
	show_heart_stage(game.progress.heart.phase(game.progress) if game.multiplayer.is_server() else 0,false)
	_refresh_root_views()
	_refresh_structure_views()
	game.settings_dialog.applied.connect(_apply_ambient)
	_apply_ambient()
	barrier.begin_shape(state.outline, state.outline)
	barrier.update_shape(1.0)
	_update_rim()
	if game.progress.garden_development_error.is_empty():
		game.progress.garden_development = _capture_development()


func show_heart_stage(index: int, animate := true) -> void:
	var id := "living_archive"
	# Construction and Heart details arrive independently on guests.
	var established: bool = index > 0 and game.heart_awakened()
	if not stage.has_meta("garden_growth_phase"):
		if not established: _opening_gate_revealed = false
		StructureArt.set_gate(gate_art,established and not _waiting_for_gate_reveal())
	if established != facilities_visible or not gate_art.has_meta("initialized"):
		gate_art.set_meta("initialized",true)
		facilities_visible = established
		if established and not stage.heart_stations.has(id):
			stage.heart_stations[id]=preload("res://heart_visuals.gd").station(stage,id,stage.HEART_STATIONS[id])
		if stage.heart_stations.has(id): stage.heart_stations[id].visible=established
	if heart.stage != index:
		heart.show_stage(index,animate)
		fitted_frontiers.clear()
		for i in mini(network.size(),roots.get_child_count()):
			var plan:=Roots.attached(network[i],index,fitted_frontiers)
			fitted_frontiers.append(plan)
			var root: MeshInstance3D=roots.get_child(i)
			root.mesh=Roots.mesh(plan)
			Roots.bark_stage(root.material_override,index)
		_refresh_connections()

func _waiting_for_gate_reveal() -> bool:
	if _opening_gate_revealed: return false
	var peer: int = game.local_player_id()
	if game.multiplayer.is_server():
		return preload("res://garden_growth_service.gd").awakening_active(game,peer)
	var pending: Array = game.players.get(peer,{}).get("garden_interactions",{}).get("growth",{}).get("pending",[])
	return not pending.is_empty() and pending[0].get("kind","")=="awakening"


# Only the initiating viewer stages the already committed canonical layout.
const OPENING_ORDER = preload("res://garden_infrastructure_view.gd").STARTER_ORDER

func opening_model(id: int) -> Node3D:
	if id == -2: return gate_art
	if id == -1: return stage.heart_stations.get("living_archive")
	if id == 4: return structure_nodes.get("4")
	return stage.rendered_beds.get(id-1,{}).get("node")

func opening_frame(seconds: float) -> void:
	var phase := 0 if seconds<1.65 else 1
	stage.set_meta("garden_growth_phase",phase)
	var changed := heart.stage != phase
	show_heart_stage(phase)
	if opening_roots.is_empty() or changed:
		for id: int in OPENING_ORDER:
			if not infrastructure.starter_plans.has(id):continue
			var limb: MeshInstance3D=opening_roots.get(id)
			if limb==null:
				limb=MeshInstance3D.new()
				var bark:=ShaderMaterial.new()
				bark.shader=Bark
				bark.set_shader_parameter("growing_root",true)
				bark.set_shader_parameter("living",true)
				Ambient.configure(bark,"root",ambient_values)
				limb.material_override=bark
				add_child(limb)
				opening_roots[id]=limb
			limb.mesh=Roots.mesh(infrastructure.starter_plans[id])
			Roots.bark_stage(limb.material_override,phase)
	infrastructure.layers=0
	infrastructure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var start_times: Array[float]=[]
	for i in OPENING_ORDER.size():
		var id: int=OPENING_ORDER[i]
		var start:=2.1+i*.70
		var plan: Dictionary=infrastructure.starter_plans.get(id,{})
		var junction: Dictionary=plan.get("connection",{})
		if fitted_frontiers.is_empty() and not junction.is_empty() and junction.parent>=0 and junction.parent<start_times.size():
			var parent: Dictionary=infrastructure.starter_plans[OPENING_ORDER[junction.parent]]
			var parent_length:=Roots._arc_length(parent.main,parent.main.size()-1)
			var arrival:=Roots.MAIN_REVEAL*Roots._arc_length(parent.main,junction.index)/maxf(.001,parent_length)
			start=maxf(start,start_times[junction.parent]+1.40*arrival)
		start_times.append(start)
		var growth:=clampf((seconds-start)/1.40,0.,1.)
		var formation:=smoothstep(start+1.36,start+1.95,seconds)
		var limb: MeshInstance3D=opening_roots.get(id)
		if limb!=null:
			limb.visible=growth>0.
			limb.material_override.set_shader_parameter("root_progress",growth)
			limb.material_override.set_shader_parameter("heart_opacity",heart.trunk_opacity)
		if id == -2:
			StructureArt.set_gate(gate_art,formation>.5)
			continue
		var model:=opening_model(id)
		if is_instance_valid(model):
			model.visible=formation>.001
			model.scale=Vector3.ONE*maxf(.001,formation)
	heart.reclaim_light(exp(-pow((seconds-1.68)/.47,2.))*1.4)

func finish_opening() -> void:
	stage.remove_meta("garden_growth_phase")
	_opening_gate_revealed = true
	show_heart_stage(1,false)
	for id: int in OPENING_ORDER:
		var model:=opening_model(id)
		if is_instance_valid(model):
			model.visible=true
			model.scale=Vector3.ONE
	for limb: MeshInstance3D in opening_roots.values(): limb.free()
	opening_roots.clear()
	infrastructure.layers=1
	infrastructure.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	heart.reclaim_light(0.)

func planar(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)

func world(at: Vector2) -> Vector3:
	return Vector3(at.x, 0, at.y)

func landmark(id: String) -> Vector3:
	return world(state.landmarks[id].center)

func return_position() -> Vector3:
	var route: PackedVector2Array = state.layout.paths[0].spine
	for point in route:
		if point.distance_to(planar(landmark("wilds_entrance"))) >= 1.5 and barrier.walkable(point):
			return world(point)
	return landmark("wilds_entrance")

func station_position(id: String) -> Vector3:
	if id=="living_archive":return stage.HEART_STATIONS[id] if game.heart_awakened() else Vector3.INF
	return world(construction.records[station_ids[id]].at) if station_ids.has(id) else Vector3.INF

func bed_position(index: int) -> Vector3:
	return world(construction.records[bed_ids[index]].at) if bed_ids.has(index) else Vector3.INF

func bed_yaw(index: int) -> float:
	return -float(construction.records[bed_ids[index]].yaw) if bed_ids.has(index) else 0.0

func make_bed(index: int) -> Node3D:
	var bed := Node3D.new()
	bed.name = "CultivationBed"
	StructureArt.mount(bed,"bed")
	bed.position = bed_position(index)
	bed.rotation.y = bed_yaw(index)
	_bind_receiver(bed,"bed",bed_ids[index])
	_formation(bed,bed_ids[index])
	return bed

func display_bed_water(bed: Node3D, wet: bool) -> void:
	if bed.get_meta("wet_soil",false)==wet:return
	bed.set_meta("wet_soil",wet)
	StructureArt.set_wet(bed,wet)

func slide(from: Vector3, to: Vector3) -> Vector3:
	return world(barrier.move(planar(from), planar(to - from)))

func _make_station(id: String, art: String, world_position: Vector3, yaw: float) -> void:
	var instance := structure_nodes.get(id) as Node3D
	if instance == null:
		instance = Node3D.new()
		StructureArt.mount(instance,art)
		add_child(instance)
		structure_nodes[id] = instance
	instance.position = world_position
	instance.rotation.y = -yaw
	if art=="intake":
		StructureArt.fit_intake(instance,preload("res://garden_water.gd").intake_shore(state.layout.water,planar(world_position)))
	_bind_receiver(instance,StructureArt.key(art),int(id))
	_formation(instance,int(id))

func _refresh_revealed_props() -> void:
	# Covered scenery keeps its gameplay footprint in state.layout/occupied.
	# Only its presentation is filtered; new props appear as expansion exposes them.
	var visible_layout: Dictionary = state.layout.duplicate()
	var outline: PackedVector2Array = barrier.visible_outline
	visible_layout.plants = state.layout.plants.filter(func(plant): return Geometry2D.is_point_in_polygon(plant.center, outline))
	visible_layout.rocks = state.layout.rocks.filter(func(rock): return Geometry2D.is_point_in_polygon(rock.center, outline))
	var identities: Array = visible_layout.plants.map(func(plant): return plant.id)
	identities.append_array(visible_layout.rocks.map(func(rock): return rock.id))
	if identities == _shown_props:
		return
	_shown_props = identities
	_features.rebuild(visible_layout, Art.profile(0), 0)


func _update_rim(progress: float = 1.0) -> void:
	var packed := PackedFloat32Array()
	for i in barrier.starts.size():
		packed.append_array([barrier.starts[i].length(), barrier.finishes[i].length(), base_rim[i], 0.0])
	var image := Image.create_from_data(barrier.starts.size(), 1, false, Image.FORMAT_RGBAF, packed.to_byte_array())
	var perimeter := ImageTexture.create_from_image(image)
	material.set_shader_parameter("garden_perimeter", perimeter)
	material.set_shader_parameter("garden_reveal", progress)
	forest.set_boundary(image, progress)
	_refresh_revealed_props()

func available_here() -> bool:
	return _may_place() and game.at_heart(game.players[game.HOST])

func can_view_development() -> bool:
	if game.multiplayer.is_server():
		return available_here()
	return game.network_session.role() == "Guest" and remote_revision >= 0 and game.at_heart(game.players.get(game.local_player_id(), {}))

func open_offerings() -> void:
	if not available_here():
		game.tell(game.HOST, "Visit the Heart to offer shared parts.")
		return
	_refresh_parts()
	offering_dialog.present(funds, game.progress.heart.available_insight.bind(game.progress))

func _refresh_parts() -> void:
	for id: String in funds.items:
		var part: int = funds.items[id].legacy_part
		var player: Dictionary = game.players[game.HOST]
		funds.inventory[id] = game.progress.part_count(part)
		funds.reserved[id] = funds.inventory[id] - _shared_free(player, part)
	funds.garden_revision = layout_revision
	funds.inventory_revision += 1

func _shared_free(player: Dictionary, part: int) -> int:
	var others: int = game.LoadoutMaterials.shared_free(game, part, player)
	var personal: int = game.seed_reserve(player).parts[part]
	var reserved: int = maxi(0, game.LoadoutMaterials.demand(player, part) - personal)
	return maxi(0, others - reserved)

func contribute(quote: Dictionary) -> bool:
	if not available_here() or quote.is_empty() or not quote.get("items") is Dictionary:
		return false
	var accepted := _commit_development(func() -> bool:
		if quote.get("garden_revision", -1) != layout_revision or funds.quote(quote.items) != quote:
			return false
		layout_revision += 1
		funds.energy += int(quote.energy)
		return true, func() -> bool:
		var player: Dictionary = game.players[game.HOST]
		for id: String in quote.items:
			if _shared_free(player, funds.items[id].legacy_part) < int(quote.items[id]):
				return false
		for id: String in quote.items:
			game.progress.add_parts(funds.items[id].legacy_part, -int(quote.items[id]))
		game.progress.knowledge += int(quote.knowledge)
		game.Progress.Archive.activity(game.progress.archive,game.local_character.identity,{"energy":int(quote.energy)})
		return true)
	if accepted:
		Journal.event("interaction", "heart_contribution", {"parts": quote.items,
			"growth": quote.energy, "knowledge": quote.knowledge})
	_refresh_parts()
	return accepted

func clearing_tier() -> int:
	return game.progress.heart.clearing_bonus()

func expand(sector: int) -> bool:
	if not available_here() or clearing_tier() <= 0 or not plans.has(sector):
		return false
	var plan: Dictionary = plans[sector]
	var cost := funds.expansion_cost(plan, state.reclaimed_cells, clearing_tier())
	var outline := state.outline
	var number := state.revision + 1
	var accepted := _commit_development(func() -> bool:
		if funds.energy < cost or not state.apply(plan):
			return false
		funds.energy -= cost
		layout_revision += 1
		network.append(Roots.plan(state.roots[-1], heart.stage, state, network))
		return true, preload("res://garden_growth_state.gd").record_expansion.bind(game.progress, number, Garden.DIRECTIONS[sector]))
	if not accepted:
		return false
	Journal.event("interaction", "garden_expanded", {"sector": sector, "revision": state.revision, "energy_spent": cost})
	plans.clear()
	_animate_expansion(outline, _add_root(network[-1]))
	_refresh_connections()
	return true

func expansion_route(number: int) -> PackedVector3Array:
	if number < 1 or number > fitted_frontiers.size():
		return PackedVector3Array()
	return PackedVector3Array(fitted_frontiers[number - 1].main)

func _animate_expansion(previous_outline: PackedVector2Array, root: MeshInstance3D) -> void:
	barrier.begin_shape(previous_outline, state.outline)
	barrier.update_shape(0.0)
	_update_rim(0.0)
	var shader := root.material_override as ShaderMaterial
	shader.set_shader_parameter("growing_root", true)
	shader.set_shader_parameter("root_progress", 0.0)
	reveal = create_tween()
	reveal.tween_method(func(t: float):
		shader.set_shader_parameter("root_progress", t)
		reclaim_glow = sin(t * PI)
		heart.reclaim_light(reclaim_glow)
		material.set_shader_parameter("garden_reveal", t)
		forest.set_reveal(t)
		barrier.update_shape(t)
		_refresh_revealed_props(), 0.0, 1.0, RECLAIM_SECONDS)
	reveal.finished.connect(func(): reveal = null)

func snapshot() -> Dictionary:
	sync_inventory()
	var revision := layout_revision + inventory_revision
	if geometry.get("revision", -1) != revision:
		geometry = {"revision":revision,"outline":state.outline,"owned":state.owned.duplicate(),
			"growth":state.expansion_history.duplicate(),"roots":network.duplicate(true),
			"inventory":game.progress.structures.duplicate(true),"cultivation_research":game.progress.heart.unlocked.duplicate()}

	var tier := clearing_tier()
	if geometry.get("tier", -1) != tier:
		geometry.tier = tier
		geometry.frontiers = []
		if tier > 0:
			for proposal in state.frontier_options():
				geometry.frontiers.append([Garden.DIRECTIONS[proposal.sector], funds.expansion_cost(proposal, state.reclaimed_cells, tier)])
	return {"layout": geometry, "energy": funds.energy}

func receive_snapshot(snapshot_data: Dictionary) -> void:
	if game.multiplayer.is_server():
		return
	var layout: Dictionary = snapshot_data.get("layout", {})
	var incoming: int = layout.get("revision", -1)
	if incoming < remote_revision or not layout.get("outline") is PackedVector2Array:
		return
	if incoming != remote_revision:
		_apply_layout(layout)
		remote_revision = incoming
	remote_development = snapshot_data
	if development_dialog.visible and (incoming != last_review_revision or funds_on_review != snapshot_data.get("energy",-1)):
		_refresh_guest_review()

func _apply_layout(layout: Dictionary) -> void:
	var inventory: Dictionary = layout.inventory
	if habitat_beds != int(inventory.get("legacy_prop_beds",3)) or legacy_clearing != bool(inventory.legacy_clearing):
		_generate_habitat(inventory)
		barrier.bind(state,false)
		construction._revision = -1
		base_rim = state.enclosure_support()
	var previous_outline := state.outline
	var live_expansion: bool = remote_revision >= 0 and layout.growth.size() == state.revision + 1
	var growth_changed: bool = remote_revision < 0 or layout.growth.size() != state.revision
	state.outline = layout.outline
	state.owned = layout.owned.duplicate()
	state.expansion_history.assign(layout.growth)
	state.revision = state.expansion_history.size()
	if growth_changed:
		if reveal != null:
			reveal.kill()
			reveal = null
			roots.get_child(-1).material_override.set_shader_parameter("root_progress", 1.0)
			reclaim_glow = 0.0
			heart.reclaim_light(reclaim_glow)
		network.assign(layout.roots.duplicate(true))
		if live_expansion:
			_animate_expansion(previous_outline, _add_root(network[-1]))
		else:
			barrier.begin_shape(previous_outline, state.outline)
			barrier.update_shape(1.0)
			_update_rim()
			_refresh_root_views()
	_refresh_revealed_props()
	_project_inventory(inventory,layout.get("cultivation_research",[]))
	_refresh_structure_views()
	stage.plot_key = ""

func _refresh_guest_review() -> void:
	last_review_revision = remote_revision
	funds_on_review = remote_development.get("energy",-1)
	var lines := PackedStringArray(["The host manages Garden development.",
		"Growth Energy %d" % int(remote_development.get("energy", 0))])
	for frontier_data: Array in remote_development.get("layout", {}).get("frontiers", []):
		lines.append("%s frontier · %d energy" % frontier_data)
	var instances: Dictionary=remote_development.get("layout",{}).get("inventory",{}).get("instances",{})
	var groups:=_stored_groups(instances)
	lines.append("Inventory")
	for kind: String in Build.CATALOG:
		if groups.has(kind):lines.append(_stack_label(kind,groups[kind].size()))
	lines.append("Placed")
	for id: int in instances:
		var entry: Dictionary=instances[id]
		if not entry.placed:continue
		lines.append(_placed_name(entry))
		if Build.CATALOG[entry.kind].has("effect"): lines.append(_coverage_info(entry.kind,entry.at,entry))
	guest_review.text = "\n".join(lines)

func _placement_refusal(kind: String, id: int) -> String:
	if not _may_place(): return "The host manages construction in the Garden."
	var entry: Dictionary = game.progress.structures.instances.get(id,{})
	if not Build.CATALOG.has(kind) or entry.get("kind","") != kind: return "Choose an owned structure from Inventory or Placed."
	return ""

func _build_refusal(kind: String, target: Vector2, yaw: float, id: int) -> String:
	return _build_issue(kind,target,yaw,id).get("message", "")

func _build_issue(kind: String, target: Vector2, yaw: float, id: int, purchasing := false) -> Dictionary:
	var refusal := _purchase_refusal(kind) if purchasing else _placement_refusal(kind,id)
	if not refusal.is_empty(): return construction._issue(refusal)
	var moving := id if construction.records.has(id) else 0
	if target.is_finite() and is_finite(yaw):
		var footprint := construction.footprint(kind,target,yaw)
		for peer: int in game.players:
			var actor: Dictionary = game.players[peer]
			if peer!=game.HOST and not Participation.is_wild(actor) and Shapes.in_any([footprint],planar(actor.pos),Build.WALK_RADIUS):
				return construction._issue("Another player is standing in this footprint.", Shapes.disk("player", "player", planar(actor.pos), Build.WALK_RADIUS), 0.0)
	return construction.placement_issue(kind,target,yaw,planar(game.players[game.HOST].pos),moving)

func _may_place() -> bool:
	if not game.players.has(game.HOST) or not game.multiplayer.is_server() or not game.slot_claimed:
		return false
	var player: Dictionary = game.players[game.HOST]
	return game.progress.heart.awakened and not preload("res://garden_growth_service.gd").awakening_active(game,game.HOST) and not Participation.is_wild(player) and not PlayerLifecycle.fallen(player) and game.participation.travel_kind().is_empty() and reveal == null and game.persistence_session.can_simulate() and game.progress.garden_development_error.is_empty()

func sync_inventory() -> void:
	if not game.multiplayer.is_server() or not game.persistence_session.can_simulate(): return
	if inventory_revision == int(game.progress.structures.revision):
		if infrastructure._vital_radius!=_irrigation().radius("vital_roots"):_refresh_connections()
		return
	_project_inventory(game.progress.structures)
	_refresh_structure_views()
	stage.plot_key = ""

func _project_inventory(inventory: Dictionary, remote_research: Array = []) -> void:
	construction.records.clear()
	bed_ids.clear()
	station_ids.clear()
	for id: int in inventory.instances:
		var entry: Dictionary = inventory.instances[id]
		if not entry.placed: continue
		construction.records[id] = {"id":id,"kind":entry.kind,"at":entry.at,"yaw":entry.yaw,
			"footprint":construction.footprint(entry.kind,entry.at,entry.yaw)}
		if entry.kind=="bed": bed_ids[entry.slot]=id
		elif STATIONS.has(entry.kind): station_ids[STATIONS[entry.kind]]=id
	var blocker: Dictionary = state.landmarks["native_station_living_archive"]
	barrier.buildings.erase(blocker)
	has_starter_inventory = not inventory.instances.is_empty()
	if has_starter_inventory: barrier.buildings.append(blocker)
	construction._sync_obstacles()
	if game.multiplayer.is_server(): game.progress.irrigation.resolve(inventory,game.progress.heart.unlocked)
	else: remote_irrigation.resolve(inventory,remote_research)
	inventory_revision = inventory.revision

func _commit_structure(expected: int, change: Callable) -> bool:
	if not _may_place() or expected!=int(game.progress.structures.revision) or not game.persistence_session.can_write(): return false
	var result: Dictionary = game.apply_cultivation_change(change)
	if not Tx.committed(result.persistence) and not result.completed: return false
	if result.value != true: return false
	funds.energy = game.progress.garden_development.energy
	_project_inventory(game.progress.structures)
	_refresh_structure_views()
	stage.plot_key = ""
	Journal.event("interaction","garden_construction",{"revision":inventory_revision,"operation":change.get_method()})
	return true

func construct(kind: String, expected: int) -> bool:
	if not _purchase_refusal(kind).is_empty(): return false
	return _commit_structure(expected,func():
		_add_purchase(kind)
		return true)

func _purchase_refusal(kind: String) -> String:
	if not available_here(): return "Visit the Heart to construct a structure."
	var definition: Dictionary = Build.CATALOG.get(kind, {})
	if not definition.get("repeatable", false) or not game.progress.heart.has(definition.research):
		return "Choose an unlocked construction recipe."
	var cost: Dictionary = definition.cost
	if not game.Progress.Structures.valid_payment(cost) or not _affordable(cost):
		return "Not enough Growth Energy or materials for this structure."
	return ""

func _add_purchase(kind: String) -> int:
	var cost: Dictionary = Build.CATALOG[kind].cost
	_apply_payment(cost, -1)
	var id: int = game.Progress.Structures.add(game.progress.structures, kind, cost)
	game.Progress.Archive.activity(game.progress.archive, game.local_character.identity, {"built":1})
	return id

func _affordable(cost: Dictionary) -> bool:
	if game.progress.garden_development.get("energy",0) < cost.energy: return false
	for item: String in cost.materials:
		var part: int = game.Items.get_item(item).legacy_part
		if _shared_free(game.players[game.HOST],part) < cost.materials[item]: return false
	return true

func _apply_payment(cost: Dictionary, direction: int) -> void:
	game.progress.garden_development.energy += direction * int(cost.energy)
	for item: String in cost.materials:
		game.progress.add_parts(game.Items.get_item(item).legacy_part,direction * int(cost.materials[item]))

func _price(cost: Dictionary) -> String:
	var parts := PackedStringArray(["%d Growth Energy" % cost.energy])
	for item: String in cost.materials:
		parts.append("%d %s" % [cost.materials[item],game.Items.get_item(item).name])
	return ", ".join(parts)

func place(kind: String, target: Vector2, yaw: float, id: int = 0, expected := -1) -> bool:
	return _place_structure(kind, target, yaw, id, expected)

func _place_structure(kind: String, target: Vector2, yaw: float, id: int, expected: int, purchasing := false) -> bool:
	sync_inventory()
	if not is_finite(yaw): return false
	yaw = _resolve_yaw(yaw)
	var refusal: String = _build_issue(kind, target, yaw, id, purchasing).get("message", "")
	if not refusal.is_empty():
		if game.multiplayer.is_server(): game.tell(game.HOST, refusal)
		return false
	var previous: Dictionary = game.progress.structures.instances.get(id, {})
	if not purchasing and previous.placed and previous.at == target and previous.yaw == yaw: return false
	return _commit_structure(expected if expected >= 0 else inventory_revision, func():
		var placed_id := _add_purchase(kind) if purchasing else id
		var entry: Dictionary = game.progress.structures.instances[placed_id]
		var slot: int = entry.slot
		if kind == "bed" and slot == -1:
			slot = game.progress.plots.size()
			game.progress.plots.append(game.Progress.empty_plot())
		game.Progress.Structures.place(entry, target, yaw, slot)
		# Adding a purchased instance has already advanced the revision.
		if not purchasing: game.progress.structures.revision += 1
		return true)

func retire_structure(id: int, expected: int, deconstruct: bool) -> bool:
	if not available_here(): return false
	var entry: Dictionary = game.progress.structures.instances.get(id,{})
	if entry.is_empty() or (not entry.placed and not deconstruct): return false
	if _structure_contains_crop(entry):
		game.tell(game.HOST,"Harvest this crop before storing or deconstructing its bed.")
		return false
	if deconstruct and entry.paid.is_empty(): return false
	return _commit_structure(expected,func():
		if deconstruct:
			_apply_payment(entry.paid,1)
			game.progress.structures.instances.erase(id)
		else: entry.placed=false
		game.progress.structures.revision += 1
		return true)

func _structure_contains_crop(entry: Dictionary) -> bool:
	return entry.slot >= 0 and game.progress.plots[entry.slot].species >= 0

func _initialize_controls() -> void:
	offering_dialog = OfferView.new()
	offering_dialog.experimental_commit = contribute
	add_child(offering_dialog)
	development_dialog = AcceptDialog.new()
	development_dialog.theme = preload("res://root_ui.gd").make_theme()
	development_dialog.title = "Garden Development"
	development_dialog.ok_button_text = "Back to Garden"
	development_dialog.exclusive = true
	add_child(development_dialog)
	development_controls = ScrollContainer.new()
	development_controls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	development_controls.follow_focus = true
	development_dialog.add_child(development_controls)
	var controls := VBoxContainer.new()
	controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	development_controls.add_child(controls)
	guest_scroll = ScrollContainer.new()
	guest_scroll.custom_minimum_size = Vector2(440,280)
	development_dialog.add_child(guest_scroll)
	guest_review = Label.new()
	guest_review.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guest_review.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guest_scroll.add_child(guest_review)
	guest_scroll.hide()
	var offering_button := Button.new()
	offering_button.text = "Heart offerings"
	offering_button.pressed.connect(func():
		development_dialog.hide()
		open_offerings())
	controls.add_child(offering_button)
	management_tabs = TabContainer.new()
	controls.add_child(management_tabs)
	var inventory_tab := _tab("Inventory")
	inventory_picker = OptionButton.new()
	inventory_tab.add_child(inventory_picker)
	inventory_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inventory_tab.add_child(inventory_info)
	inventory_picker.item_selected.connect(func(_i): _show_inventory_info())
	build_button = _button(inventory_tab,"Place selected structure",func(): _place_selected(inventory_picker))
	inventory_refund_button = _button(inventory_tab,"Deconstruct one purchased structure…",func(): _confirm_refund(inventory_picker))
	var catalog_tab := _tab("Construct")
	construction_kind = OptionButton.new()
	var recipe_row := HBoxContainer.new()
	catalog_tab.add_child(recipe_row)
	construction_kind.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recipe_row.add_child(construction_kind)
	_add_recipe_preview(recipe_row)
	construct_quote = Label.new()
	construct_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	catalog_tab.add_child(construct_quote)
	var construction_actions := HFlowContainer.new()
	catalog_tab.add_child(construction_actions)
	construct_button = _button(construction_actions, "Construct and store", func():
		if construction_kind.selected >= 0 and construct(construction_kind.get_selected_metadata(), menu_revision):
			_refresh_build_choices())
	construct_place_button = _button(construction_actions, "Construct and place", func():
		if construction_kind.selected >= 0:
			_begin_construct_placement(_selected_kind(construction_kind), menu_revision))
	construct_place_button.theme_type_variation = &"PrimaryButton"
	construct_info = Label.new()
	construct_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	catalog_tab.add_child(construct_info)
	construction_kind.item_selected.connect(func(_index:int): _show_cost(construct_button))
	var placed_tab := _tab("Placed")
	building_picker = OptionButton.new()
	placed_tab.add_child(building_picker)
	placed_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	placed_tab.add_child(placed_info)
	placed_tab.add_child(sanctuary_mode)
	for label in ["Automatic care disabled","Standard Patient Bud","Enhanced Deep Pulse"]: sanctuary_mode.add_item(label)
	sanctuary_mode.item_selected.connect(func(index):
		configure_sanctuary(building_picker.get_selected_id(),["disabled","standard","enhanced"][index],menu_revision)
		_refresh_build_choices())
	building_picker.item_selected.connect(func(_index): _show_placed_info())
	_button(placed_tab,"Relocate for free",func(): _place_selected(building_picker))
	store_button = _button(placed_tab,"Store for free",func():
		if retire_structure(building_picker.get_selected_id(),menu_revision,false): _refresh_build_choices())
	dismantle_button = _button(placed_tab,"Deconstruct purchased structure…",func(): _confirm_refund(building_picker))
	var expansion_tab := _tab("Expansion")
	frontier_map = FrontierMap.new()
	expansion_tab.add_child(frontier_map)
	frontier_map.frontier_selected.connect(_preview_growth)
	review = Label.new()
	review.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	expansion_tab.add_child(review)
	grow = _button(expansion_tab, "Reclaim frontier", func():
		if expand(frontier_map.selected_sector):
			development_dialog.hide()
			game.tell(game.HOST, "%d clearings reclaimed · %d energy held." % [state.revision, funds.energy]))
	grow.theme_type_variation = &"PrimaryButton"
	grow.size_flags_horizontal = Control.SIZE_SHRINK_END
	management_tabs.tab_changed.connect(func(index: int):
		if not development_dialog.visible: return
		if management_tabs.get_tab_control(index) == expansion_tab:
			_preview_growth(frontier_map.selected_sector)
		else:
			growth_preview.mesh = null)
	refund_dialog = SalvageCard.new()
	development_dialog.add_child(refund_dialog)
	refund_dialog.confirmed.connect(_commit_refund_request)
	refund_dialog.canceled.connect(func(): refund_request.clear())
	development_dialog.visibility_changed.connect(func():
		if not development_dialog.visible:
			growth_preview.mesh = null
			refund_request.clear()
			refund_dialog.hide())

func _add_recipe_preview(row: Control) -> void:
	# Draw the catalogue mesh once per selection, in its own tiny world.
	var image := TextureRect.new()
	image.custom_minimum_size = Vector2(96,64)
	row.add_child(image)
	preview_viewport = SubViewport.new()
	preview_viewport.size = Vector2i(96,64)
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	image.add_child(preview_viewport)
	image.texture = preview_viewport.get_texture()
	var camera := Camera3D.new()
	preview_viewport.add_child(camera)
	camera.position = Vector3(1.7,2.3,3)
	camera.look_at(Vector3.ZERO)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.9
	preview_model = Node3D.new()
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-50,-30,0)
	light.light_energy=1.25
	preview_viewport.add_child(light)
	var environment:=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color("#d1d2bc")
	environment.environment.ambient_light_energy=.8
	preview_viewport.add_child(environment)
	preview_viewport.add_child(preview_model)

func _tab(title: String) -> VBoxContainer:
	var tab := VBoxContainer.new()
	tab.name = title
	management_tabs.add_child(tab)
	return tab

func _button(parent: Control, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _place_selected(picker: OptionButton) -> void:
	sync_inventory()
	if menu_revision!=inventory_revision:
		_refresh_build_choices();return
	var id := picker.get_selected_id()
	if picker==inventory_picker:
		var ids:=_stored_ids(_selected_kind(picker))
		if ids.is_empty():return
		id=ids[0]
	if not game.progress.structures.instances.has(id): return
	begin_placement(game.progress.structures.instances[id].kind,id)

func _confirm_refund(picker: OptionButton) -> void:
	sync_inventory()
	if menu_revision!=inventory_revision:
		_refresh_build_choices();return
	var id := picker.get_selected_id()
	if picker==inventory_picker:
		# A stack may include a free grant plus copies with different historical
		# receipts. Quote one actual paid member, never a free grant or averages.
		var paid:=_refundable_ids(_stored_ids(_selected_kind(picker)))
		if paid.is_empty():
			game.tell(game.HOST,"Free structures can be stored and redeployed, not refunded.")
			return
		id=paid[0]
	var entry: Dictionary = game.progress.structures.instances.get(id,{})
	if entry.is_empty(): return
	if entry.paid.is_empty():
		game.tell(game.HOST,"This free structure can be stored and redeployed.")
		return
	refund_request = {"id": id, "revision": menu_revision}
	refund_dialog.open(_building_name(id), _price(entry.paid), _structure_contains_crop(entry))

func _commit_refund_request() -> void:
	if refund_request.is_empty() or refund_dialog.get_ok_button().disabled: return
	var request := refund_request
	refund_request = {}
	if int(request.revision) != game.progress.structures.revision:
		game.tell(game.HOST, "Garden structures changed. Review the refund again.")
	else:
		retire_structure(request.id, request.revision, true)
	_refresh_build_choices()

func _show_cost(buy: Button) -> void:
	buy.disabled = construction_kind.selected < 0
	construct_place_button.disabled = buy.disabled
	construct_quote.visible = not buy.disabled
	if buy.disabled:
		var old=preview_model.get_node_or_null("StructureArt")
		if old!=null:old.free()
		preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		construct_info.text = "Research Cultivation Grounds for beds or Living Sprinklers for irrigation."
		return
	var kind: String = construction_kind.get_selected_metadata()
	StructureArt.replace(preview_model,kind)
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cost: Dictionary = Build.CATALOG[kind].cost
	construct_quote.text = "Cost: " + _price(cost)
	buy.disabled = not _purchase_refusal(kind).is_empty()
	construct_place_button.disabled = buy.disabled
	var held := PackedStringArray(["%d Growth Energy" % funds.energy])
	for item in cost.materials:
		var definition: Dictionary = game.Items.get_item(item)
		held.append("%d %s" % [_shared_free(game.players[game.HOST],definition.legacy_part),definition.name])
	construct_info.text = "Available: %s\nPlace on reclaimed dry ground with a clear approach." % ", ".join(held)
	construct_info.text += "\n" + _structure_summary(kind, false)
	construct_info.text += "\nConfirm a placement to pay for construction."

func _structure_summary(kind: String, include_price := true) -> String:
	var owned := 0
	var placed := 0
	for entry: Dictionary in game.progress.structures.instances.values():
		if entry.kind == kind:
			owned += 1
			placed += int(entry.placed)
	var summary := "%d owned, %d placed" % [owned,placed]
	var irrigation := _irrigation()
	if include_price and Build.CATALOG[kind].has("cost"):
		summary += "\nAdditional copy: " + _price(Build.CATALOG[kind].cost)
	if Build.CATALOG[kind].has("effect"):
		summary += "\n%s within %.1f m" % [_effect_text(kind),irrigation.radius(kind)]
		summary += "\nEffectiveness %s · Coverage %s" % [
			"improved" if irrigation.research.has(kind+"_effectiveness") else "base",
			"improved" if irrigation.research.has(kind+"_coverage") else "base"]
	return summary

func _show_inventory_info() -> void:
	var kind:=_selected_kind(inventory_picker)
	var ids:=_stored_ids(kind)
	build_button.disabled=ids.is_empty()
	build_button.text="Place selected structure" if ids.is_empty() else "Place " + _stack_label(kind,ids.size())
	inventory_refund_button.disabled=_refundable_ids(ids).is_empty()
	inventory_info.text = "No stored structures." if ids.is_empty() else "%d stored · %s" % [ids.size(),_structure_summary(kind)]

func _stored_groups(instances: Dictionary) -> Dictionary:
	var groups:={}
	for id: int in instances:
		var entry: Dictionary=instances[id]
		if not entry.placed:groups.get_or_add(entry.kind,[]).append(id)
	for ids: Array in groups.values():ids.sort()
	return groups

func _stored_ids(kind: String) -> Array:
	return _stored_groups(game.progress.structures.instances).get(kind,[])

func _refundable_ids(ids: Array) -> Array:
	return ids.filter(func(id):return not game.progress.structures.instances[id].paid.is_empty())

func _stack_label(kind: String,count: int) -> String:
	return Build.CATALOG[kind].name + (" ×%d" % count if count>1 else "")

func _selected_kind(picker: OptionButton) -> String:
	return str(picker.get_selected_metadata()) if picker.selected>=0 else ""

func configure_sanctuary(id: int, mode: String, expected: int) -> bool:
	if not available_here() or mode not in ["disabled","standard","enhanced"]: return false
	var entry: Dictionary = game.progress.structures.instances.get(id,{})
	if entry.get("kind")!="bud_sanctuary" or not entry.placed or entry.care_mode==mode: return false
	if mode=="enhanced" and not game.progress.heart.has("bud_sanctuary_effectiveness"): return false
	return _commit_structure(expected,func():
		entry.care_mode = mode
		game.progress.structures.revision += 1
		return true)

func _refresh_build_choices() -> void:
	sync_inventory()
	menu_revision = inventory_revision
	var selected_stack:=_selected_kind(inventory_picker)
	var selected_recipe:=_selected_kind(construction_kind)
	var selected_placed:=building_picker.get_selected_id()
	var groups:=_stored_groups(game.progress.structures.instances)
	inventory_picker.clear()
	building_picker.clear()
	for kind: String in Build.CATALOG:
		if not groups.has(kind):continue
		var ids: Array=groups[kind]
		inventory_picker.add_item(_stack_label(kind,ids.size()),ids[0])
		var index:=inventory_picker.item_count-1
		inventory_picker.set_item_metadata(index,kind)
		if kind==selected_stack:inventory_picker.select(index)
	for id: int in game.progress.structures.instances:
		var entry: Dictionary = game.progress.structures.instances[id]
		if not entry.placed:continue
		building_picker.add_item(_placed_name(entry),id)
		if id==selected_placed:building_picker.select(building_picker.item_count-1)
	construction_kind.clear()
	for kind: String in Build.CATALOG:
		var def: Dictionary = Build.CATALOG[kind]
		if def.get("repeatable",false) and game.progress.heart.has(def.research):
			construction_kind.add_item(def.name)
			construction_kind.set_item_metadata(construction_kind.item_count-1,kind)
			if kind==selected_recipe:construction_kind.select(construction_kind.item_count-1)
	_show_cost(construct_button)
	_show_inventory_info()
	_show_placed_info()

func open_development() -> void:
	build_return_pending = false
	if not game.multiplayer.is_server():
		if can_view_development():
			development_controls.hide()
			guest_scroll.show()
			_refresh_guest_review()
			development_dialog.popup_centered(Vector2i(470, 360))
		return
	if not available_here():
		game.tell(game.HOST, "Visit the Heart to manage Garden growth and construction.")
		return
	_cancel_placement()
	_refresh_frontier_map()
	guest_scroll.hide()
	development_controls.show()
	_refresh_build_choices()
	development_dialog.popup_centered(Vector2i(570, 480))
	management_tabs.get_tab_bar().grab_focus()

func _refresh_frontier_map() -> void:
	plans.clear()
	if clearing_tier() > 0:
		for proposal: Dictionary in state.frontier_options():
			plans[proposal.sector] = proposal
	var water: Array[PackedVector2Array] = []
	for feature: Dictionary in state.layout.water:
		water.append(Shapes.boundary(feature))
	var paths: Array[PackedVector2Array] = []
	for path: Dictionary in state.layout.paths:
		paths.append(path.spine)
	frontier_map.present(state.outline, plans, water, paths, state.landmarks.heart.center)
	_preview_growth(-1)

func _preview_growth(sector: int) -> void:
	var plan: Dictionary = plans.get(sector, {})
	var tier := clearing_tier()
	grow.disabled = true
	growth_preview.mesh = null
	if tier <= 0:
		review.text = "Research Reaching Roots to expand."
		return
	if plans.is_empty():
		review.text = "No more frontiers fit in this Garden."
		return
	if plan.is_empty():
		review.text = "Select a frontier on the map. %d Growth Energy held." % funds.energy
		return
	var cost := funds.expansion_cost(plan, state.reclaimed_cells, tier)
	var balance: int = funds.energy - cost
	var after := "%d Growth Energy left after reclaiming" % balance if balance >= 0 else "%d more Growth Energy needed" % -balance
	review.text = "%s frontier · %d usable hexes\n%d Growth Energy · %s" % [Garden.DIRECTIONS[sector], plan.cells.size(), cost, after]
	grow.disabled = balance < 0
	var points: PackedVector2Array = plan.new_area
	var triangles := Geometry2D.triangulate_polygon(points)
	if triangles.is_empty(): return
	var mesh_builder := SurfaceTool.new()
	mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in triangles:
		mesh_builder.add_vertex(world(points[index]) + Vector3.UP * 0.065)
	growth_preview.mesh = mesh_builder.commit()

func begin_placement(kind: String, moving: int = 0) -> void:
	var refusal := _placement_refusal(kind, moving)
	if not refusal.is_empty():
		game.tell(game.HOST, refusal)
		return
	_start_placement(kind, moving)

func _begin_construct_placement(kind: String, expected: int) -> void:
	sync_inventory()
	if expected != inventory_revision:
		_refresh_build_choices()
		return
	var refusal := _purchase_refusal(kind)
	if not refusal.is_empty():
		game.tell(game.HOST, refusal)
		_refresh_build_choices()
		return
	_start_placement(kind, 0, true)

func _start_placement(kind: String, moving: int, purchasing := false) -> void:
	development_dialog.hide()
	_cancel_placement()
	build_kind = kind
	build_moving = moving
	build_purchase = purchasing
	var entry: Dictionary = game.progress.structures.instances.get(moving, {})
	build_repeat = not purchasing and not entry.placed
	build_remaining = _stored_ids(kind).size() if build_repeat else 0
	build_revision = inventory_revision
	build_yaw = float(entry.get("yaw", 0.0))
	build_yaw = _resolve_yaw(build_yaw)
	build_camera_bounds = Shapes.shape("garden", "edge", barrier.visible_outline).bounds
	build_camera_center = build_camera_bounds.get_center()
	build_zoom = 1.0
	build_target = entry.at if construction.records.has(moving) else planar(game.players[game.HOST].pos) + Vector2(0,1.5)
	placement_overlay.begin(construction,moving)
	build_overlay_revision = inventory_revision
	build_preview_players = _placement_players()
	stage.focus(game.players[game.HOST].pos,false,0.0)
	_show_ghost()

func placement_active() -> bool:
	return not build_kind.is_empty()

func blocks_local_movement() -> bool:
	return placement_active() or build_return_pending or (development_dialog != null and development_dialog.visible)

## Orthographic framing uses the existing gameplay camera's right/up axes so
## both narrow windows and large asymmetric reclaimed Gardens fit at entry.
func placement_camera(delta: float) -> Dictionary:
	if not placement_active(): return {}
	if not _may_place():
		_cancel_placement()
		return {}
	var right := Vector3.UP.cross(BUILD_VIEW_OFFSET).normalized()
	var up := BUILD_VIEW_OFFSET.normalized().cross(right)
	var aspect: float = stage.camera.get_viewport().get_visible_rect().size.aspect()
	var center := world(build_camera_bounds.get_center())
	var width := 0.0
	var height := 0.0
	for at: Vector2 in barrier.visible_outline:
		var offset := world(at)-center
		width = maxf(width,absf(offset.dot(right)))
		height = maxf(height,absf(offset.dot(up)))
	var fit := maxf(16.5, maxf(width*2.0/maxf(aspect,0.1),height*2.0)+4.0)
	var size := maxf(8.0,fit*build_zoom)
	# Arrow keys/D-pad move the ghost, not the camera. WASD/left stick pan.
	var motion := Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	for device in Input.get_connected_joypads():
		var stick := Vector2(Input.get_joy_axis(device,JOY_AXIS_LEFT_X),Input.get_joy_axis(device,JOY_AXIS_LEFT_Y))
		if stick.length() > 0.2: motion += stick
	motion = motion.limit_length()
	if delta > 0 and not motion.is_zero_approx():
		build_camera_center += planar(right*motion.x-up*motion.y).normalized()*motion.length()*size*0.55*delta
		_clamp_build_camera()
	return {"target":world(build_camera_center),"size":size,"distance_scale":maxf(1.0,size/16.5)}

func _clamp_build_camera() -> void:
	build_camera_center = build_camera_center.clamp(build_camera_bounds.position,build_camera_bounds.end)

func _ground_pointer(screen: Vector2) -> Vector2:
	var origin: Vector3 = stage.camera.project_ray_origin(screen)
	var ray: Vector3 = stage.camera.project_ray_normal(screen)
	return planar(origin - ray * origin.y / ray.y) if absf(ray.y)>0.0001 else Vector2.INF

func refresh_placement_pointer() -> void:
	if not placement_active(): return
	if build_pointer and not build_dragging:
		var at := _ground_pointer(get_viewport().get_mouse_position())
		if at.is_finite() and not at.is_equal_approx(build_target):
			build_target = at
			_show_ghost()
			return
	if build_overlay_revision != inventory_revision or build_preview_players != _placement_players():
		_show_ghost()

func _placement_players() -> Dictionary:
	# Refresh a stationary pointer only when a character enters/leaves the
	# footprint, not on every frame of an unrelated guest's movement.
	var present := {}
	if not build_target.is_finite(): return present
	var area := construction.footprint(build_kind,build_target,build_yaw)
	for peer: int in game.players:
		var actor: Dictionary = game.players[peer]
		if not Participation.is_wild(actor) and (peer == game.HOST or Shapes.in_any([area],planar(actor.pos),Build.WALK_RADIUS)):
			present[peer] = actor.pos
	return present

func _confirm_placement() -> void:
	if not build_target.is_finite(): return
	build_yaw=_resolve_yaw(build_yaw)
	if not _place_structure(build_kind, build_target, build_yaw, build_moving, build_revision, build_purchase):
		if not _may_place() or not game.persistence_session.can_write():_cancel_placement()
		else:_show_ghost()
		return
	# The next member cannot be selected until the prior placement has
	# committed. Do not keep placing when recovery/cleanup blocks writes.
	if not _may_place() or not game.persistence_session.can_write():
		_cancel_placement()
		return
	if build_repeat:
		var remaining:=_stored_ids(build_kind)
		if not remaining.is_empty():
			build_moving=remaining[0]
			build_remaining=remaining.size()
			build_revision=inventory_revision
			# Keep the camera, cursor, yaw and ghost. Rebuild the footprint
			# preview for the new committed layout and next owned instance.
			_show_ghost()
			return
	_return_to_build("Structure constructed and placed." if build_purchase else "Structure placed. Choose another in Build.")

func _return_to_build(message: String) -> void:
	_cancel_placement()
	if not game.persistence_session.can_simulate():return
	game.tell(game.HOST,message)
	if available_here() and game.persistence_session.can_write():
		build_return_pending=true
		open_development.call_deferred()

func build_input(event: InputEvent) -> bool:
	if build_kind.is_empty():
		if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
			if can_view_development() and not development_dialog.visible and not game.ui.is_overlay_open():
				open_development()
				return true
		return false
	var right_click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT
	if not event.is_action_pressed("session_menu") and not event.is_action_pressed("ui_cancel") and not right_click:
		if event is InputEventKey or event is InputEventJoypadButton:
			placement_input(event)
			return true # Other gameplay/menu shortcuts cannot interrupt placement.
		if (event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]) or (event is InputEventMouseMotion and build_dragging):
			return placement_input(event) # Release drag even over HUD controls.
		return false
	_return_to_build("Placement cancelled.")
	return true

func placement_input(event: InputEvent) -> bool:
	if build_kind.is_empty():
		return false
	for direction: String in ["ui_left","ui_right","ui_up","ui_down"]:
		if event.is_action_pressed(direction,true):
			build_pointer = false
			if not build_target.is_finite(): build_target = planar(game.players[game.HOST].pos)
			build_target += {"ui_left":Vector2.LEFT,"ui_right":Vector2.RIGHT,"ui_up":Vector2.UP,"ui_down":Vector2.DOWN}[direction] * 0.25
			_show_ghost()
			return true
	if event.is_action_pressed("ui_accept"):
		_confirm_placement()
		return true
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		build_yaw += deg_to_rad(15.0) * (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1)
		_show_ghost()
		return true
	if event is InputEventKey and event.pressed and event.physical_keycode in [KEY_Q, KEY_E]:
		build_yaw += deg_to_rad(15.0) * (1 if event.physical_keycode == KEY_E else -1)
		_show_ghost()
		return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
		build_dragging = event.pressed
		build_pointer = false
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		build_zoom = clampf(build_zoom * (0.85 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.18),0.35,1.15)
		stage.focus(game.players[game.HOST].pos,false,0.0)
		return true
	if event is InputEventMouseMotion and build_dragging:
		build_camera_center += _ground_pointer(event.position-event.relative)-_ground_pointer(event.position)
		_clamp_build_camera()
		stage.focus(game.players[game.HOST].pos,false,0.0)
		return true
	if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		build_pointer = true
		build_target = _ground_pointer(event.position)
		_show_ghost()
		if event is InputEventMouseButton: _confirm_placement()
		return true
	return false

func _show_ghost() -> void:
	if build_kind.is_empty() or not build_target.is_finite():
		return
	if ghost == null:
		ghost = Node3D.new()
		StructureArt.mount(ghost,build_kind)
		add_child(ghost)
		ghost_tint = StandardMaterial3D.new()
		ghost_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		StructureArt.tint_preview(ghost,ghost_tint)
	build_yaw=_resolve_yaw(build_yaw)
	ghost.position = world(build_target) + Vector3.UP * 0.05
	ghost.rotation.y = -build_yaw
	if build_kind=="intake":StructureArt.fit_intake(ghost,preload("res://garden_water.gd").intake_shore(state.layout.water,build_target))
	if build_overlay_revision != inventory_revision:
		placement_overlay.begin(construction,build_moving)
		build_overlay_revision = inventory_revision
	var issue := _build_issue(build_kind, build_target, build_yaw, build_moving, build_purchase)
	if build_revision != inventory_revision:
		issue = construction._issue("Structure inventory changed. Cancel and select it again.")
	build_preview_players = _placement_players()
	var refusal: String = issue.get("message", "")
	placement_overlay.preview(construction,build_kind,build_target,build_yaw,issue)
	ghost_tint.albedo_color = Color("#74e2b299") if refusal.is_empty() else Color("#ec8a78bb")
	var instruction := "Click or Accept to place · Q/E or bumpers rotate" if refusal.is_empty() else refusal
	if Build.CATALOG[build_kind].has("effect"):
		var irrigation := _irrigation()
		coverage_preview.mesh = preload("res://garden_infrastructure_view.gd").preview(build_target,irrigation.bed_centers,irrigation.beds_in_range(build_target,build_kind),irrigation.radius(build_kind))
		var entry: Dictionary = game.progress.structures.instances.get(build_moving,{})
		var inactive: bool = (build_kind=="sprinkler" and not irrigation.supplied) or (build_kind=="bud_sanctuary" and entry.get("care_mode","disabled")=="disabled")
		var color := Color("#c39c72") if inactive else Color("#8edfd3")
		coverage_preview.material_override.albedo_color = Color("#ec8a78") if not refusal.is_empty() else color
		instruction += " | " + _coverage_info(build_kind,build_target,entry)
	var remaining_hint := "%s · %d remaining\n" % [Build.CATALOG[build_kind].name,build_remaining] if build_repeat and build_revision==inventory_revision else ""
	if build_purchase:
		remaining_hint = "%s · %s\n" % [Build.CATALOG[build_kind].name, _price(Build.CATALOG[build_kind].cost)]
	game.tell(game.HOST, remaining_hint + instruction + " · Arrows/D-pad aim · WASD/stick or middle-drag pan · Wheel zoom · Esc returns to Build.\n" + BUILD_LEGEND)

func _cancel_placement() -> void:
	placement_overlay.finish()
	coverage_preview.mesh = null
	build_kind = ""
	build_moving = 0
	build_purchase = false
	build_repeat = false
	build_remaining = 0
	build_target = Vector2.INF
	build_yaw = 0.0
	build_dragging = false
	build_pointer = false
	build_overlay_revision = -1
	build_preview_players.clear()
	if ghost != null:
		ghost.queue_free()
		ghost = null

func _building_name(id: int) -> String:
	var entry: Dictionary = game.progress.structures.instances[id]
	return _placed_name(entry) if entry.placed else Build.CATALOG[entry.kind].name

func _placed_name(entry: Dictionary) -> String:
	if entry.kind=="bed":
		return "Starting bed %d" % (entry.slot+1) if entry.slot in [0,1,2] else "Cultivation bed · bed %d" % (entry.slot+1)
	var name_text: String=Build.CATALOG[entry.kind].name
	# Placed instances still need individual selection for relocation/care.
	# Use their world location rather than an internal inventory identity.
	return "%s · (%.1f, %.1f)" % [name_text,entry.at.x,entry.at.y] if Build.CATALOG[entry.kind].get("repeatable",false) else name_text

func _capture_development() -> Dictionary:
	return {"version": SavedGarden.VERSION, "seed": Seed, "radius": Radius, "spacing": Spacing,
		"layout_revision": layout_revision, "revision": state.revision, "outline": state.outline.duplicate(),
		"owned": state.owned.duplicate(), "growth": state.expansion_history.duplicate(),
		"reclaimed_cells": state.reclaimed_cells, "root_paths": state.roots.duplicate(true),
		"roots": network.duplicate(true),
		"energy": funds.energy}

func _restore_development(saved: Dictionary) -> void:
	# Only validated save projections or our own synchronous savepoints reach here.
	state.outline = saved.outline.duplicate()
	state.owned = saved.owned.duplicate()
	state.expansion_history.assign(saved.growth)
	state.revision = saved.revision
	state.reclaimed_cells = saved.reclaimed_cells
	state.roots.assign(saved.root_paths.duplicate(true))
	network.assign(saved.roots.duplicate(true))
	state.refresh_owned_cells()
	layout_revision = saved.layout_revision
	funds.energy = saved.energy
	geometry.clear()

func _commit_development(change: Callable, progress_change := Callable()) -> bool:
	# Prepare synchronously, then restore live owners BEFORE attempting durability.
	# No node, UI, network or animation changes occur until the save is committed.
	var before := _capture_development()
	var changed: bool = change.call()
	var after := _capture_development()
	_restore_development(before)
	if not changed or not SavedGarden.refusal(after).is_empty():
		return false
	var result := Tx.run_gameplay(game, Tx.Scope.GARDEN, func() -> bool:
		if progress_change.is_valid() and progress_change.call() != true:
			return false
		game.progress.garden_development = after.duplicate(true)
		return true)
	var accepted: bool = (result.completed or Tx.committed(result.persistence)) and result.value == true
	if accepted:
		_restore_development(after)
	else:
		Journal.event("persistence", "garden_development_save_refused", {"revision": before.layout_revision})
	return accepted

func _irrigation() -> RefCounted:
	return game.progress.irrigation if game.multiplayer.is_server() else remote_irrigation

func connection_sites() -> Dictionary:
	var sites := construction.records.duplicate()
	if has_starter_inventory:
		for site in [[-1,stage.HEART_STATIONS.living_archive],[-2,landmark("wilds_entrance")]]:
			var target := planar(site[1])
			sites[site[0]]={"kind":"landmark","at":target,"yaw":0.,"footprint":Shapes.disk("site","station",target,.55)}
	return sites

func _refresh_connections() -> void:
	var irrigation=_irrigation()
	infrastructure.sync_layout(connection_sites(),state,heart.stage,fitted_frontiers,irrigation.supplied,game.multiplayer.is_server() or remote_revision>=0,irrigation.radius("vital_roots"))
	_refresh_receivers()

static func _resolve_yaw(yaw:float)->float:
	return posmod(roundi(yaw/(PI/12.)),24)*PI/12.

func _bind_receiver(model:Node3D,kind:String,id:int)->void:
	StructureArt.receiver(model,kind,infrastructure.receivers.get(id,{}),ambient_values,game.app_settings.values.get("ambient_motion",true),heart.trunk_opacity)

func _formation(model:Node3D,id:int)->void:
	if heart.stage==0 or stage.has_meta("garden_growth_phase") or not infrastructure.growing_ids.has(id):return
	if infrastructure._growth==null or not infrastructure._growth.is_running():return
	var art:Node3D=model.get_node_or_null("StructureArt")
	if art==null or art.get_meta("formation_revision",-1)==infrastructure.growth_revision:return
	if not art.is_inside_tree():
		model.tree_entered.connect(func():_formation.call_deferred(model,id),CONNECT_ONE_SHOT)
		return
	art.set_meta("formation_revision",infrastructure.growth_revision)
	var previous:Tween=art.get_meta("formation_tween") if art.has_meta("formation_tween") else null
	if previous!=null:previous.kill()
	art.scale=Vector3.ONE*.001
	var tween:=art.create_tween()
	art.set_meta("formation_tween",tween)
	tween.tween_interval(.67)
	tween.tween_property(art,"scale",Vector3.ONE,.24)

func _refresh_receivers()->void:
	for id in structure_nodes:
		var record:Dictionary=construction.records.get(int(id),{})
		if not record.is_empty():_bind_receiver(structure_nodes[id],record.kind,int(id))
	for slot in bed_ids:
		var model:Node3D=stage.rendered_beds.get(slot,{}).get("node")
		if is_instance_valid(model):_bind_receiver(model,"bed",bed_ids[slot])
	if gate_art.is_inside_tree():_bind_receiver(gate_art,"garden_gate",-2)
	var archive:Node3D=stage.heart_stations.get("living_archive")
	if is_instance_valid(archive):_bind_receiver(archive,"living_archive",-1)

func _effect_text(kind: String) -> String:
	var value: float = _irrigation().strength(kind)
	match kind:
		"sprinkler": return "Watering x%.2f" % value
		"pollination_bloom": return "%d seeds per seed harvest" % int(value)
		"nursery": return "%d familiarity per harvest" % int(value)
		"vital_roots": return "Growth x%.2f" % value
		"refinement_grove": return "+%d percentage points of refinement" % roundi(value*100)
		"bud_sanctuary": return "Standard or enhanced bud care" if value>=2 else "Standard bud care"
	return ""

func _coverage_info(kind: String, at: Vector2, entry: Dictionary) -> String:
	var irrigation := _irrigation()
	var labels := PackedStringArray()
	for slot: int in irrigation.beds_in_range(at,kind): labels.append(str(slot+1))
	var status := ""
	if kind=="sprinkler": status = "Water supplied" if irrigation.supplied else "Inactive: place a Water Intake"
	if kind=="bud_sanctuary": status = "Automatic care "+str(entry.get("care_mode","disabled"))
	return "%s within %.1f m | %s Beds: %s" % [_effect_text(kind),irrigation.radius(kind),status,", ".join(labels) if not labels.is_empty() else "none"]

func _show_placed_info() -> void:
	var entry: Dictionary = game.progress.structures.instances.get(building_picker.get_selected_id(),{})
	placed_info.text = "" if entry.is_empty() else _structure_summary(entry.kind)
	if not entry.is_empty() and Build.CATALOG[entry.kind].has("effect"):
		placed_info.text += "\n"+_coverage_info(entry.kind,entry.at,entry)
	sanctuary_mode.visible = entry.get("kind")=="bud_sanctuary"
	if sanctuary_mode.visible:
		sanctuary_mode.set_item_disabled(2,not game.progress.heart.has("bud_sanctuary_effectiveness"))
		sanctuary_mode.select(["disabled","standard","enhanced"].find(entry.care_mode))

func _refresh_structure_views() -> void:
	_refresh_connections()
	var present := {}
	for id: int in construction.records:
		var record: Dictionary = construction.records[id]
		if record.kind=="bed": continue
		present[str(id)] = true
		_make_station(str(id), Build.CATALOG[record.kind].art, world(record.at), record.yaw)
	for id: String in structure_nodes.keys():
		if not present.has(id):
			StructureArt.release_receivers(structure_nodes[id])
			structure_nodes[id].free()
			structure_nodes.erase(id)

func _refresh_root_views() -> void:
	fitted_frontiers.clear()
	for child in roots.get_children():
		child.free()
	for plan: Dictionary in network:
		_add_root(plan)

func _add_root(plan: Dictionary) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	var fitted := Roots.attached(plan,heart.stage,fitted_frontiers)
	fitted_frontiers.append(fitted)
	root.mesh = Roots.mesh(fitted)
	var shader := ShaderMaterial.new()
	shader.shader = Bark
	Roots.bark_stage(shader,heart.stage)
	shader.set_shader_parameter("heart_opacity",heart.trunk_opacity)
	shader.set_shader_parameter("living",game.app_settings.values.get("ambient_motion",true))
	Ambient.configure(shader,"root",ambient_values)
	root.material_override = shader
	roots.add_child(root)
	return root


func set_ambient_tuning(values: Dictionary) -> void:
	if ambient_values == values: return
	ambient_values = values.duplicate()
	_apply_ambient()

func _apply_ambient() -> void:
	var moving: bool=game.app_settings.values.get("ambient_motion",true)
	heart.set_opacity(game.app_settings.values.get("heart_opacity",1.),game.app_settings.values.get("canopy_opacity",1.))
	infrastructure.set_root_opacity(heart.trunk_opacity)
	heart.apply_scar_ambient(ambient_values,moving)
	infrastructure.apply_ambient(ambient_values,moving)
	_refresh_receivers()
	for root in roots.get_children():
		root.material_override.set_shader_parameter("heart_opacity",heart.trunk_opacity)
		root.material_override.set_shader_parameter("living",moving and ambient_values.get("heart.intensity",Ambient.CONTROLS["heart.intensity"][0])>0.)
		Ambient.configure(root.material_override,"root",ambient_values)
