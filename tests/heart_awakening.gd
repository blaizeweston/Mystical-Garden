extends "res://tests/garden_layout_persistence.gd"

const Growth = preload("res://garden_growth_service.gd")
const Progress = preload("res://progress.gd")

func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		quit(1)
		return
	var game := await world(true,false)
	if game==null: quit(1);return
	var g: RefCounted=game.progress
	var garden=game.stage.experimental_garden
	game._process(.016)
	check(not g.heart.awakened and g.heart.phase(g)==0 and g.plots.is_empty() and g.structures.instances.is_empty(),"title creates a bare Dormant Heart")
	var weathered: Node3D = garden.gate_art.get_node("Weathered")
	var restored: Node3D = garden.gate_art.get_node("Restored")
	var swirl: Node3D = restored.get_node("GateSwirl")
	check(weathered.is_visible_in_tree() and not restored.is_visible_in_tree() and not swirl.is_visible_in_tree()
		and not game.stage.gate_position().is_finite() and not game.stage.station_position("living_archive").is_finite(),
		"the weathered Wilds model is visible before activation and cannot be used to travel")
	game.players[1].pos=garden.landmark("wilds_entrance")
	game.garden_action(1,"depart")
	game.act(1,false)
	check(not game.expedition_transitions.admit(1),"final expedition admission also refuses before the Heart awakens")
	check(not game.participation.active() and not g.heart.awakened,"gate and distant interactions cannot awaken or depart")
	game.players[1].pos=Vector3(0,0,1.5)
	game.act(1,false)
	check(g.heart.phase(g)==1 and g.structures==g.Structures.new_garden() and g.plots.size()==3,"deliberate awakening grants the exact canonical free layout")
	if not g.heart.awakened: game.free();quit(1);return
	game.act(1,false)
	check(not Growth.awaken(game,1) and g.structures.next_id==5 and g.knowledge==0,"repeat cannot duplicate a grant")
	var copy:=Progress.new()
	copy.path=g.path
	check(copy.load_garden()==OK and copy.heart.awakened and copy.structures==g.structures,"reopening the committed save during presentation restores all structures")
	game._process(.016)
	var opening=Growth.projection(game,1).pending[0]
	check(weathered.is_visible_in_tree() and not swirl.is_visible_in_tree(),"the inactive gate holds until the opening can play")
	var view=game.get_node("GardenInteractions/GrowthScenes")
	view.set_process(false)
	view.begin(opening)
	view.animate(.4)
	check(garden.heart.stage==0 and weathered.is_visible_in_tree() and not swirl.is_visible_in_tree() and garden.opening_roots.size()==6,
		"the opening begins on the dormant Heart and weathered gate with six real paths")
	check(view.caption.text=="First Awakening" and view.caption.visible and not view.letterbox.visible
		and view.skip.text.contains("Skip scene"),"opening has a brief title and a compact Skip scene button")
	view.animate(4.6)
	check(garden.heart.stage==1 and garden.opening_model(1).visible and weathered.is_visible_in_tree() and not swirl.is_visible_in_tree(),
		"the first bed forms while the distant gate is still inactive")
	check(not view.caption.visible and not view.opening_shade.visible and view.skip.is_visible_in_tree(),
		"title fades while the skip action stays available")
	view.animate(8.5)
	check(restored.is_visible_in_tree() and swirl.is_visible_in_tree() and not weathered.is_visible_in_tree(),
		"the gate restores when the growing root reaches it")
	view.animate(.4) # A skip exercises settling from the early dormant view.
	view.skip.pressed.emit()
	check(restored.is_visible_in_tree() and swirl.is_visible_in_tree() and garden.opening_roots.is_empty()
		and not game.stage.has_meta("garden_growth_camera") and not Growth.awakening_active(game,1),"skip restores facilities, camera and access")
	test_buttresses(garden)
	test_progression()
	test_migration(g.path)
	garden.heart.show_stage(7,false)
	var tree=garden.heart.sculpt_models[7]
	garden.heart.set_opacity(1,0)
	check(tree.layers==1 and tree.get_node("Canopy").layers==0 and tree.get_node("Canopy").cast_shadow==0,"hidden canopy leaves the trunk visible and casts no shadow")
	garden.heart.set_opacity(0,1)
	check(tree.layers==0 and tree.get_node("Canopy").layers==1 and not garden.heart.pulse.visible and tree.get_node("Fissure").layers==0,"canopy can remain visible over a hidden trunk and fissure")
	var preferences = game.app_settings
	preferences.path=base+"-client-settings.cfg"
	var appearance: Dictionary=preferences.values.duplicate(true)
	appearance.heart_opacity=0.25;appearance.canopy_opacity=0.65
	check(preferences.save_settings(appearance)==OK,"persist local opacity controls")
	var reloaded=preload("res://app_settings.gd").new()
	reloaded.path=preferences.path
	check(reloaded.load_settings()==OK and is_equal_approx(reloaded.values.heart_opacity,0.25) and is_equal_approx(reloaded.values.canopy_opacity,0.65),"both independent preferences survive reload")
	garden._apply_ambient()
	check(is_equal_approx(garden.heart.trunk_opacity,0.25) and is_equal_approx(garden.heart.canopy_opacity,0.65) and is_equal_approx(garden.infrastructure._bark.get_shader_parameter("heart_opacity"),0.25),"active Garden applies client preferences to the correct surfaces and roots")
	check(garden.gate_art.visible and game.stage.station_position("living_archive").is_finite() and g.structures==g.Structures.new_garden(),"opacity leaves the landmarks and starter inventory available")
	check(garden.retire_structure(4,garden.inventory_revision,false),"store the original Altar")
	garden.show_heart_stage(g.heart.phase(g),false)
	check(garden.gate_art.visible and game.stage.station_position("living_archive").is_finite() and garden.connection_sites().has(-1) and garden.connection_sites().has(-2),"storing the Altar preserves both independent landmarks and their roots")
	var traveler: Dictionary=game.players[1]
	traveler.pos=game.stage.gate_position()
	check(game.at_weapon_gate(traveler),"a confirmed awakening enables the normal entrance")
	var focus_tree: RefCounted=game.Classes.connected_tree(traveler.frame)
	game.garden_action(1,"learn_%d_%d" % [traveler.frame,focus_tree.REQUEST_OFFSET])
	game.garden_action(1,"depart")
	check(game.participation.active(),"the awakened gate starts a normal expedition: "+game.status)
	game.free()
	if not failed: print("PASS: dormant slot, authoritative activation, staggered root reveals, skip, reload, eight stages, five historic floors and independent opacity")
	quit(1 if failed else 0)

func test_buttresses(garden: Node) -> void:
	var art=preload("res://assets/terrain_m02/garden_heart_roots.gd")
	for phase in 8:
		garden.heart.show_stage(phase,false)
		var faces: PackedVector3Array=garden.heart.sculpt_models[phase].mesh.get_faces()
		var radius: float = art.soil_radius(phase)
		var basal_extent := 0.
		for vertex in faces:
			if vertex.y <= .4:
				basal_extent = maxf(basal_extent, Vector2(vertex.x,vertex.z).length())
		check(radius >= basal_extent + .30, "the soil gap clears the sculpted basal roots at stage %d" % phase)
		for contact: Dictionary in art.CONTACTS.data[phase]:
			var xyz: Array=contact.start
			var start:=Vector3(xyz[0],xyz[1],xyz[2])
			var outward:=Vector3(start.x,0,start.z).normalized()
			var joined:=false
			for i in range(0,faces.size(),3):
				if minf(faces[i].y,minf(faces[i+1].y,faces[i+2].y))>start.y or maxf(faces[i].y,maxf(faces[i+1].y,faces[i+2].y))<start.y:continue
				var hit=Geometry3D.segment_intersects_triangle(start+outward*.42,start,faces[i],faces[i+1],faces[i+2])
				if hit!=null:
					joined=true;break
			check(joined,"the buried socket is aligned beneath the stage %d buttress"%(phase+1))
		var route := preload("res://garden_infrastructure_view.gd")._route(Vector2(10,1),1)
		var saved: Dictionary = art.plan(route,phase,garden.state,[],true)
		var original: Dictionary = saved.duplicate(true)
		var display: Dictionary = art.attached(saved,phase)
		var verts: PackedVector3Array = art.mesh(display).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tallest_inside := -INF
		var tallest_outside := -INF
		for vertex in verts:
			if Vector2(vertex.x,vertex.z).length() <= radius:
				tallest_inside = maxf(tallest_inside,vertex.y)
			else:
				tallest_outside = maxf(tallest_outside,vertex.y)
		check(tallest_inside < -.04 and tallest_inside > -INF and tallest_outside > .02,
			"root geometry is buried inside the ring and emerges on its route at stage %d" % phase)
		check(display.main[-1] == saved.main[-1] and saved == original, "render fitting preserves the saved route and receiver")
		# A returning path and its twig can enter the clearing again.
		var inward: Array[Vector3] = []
		for step in 15:
			inward.append(Vector3(.5 * step,.1,0))
		inward.append(Vector3(1,.1,-.1))
		var twig: Array[Vector3] = [inward[14],Vector3(1.5,.1,.3)]
		var reentry: Dictionary = art.attached({"socket":2,"main":inward,"radius":.2,
			"branches":[{"join":14,"points":twig,"radius":.08}]},phase)
		check(reentry.main[-1].y < -.5 and reentry.branches[0].points[-1].y < -.5,
			"inward routes and twigs submerge beneath the clearing")
	garden.heart.show_stage(1,false)

func test_progression() -> void:
	for row in [[0,0,1],[4,0,2],[10,0,3],[18,0,4],[26,0,4],[22,2,5],[26,4,6],[30,6,6],[31,4,6],[31,5,7]]:
		var sample:=Progress.new()
		for index in row[0]: sample.heart.unlock_direct(sample.HeartCatalog.DEFINITIONS[index+1].id)
		sample.garden_development={"revision":row[1]}
		check(sample.heart.phase(sample)==row[2],"approved milestone %s"%[row])
		sample.garden_development={}
		check(sample.heart.phase(sample)==row[2],"earned stage floor persists %s"%[row])

func test_migration(original: String) -> void:
	var old:=ConfigFile.new()
	check(old.load(original)==OK,"load disposable migration source")
	var old_interactions: Dictionary=old.get_value("garden_interactions","state")
	old_interactions.growth.sequence=2
	old_interactions.growth.events=[{"kind":"heart","sequence":1,"technology":"irrigation","from_phase":0,"to_phase":1},{"kind":"station","sequence":2,"station":"seed_archive","from_phase":1,"to_phase":2}]
	old.set_value("garden_interactions","state",old_interactions)
	for phase in 5:
		var data: Dictionary=old.get_value("heart","state")
		data.erase("awakened");data.erase("achieved_stage")
		data.version=6;data.historical_stage=phase;data.frontier_discount_steps=2
		data.decoded=[true,false,true]
		old.set_value("heart","state",data)
		var migrated:=Progress.new()
		migrated.path=base+"-stage"+str(phase)
		check(old.save(migrated.path)==OK and migrated.load_garden()==OK,"read v6 phase %d"%phase)
		var expected: int=[1,2,3,5,7][phase]
		check(migrated.heart.phase(migrated)==expected and migrated.heart.frontier_discount_steps==2 and migrated.heart.decoded==data.decoded,"map the earned stage and retain v6 heritage")
		var events: Array=migrated.garden_interactions.growth.events
		check(events.size()==2 and events[0].legacy_heart_settled and events[1].from_phase==expected and events[1].to_phase==expected,"historical Heart events remain recorded while other pending scenes use the migrated stage")
		check(migrated.save_garden()==OK and migrated.load_garden()==OK and migrated.heart.phase(migrated)==expected and not migrated.awaken(),"migration is idempotent")
