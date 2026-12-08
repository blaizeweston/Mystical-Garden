extends "res://tests/garden_layout_persistence.gd"
const Growth = preload("res://cultivation_growth.gd")
const Coverage = preload("res://garden_irrigation.gd")
const Art=preload("res://assets/structures/structure_art.gd")

func check_root_attachment(garden: Node) -> void:
	var view = garden.infrastructure
	var first: int = view.STARTER_ORDER[0]
	var start: Vector3 = view.paths[first][0]
	var attached := false
	for contact: Dictionary in preload("res://assets/heart/root_sockets.json").data[garden.heart.stage]:
		var xyz: Array=contact.start
		if Vector2(start.x,start.z).is_equal_approx(Vector2(xyz[0],xyz[2])): attached=true
	check(view._bark.get_shader_parameter("bark_atlas")==view.HeartRoots.BARK_ATLAS and view._bark.get_shader_parameter("bark_stage")==garden.heart.stage,"structure roots use the current trunk bark samples")
	check(attached and start.y < -0.5, "the starter connection runs below the soil at its authored buttress")
	check(view.mesh.get_surface_count()==view.paths.size(),"each established route has its fitted contact")
	for i in view.mesh.get_surface_count():
		check(view.mesh.surface_get_material(i).shader==garden.heart.sculpt_bark.shader and view.mesh.surface_get_material(i).get_shader_parameter("joint_enabled"),"established roots wear the Heart sculpt's bark and contact pigment")

func run() -> void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		quit(1)
		return
	var game := await world()
	if game==null: quit(1);return
	var g = game.progress
	var garden = game.stage.experimental_garden
	var pawn: Vector2 = garden.planar(game.players[1].pos)
	g.knowledge=100
	for tech in ["flowering","clearing_1","irrigation","irrigation"]: game.garden_action(1,"heart_start_"+tech)
	var intake := Placement.stored_id(garden,"intake")
	var sprinkler := Placement.stored_id(garden,"sprinkler")
	check(intake>0 and sprinkler>0 and g.structures.instances.size()==6 and g.structures.instances[intake].paid.is_empty() and g.structures.instances[sprinkler].paid.is_empty(),"irrigation grants exactly two free stored structures")
	check(not garden.construct("intake",g.structures.revision) and not garden.retire_structure(intake,g.structures.revision,true),"intake is unique and unrefundable")
	check(garden.infrastructure.paths.size()==6 and not g.irrigation.supplied,"every starting bed and the altar are already connected")
	check_root_attachment(garden)
	check(not garden.place("intake",Vector2.ZERO,0,intake),"inland intake rejected")
	var bank: Vector2=garden.planar(Water.anchor(game.stage))
	var legal_shore:=Placement.find(garden.construction,"intake",bank,0,pawn)
	if not legal_shore.is_finite():
		check(false,"ordinary placement finds a real dry shoreline")
		game.free();quit(1);return
	# Exercise the actual placement cursor rather than calling place() alone:
	# the reported crash occurs when drawing an unpadded blocker near the pond.
	garden.begin_placement("intake",intake)
	garden.build_pointer=false
	var invalid:=Vector2(8.325,-0.89)
	var issue:Dictionary=garden._build_issue("intake",invalid,0,intake)
	var synthetic_guest:bool=issue.get("padding",-1.0)!=0.0 or issue.get("blocker",{}).is_empty()
	if synthetic_guest:
		# The reported coordinate may differ across saved layouts. Putting a
		# fixture guest at a legal shore yields the same zero-padding verdict.
		invalid=legal_shore
		game.players[2]={"pos":garden.world(legal_shore)}
		issue=garden._build_issue("intake",invalid,0,intake)
	check(issue.get("padding",-1.0)==0.0 and not issue.get("blocker",{}).is_empty(),"real intake preview exposes an unpadded blocker")
	print("INTAKE_PREVIEW ",issue.get("message","")," at ",invalid)
	var revision:int=g.structures.revision
	garden.build_target=invalid
	garden._show_ghost()
	check(garden.placement_overlay.cursor_mesh.get_surface_count()==1 and garden.placement_overlay.last_issue==issue,"unpadded blocker renders a completed cursor mesh")
	var colors: PackedColorArray = garden.placement_overlay.cursor_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var has_fringe := false
	var has_core := false
	for color in colors:
		has_fringe = has_fringe or is_zero_approx(color.a)
		has_core = has_core or is_equal_approx(color.a, 1.0)
	var exact_footprint: PackedVector2Array = garden.construction.footprint("intake", invalid, garden.build_yaw).outline
	check(has_fringe and has_core and garden.placement_overlay.candidate_outline == exact_footprint,
		"placement draws a feathered stroke around the exact collision footprint")
	garden._confirm_placement()
	check(garden.placement_active() and not g.structures.instances[intake].placed and g.structures.revision==revision,"invalid intake placement leaves inventory intact")
	if synthetic_guest:game.players.erase(2)
	garden.build_target=legal_shore
	garden._show_ghost()
	check(garden.placement_overlay.last_issue.is_empty(),"cursor recovers at a legal shore")
	garden._confirm_placement()
	await process_frame
	check(g.structures.instances[intake].placed and g.irrigation.supplied and not garden.placement_active(),"valid intake deploys through the normal placement confirmation")
	garden.development_dialog.hide()
	var origin: Vector2=garden.planar(game.stage.bed_position(0))
	if Placement.deploy_irrigation(garden,"sprinkler",origin)==0:
		check(false,"sprinkler placed near starting bed");game.free();quit(1);return
	var pos: Vector2=g.structures.instances[sprinkler].at
	check(g.irrigation.watered_slots.has(0) and garden.infrastructure.paths.size()==8 and garden.infrastructure.spray.mesh!=null,"placed intake supplies the bed and visual spray")
	var wood: ArrayMesh = garden.infrastructure.mesh
	var growing:Array=[]
	for i in wood.get_surface_count():
		var bark:ShaderMaterial=wood.surface_get_material(i)
		if bark.get_shader_parameter("growing_root"):growing.append(bark)
	check(growing.size()==1 and wood.get_surface_count()==garden.infrastructure.paths.size(), "a new limb grows separately from the established bark")
	if growing.size()==1:
		var bark: ShaderMaterial = growing[0]
		check(bark.shader == garden.heart.sculpt_bark.shader and bark.get_shader_parameter("growing_root") and is_zero_approx(bark.get_shader_parameter("root_progress")), "placement starts the frontier bark reveal")
		garden.infrastructure._growth.custom_step(1.0)
		check(is_equal_approx(bark.get_shader_parameter("root_progress"), 1.0), "the new limb finishes growing")
	check(garden.infrastructure.intake.mesh!=null and garden.infrastructure.get_child_count()==3,"supplied inlet ripple and three fixed particle batches")
	var roots=garden.infrastructure.HeartRoots
	var planned: Array[Dictionary]=[]
	for destination: Vector2 in [Vector2(8,.5),Vector2(7,2.6)]:
		planned.append(roots.plan(garden.infrastructure._route(destination,1),0,garden.state,planned,true))
	var junction: Dictionary=planned[1].connection
	check(not junction.is_empty(),"representative routes share a physical branch")
	if not junction.is_empty():
		var inherited: float=planned[0].flow_start+roots._arc_length(planned[0].main,junction.index)
		var coordinates: PackedVector2Array=roots.mesh(planned[1]).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		check(is_equal_approx(coordinates[0].x,inherited) and coordinates[16].x>coordinates[0].x,"child pulse starts at parent arc length and advances along the limb")
	for phase in [1,7]:
		var fitted: Array[Dictionary]=[]
		for shape in planned:
			fitted.append(roots.attached(shape,phase,fitted))
		check(fitted[1].main[0].is_equal_approx(fitted[0].main[junction.index]),"offspring joins its rendered parent on both small and mature Hearts")
		check(fitted[0].main[-1]==planned[0].main[-1] and fitted[1].main[-1]==planned[1].main[-1],"fitting preserves frontier and structure destinations")
		check(is_equal_approx(fitted[0].bark_u,fitted[1].bark_u),"child inherits the parent buttress bark")
	game.app_settings.values.ambient_motion=false
	garden._apply_ambient()
	check(not garden.infrastructure.spray.visible and is_zero_approx(garden.heart.ambient_fissure.get_shader_parameter("intensity")) and g.irrigation.supplied,"motion preference only quiets the display")
	game.app_settings.values.ambient_motion=true
	garden._apply_ambient()
	var mask: Dictionary=g.irrigation.watered_slots.duplicate()
	var paths: Dictionary=garden.infrastructure.paths.duplicate(true)
	garden.infrastructure.rebuild(garden.connection_sites(),garden.state,garden.heart.stage,garden.network,garden.game.progress.irrigation.supplied)
	var spray_material: Material=garden.infrastructure.spray.material_override
	for refresh in 6:
		garden.infrastructure.rebuild(garden.connection_sites(),garden.state,garden.heart.stage,garden.network,true)
	check(garden.infrastructure.get_child_count()==3 and garden.infrastructure.spray.material_override==spray_material,"layout refreshes reuse the three emitters and spray material")
	check(paths==garden.infrastructure.paths and paths.values().any(func(path):return Vector2(path[0].x,path[0].z).length()>0.1),"deterministic branching paths")
	check(garden.infrastructure.find_children("*","CollisionObject3D",true,false).is_empty(),"roots and spray add no collision")
	var boundary := Coverage.new()
	boundary.bed_centers={0:Vector2(3.5,0),1:Vector2(3.5001,0)}
	check(boundary.beds_in_range(Vector2.ZERO)==[0],"horizontal boundary includes 3.5 m exactly")
	garden.funds.energy=24
	g.garden_development.energy=24
	var old_revision: int=g.structures.revision
	check(garden.construct("sprinkler",old_revision) and not garden.construct("sprinkler",old_revision) and garden.funds.energy==0,"additional sprinkler costs 24 once")
	var second := Placement.deploy_irrigation(garden,"sprinkler",origin)
	check(second>0 and g.irrigation.beds_in_range(g.structures.instances[second].at).has(0),"both sprinklers reach bed one")
	game.players[1].pos=game.stage.bed_position(0)
	game.seed_reserve(game.players[1]).stock[0]+=1
	check(game.cultivation.plant_seed(1,0),"plant within existing coverage")
	var bed: Dictionary=g.plots[0]
	g.advance_growth(8)
	check(is_equal_approx(bed.age,10) and not Growth.watered(bed),"new crop with overlapping sources gains exactly 1.25x without a care flag")
	var covered: Dictionary=game.cultivation.projection(1).beds[0]
	check(covered.sprinkler and not covered.water_available,"inspection reports effective watering and disables manual water")
	var request: Dictionary=preload("res://garden_crop_view.gd").request(covered,"water_crop")
	game.players[1].spring_water=true
	var before_care: Dictionary=bed.care.duplicate(true)
	var refused: Dictionary=game.cultivation.command(1,request)
	check(not refused.changed and refused.get("error","").contains("already watered") and game.players[1].spring_water and bed.care==before_care,"host rejects manual watering of a supplied crop without spending the vessel or care revision")
	game.stage.update_plots(g.plots)
	game.stage.display_plot_water(0,true)
	var plot: Node3D=game.stage.rendered_beds[0].node
	check(Art.is_wet(plot),"watered soil uses the approved shared wet material")
	var soil:=Art.soil_surface(plot)
	check(not soil.is_empty(),"prepared bed exposes independent soil")
	var mesh_before:Mesh=soil.body.mesh
	garden.display_bed_water(plot,false)
	check(Art.soil_surface(plot).current==soil.dry and soil.body.mesh==mesh_before,"dry soil restores material without replacing the mesh")
	garden.display_bed_water(plot,true)
	check(Art.is_wet(plot) and soil.body.mesh==mesh_before,"wet soil changes only the soil surface")
	var captions: Array=plot.find_children("*","Label3D",false,false)
	check(captions.size()==1 and captions[0].text=="SEED","world crop label shows only its growth stage")
	game.players[1].pos=Vector3(0,0,1.5)
	garden.begin_placement("sprinkler",sprinkler)
	garden.build_target=pos
	garden._show_ghost()
	check(garden.coverage_preview.mesh!=null and game.status.contains("Water supplied") and game.status.contains("Beds:"),"preview shows supply and the covered beds")
	garden._cancel_placement()
	check(garden.coverage_preview.mesh==null,"coverage is only drawn in Build")
	check(garden.retire_structure(second,g.structures.revision,true) and garden.funds.energy==24 and not garden.retire_structure(second,g.structures.revision,true) and not garden.infrastructure.paths.has(second),"actual payment refunded once and root retired")
	var moved: Vector2=Placement.find(garden.construction,"bed",-pos,0,pawn,garden.bed_ids[0])
	check(moved.distance_to(pos)>Coverage.RADIUS_M and garden.place("bed",moved,0,garden.bed_ids[0]) and not g.irrigation.watered_slots.has(0),"moving the growing bed removes automatic watering")
	g.advance_growth(8)
	check(is_equal_approx(bed.age,18),"outside coverage grows at baseline")
	var uncovered: Dictionary=game.cultivation.projection(1).beds[0]
	check(not uncovered.sprinkler and uncovered.water_available,"losing sprinkler coverage permits manual watering again")
	game.stage.update_plots(g.plots)
	game.stage.display_plot_water(0,false)
	check(not Art.is_wet(game.stage.rendered_beds[0].node),"uncovered soil restores the dry material")
	game.players[1].pos=game.stage.bed_position(0)
	request=preload("res://garden_crop_view.gd").request(uncovered,"water_crop")
	check(game.cultivation.command(1,request).changed and Growth.watered(bed) and not game.players[1].spring_water,"manual water outside coverage uses the vessel and persists until harvest")
	game.players[1].pos=Vector3(0,0,1.5)
	var returning := Placement.find(garden.construction,"bed",pos,0,pawn,garden.bed_ids[0])
	check(returning.distance_to(pos)<=Coverage.RADIUS_M and garden.place("bed",returning,0,garden.bed_ids[0]) and g.irrigation.watered_slots.has(0),"redeploy the growing bed on valid covered land")
	mask=g.irrigation.watered_slots.duplicate()
	var distant: Vector2=Placement.find(garden.construction,"sprinkler",-origin,0,pawn,sprinkler)
	check(garden.place("sprinkler",distant,0,sprinkler) and not g.irrigation.watered_slots.has(0) and garden.place("sprinkler",pos,0,sprinkler),"relocation recalculates source coverage")
	check(garden.retire_structure(sprinkler,g.structures.revision,false) and not g.irrigation.watered_slots.has(0) and garden.place("sprinkler",pos,0,sprinkler),"storing and redeploying the sprinkler restores coverage")
	g.advance_growth(8,true)
	check(is_equal_approx(bed.age,38),"manual plus automatic still uses one multiplier and doubles in Wilds")
	var shore: Vector2=g.structures.instances[intake].at
	check(garden.retire_structure(intake,g.structures.revision,false) and not g.irrigation.supplied and not garden.infrastructure.paths.has(intake) and garden.infrastructure.spray.mesh==null,"storing intake stops supply and spray immediately")
	check(garden.infrastructure.intake.mesh==null,"stored intake removes shore animation")
	g.advance_growth(8)
	check(is_equal_approx(bed.age,48) and Growth.watered(bed),"manual watering survives removal of supply")
	check(garden.place("intake",shore,0,intake) and g.irrigation.watered_slots==mask,"redeploy intake restores coverage")
	game.garden_action(1,"heart_start_nursery")
	g.advance_growth(8,true)
	check(is_equal_approx(bed.age,68),"stored Nursery grants no growth boost; Wilds and watering still multiply")
	game.stage.update_heart_progress(game.heart_state())
	var saved_stage: int = garden.heart.stage
	var saved_paths: Dictionary=garden.infrastructure.paths.duplicate(true)
	var old_path: String=g.path
	check(g.save_garden()==OK,"save real structures")
	game.free()
	game=await world(false)
	if game==null:quit(1);return
	g=game.progress;garden=game.stage.experimental_garden
	game.stage.update_heart_progress(game.heart_state())
	check(garden.infrastructure.mesh.get_surface_count()==garden.infrastructure.paths.size(),"reloaded branches retain each fitted surface")
	for i in garden.infrastructure.mesh.get_surface_count():
		check(not garden.infrastructure.mesh.surface_get_material(i).get_shader_parameter("growing_root"),"reloaded branches are fully grown")
	check(saved_stage == garden.heart.stage,"restore the rendered Heart stage")
	check(equivalent(saved_paths,garden.infrastructure.paths) and g.irrigation.watered_slots==mask and Growth.watered(g.plots[0]),"reopen reconstructs roots and coverage, retaining manual care")
	var legacy:=ConfigFile.new()
	check(legacy.load(old_path)==OK,"read disposable pre-migration fixture")
	var historical: Dictionary=legacy.get_value("construction","inventory")
	for id: int in historical.instances.keys():
		if historical.instances[id].kind in ["intake","sprinkler"]: historical.instances.erase(id)
	historical.version=1
	legacy.set_value("construction","inventory",historical)
	var legacy_path:=base+".hg02"
	check(legacy.save(legacy_path)==OK,"create historical save")
	var restored = game.Progress.new()
	restored.path=legacy_path
	var original_spent: int=g.heart.spent
	var original_energy: int=g.garden_development.energy
	var before_bytes := FileAccess.get_file_as_bytes(legacy_path)
	var blocked_backup := legacy_path+".pre-irrigation-v2.bak"
	check(restored.load_garden()==OK and DirAccess.make_dir_absolute(blocked_backup)==OK,"prepare blocked migration backup in disposable fixture")
	check(restored.save_garden()!=OK and FileAccess.get_file_as_bytes(legacy_path)==before_bytes,"failed conversion write preserves the original Garden")
	check(DirAccess.remove_absolute(blocked_backup)==OK,"release disposable backup obstruction")
	for pass_index in 3:
		check(restored.load_garden()==OK and restored.heart.spent==original_spent and restored.garden_development.energy==original_energy,"migration preserves balances")
		check(restored.structures.instances.size()==historical.instances.size()+2 and restored.structures.instances.values().filter(func(e):return e.kind in ["intake","sprinkler"] and not e.placed and e.paid.is_empty()).size()==2,"HG02 owner gets each free grant once")
		if pass_index==1: check(restored.save_garden()==OK,"commit converted stock")
	var backup:=ConfigFile.new()
	check(backup.load(legacy_path+".pre-irrigation-v2.bak")==OK and backup.get_value("construction","inventory").version==1,"preserve pre-upgrade bytes")
	game.free()
	if not failed: print("PASS: living roots, water supply, overlapping sprinklers, manual watering, historic grants and save reconstruction")
	quit(int(failed))
