extends "res://tests/garden_layout_persistence.gd"
const Art=preload("res://assets/structures/structure_art.gd")
const Scar=preload("res://assets/heart/scar/scar_art.gd")
const Roots=preload("res://assets/terrain_m02/garden_heart_roots.gd")

func run()->void:
	if not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/") or OS.get_environment("MYSTICAL_VALIDATION_RUN").is_empty():
		quit(3)
		return
	var game:=await world(true,false)
	if game==null:quit(2);return
	var stage=game.stage
	var garden=stage.experimental_garden
	check(garden.heart.stage==0 and game.progress.structures.instances.is_empty(),"Dormant Heart precedes facilities")
	var weathered: Node3D=garden.gate_art.get_node_or_null("Weathered")
	var restored: Node3D=garden.gate_art.get_node_or_null("Restored")
	check(weathered!=null and weathered.scene_file_path==Art.asset_path("wilds_gate","model.glb") and weathered.visible
		and restored!=null and restored.scene_file_path==Art.asset_path("garden_gate","model.glb") and not restored.visible,
		"the dormant Garden shows the weathered Wilds Gate model and retains the restored version")
	check(garden.heart.sculpt_models[0].get_node("Fissure").material_override.shader==Scar.CORE,"dormant scar is persistent")
	game.act(1,false)
	var growth=preload("res://garden_growth_service.gd")
	var pending:Array=growth.projection(game,1).get("pending",[])
	if not pending.is_empty():game.garden_action(1,"growth_ack:"+str(pending[0].sequence))
	garden.sync_inventory()
	stage.update_heart_progress(game.heart_state())
	stage.update_plots(game.progress.plots)
	check(game.progress.structures.instances.size()==4 and garden.infrastructure.paths.size()==6,"canonical starter set and six connectors")
	if garden.heart.transition!=null and garden.heart.transition.is_running():await garden.heart.transition.finished
	await capture(stage,"starting")
	for tech in game.HeartCatalog.DEFINITIONS:
		if tech.id!="heart":game.progress.heart.complete(game.progress,tech.id)
	garden.sync_inventory()
	garden.funds.energy=10000
	game.progress.garden_development.energy=10000
	Placement.reclaim_orchard(garden)
	var pawn:Vector2=garden.planar(game.players[1].pos)
	var ids=game.progress.structures.instances.keys()
	for id:int in ids:
		var entry:Dictionary=game.progress.structures.instances[id]
		if entry.placed or entry.kind=="bed":continue
		var preferred:=Vector2.from_angle(id*1.31)*7.
		if entry.kind=="intake":preferred=garden.planar(Water.anchor(stage))
		if entry.kind=="vital_roots":preferred=garden.planar(stage.bed_position(2))+Vector2(1.9,.8)
		var yaw:float=garden._resolve_yaw(atan2(preferred.x,preferred.y))
		var p:=Placement.find(garden.construction,entry.kind,preferred,yaw,pawn)
		check(p.is_finite() and garden.place(entry.kind,p,yaw,id),"real legal placement of "+str(entry.kind))
	garden.sync_inventory()
	stage.update_plots(game.progress.plots)
	garden.show_heart_stage(1,false)
	check(garden.infrastructure.spray.mesh!=null and garden.infrastructure.pollen.mesh!=null and garden.infrastructure.intake.mesh!=null,"active garden emits spray, pollen and intake ripples")
	var kinds:={}
	for id:int in garden.connection_sites():
		var record:Dictionary=garden.connection_sites()[id]
		var model:Node3D
		var kind:String=record.kind
		if id==-2:kind="garden_gate";model=garden.gate_art
		elif id==-1:kind="living_archive";model=stage.heart_stations.living_archive
		elif kind=="bed":model=stage.rendered_beds[game.progress.structures.instances[id].slot].node
		else:model=garden.structure_nodes[str(id)]
		kinds[kind]=true
		var art: Node3D=model.get_node_or_null("Restored" if id==-2 else "StructureArt")
		check(art!=null and art.scene_file_path==Art.asset_path(kind,"model.glb"),kind+" uses the production prepared model")
		if art==null: continue
		if id==-2: check(art.visible and not weathered.visible,"the established Garden shows the restored Gate")
		var state:Dictionary=garden.infrastructure.receivers[id]
		check(state.socket.is_equal_approx(Art.socket(kind,record.at,record.yaw)),kind+" reaches transformed attachment")
		var matched:=false
		for body in art.find_children("*","MeshInstance3D",true,false):
			for i in body.mesh.get_surface_count():
				var mat=body.get_active_material(i)
				if mat!=null and mat.next_pass is ShaderMaterial and mat.next_pass.shader==Art.Receiver:matched=true
		check(matched,kind+" receives the shared pulse on its wood")
	check(kinds.size()==13,"all thirteen Garden models present")
	var intake_id:int=Placement.stored_id(garden,"intake")
	for id:int in garden.construction.records:
		if garden.construction.records[id].kind=="intake":intake_id=id
	check(intake_id>0,"placed intake exists for deformation verification")
	if intake_id>0:
		var record:Dictionary=garden.construction.records[intake_id]
		var model:Node3D=garden.structure_nodes[str(intake_id)]
		var imported:Node3D=model.get_node("StructureArt")
		var shore:=Water.intake_shore(garden.state.layout.water,record.at)
		var body:MeshInstance3D=imported.find_children("*","MeshInstance3D",true,false)[0]
		var names=["ReachRight","ReachUp","ReachForward","SwivelCos","SwivelSin"]
		Art.fit_intake(model,shore)
		var offsets:Array=[]
		for name in names:offsets.append(body.get_blend_shape_value(body.find_blend_shape_by_name(name)))
		imported.scale=Vector3.ONE*.001
		Art.fit_intake(model,shore)
		for i in names.size():
			check(is_equal_approx(body.get_blend_shape_value(body.find_blend_shape_by_name(names[i])),offsets[i]),"mouth deformation independent of temporary formation scale")
		imported.scale=Vector3.ONE
	for i in 24:check(is_equal_approx(garden._resolve_yaw(float(i)*PI/12.),float(i)*PI/12.),"orientation "+str(i))
	check(is_zero_approx(garden._resolve_yaw(TAU)) and is_equal_approx(garden._resolve_yaw(-PI/12.),23.*PI/12.),"orientation wrap")
	garden.heart.set_opacity(1.,.45)
	await create_timer(1.).timeout
	await capture(stage,"developed")
	var previous_height:=0.
	for index in 8:
		garden.show_heart_stage(index,false)
		var holder:MeshInstance3D=garden.heart.sculpt_models[index]
		var fissure:MeshInstance3D=holder.get_node("Fissure")
		check(fissure.mesh.get_aabb().size.y>previous_height,"scar grows with stage "+str(index))
		previous_height=fissure.mesh.get_aabb().size.y
		check(fissure.material_override.get_shader_parameter("resting_energy")>0.,"persistent exposed core "+str(index))
		check(holder.material_override.shader==Scar.TRUNK,"actual aperture shader "+str(index))
		check(holder.material_override.get_shader_parameter("match_foliage")== (index>0 and index<7),"stage leaf palette is limited to leafy early forms")
		garden.heart.ambient_fissure.set_shader_parameter("sample_time",.73)
		await capture(stage,"heart-"+str(index),holder.to_global(fissure.get_aabb().get_center()),5.3,Vector3(.8,3.6,13.))
	garden.heart.set_opacity(0.,.45)
	check(garden.heart.sculpt_models[7].layers==0 and garden.heart.ambient_fissure.get_shader_parameter("visibility")==0.,"trunk opacity hides core independently of canopy")
	garden.heart.set_opacity(1.,.45)
	var canopy:MeshInstance3D=garden.heart.sculpt_models[7].get_node("Canopy")
	check(canopy.material_override.shader==preload("res://assets/heart/heart_canopy_blend.gdshader") and canopy.cast_shadow==0,"partial canopy uses the reviewed smooth blend")
	garden.heart.set_opacity(1.,1.)
	check(canopy.material_override.shader==preload("res://assets/heart/heart_surface.gdshader") and canopy.cast_shadow!=0,"fully opaque canopy restores its opaque material")
	garden.heart.set_opacity(1.,.45)
	garden.hide()
	stage.terrain.show()
	stage.redraw_terrain(0,3,117)
	check(stage.experimental_exit.has_node("Weathered") and stage.experimental_exit.has_node("Restored"),"both Wilds gate models share the generated pose")
	check(stage.wild_portal.global_transform.is_equal_approx(stage.experimental_exit.global_transform),"portal fits the actual generated gate transform")
	var at:Vector3=stage.experimental_exit.global_position
	Art.set_gate(stage.experimental_exit,false)
	stage.wild_portal.hide()
	await capture(stage,"wilds-weathered",at,10.)
	Art.set_gate(stage.experimental_exit,true)
	stage.wild_portal.show()
	check(not stage.experimental_exit.get_node("Weathered").visible and stage.experimental_exit.get_node("Restored").visible,"confirmed gate appearance swaps at identical position")
	await capture(stage,"wilds-restored",at,10.)
	check(stage.graft_altar.has_node("StructureArt"),"grafting shrine uses incoming model")
	game.free()
	print("STRUCTURE_HEART_ART ",not failed)
	if not failed:print("PASS: approved Garden structures, Heart scar stages, socket pulses and gate presentation")
	quit(int(failed))

func capture(stage,key:String,at:=Vector3.ZERO,size:=16.5,offset:=Vector3(3.3,14,14))->void:
	if DisplayServer.get_name()=="headless":return
	stage.camera.position=at+offset.normalized()*20.
	stage.camera.look_at(at)
	stage.camera.size=size
	for frame in 3:
		await process_frame
		await RenderingServer.frame_post_draw
	var path=OS.get_environment("STRUCTURE_HEART_CAPTURES")
	if not path.is_empty():check(root.get_texture().get_image().save_png(path.path_join(key+".png"))==OK,"capture "+key)
