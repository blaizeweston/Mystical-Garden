extends RefCounted
## Runs inside the existing independently verified authorized DEV02 lifecycle.
static func transforms(rig:Node3D)->Array:
	var result:Array=[]
	for i in rig.skeleton.get_bone_count():result.append(rig.skeleton.get_bone_pose(i))
	for node in rig.tips+rig.orbs:result.append(node.transform)
	return result

static func select(choice:OptionButton,key:String)->bool:
	for index in choice.item_count:
		if choice.get_item_metadata(index)==key:choice.select(index);choice.item_selected.emit(index);return true
	return false

static func verify(arena:Node)->String:
	var wb:Control=arena.workbench;var previous:int=wb.tabs.current_tab
	var encounter:Dictionary=arena.encounter.savepoint();var stats:Dictionary=arena.round_stats()
	wb.tabs.current_tab=wb.tabs.get_tab_idx_from_control(wb.pages["Enemy Presentation"].get_parent())
	await arena.get_tree().process_frame
	var lab:Control=wb.enemy_presentation
	if not lab.loaded or lab.panels.size()!=2 or not lab.styles.entries.has_all(["owner:lilac_charge","collaborator:sparse_spores"]):return "Enemy Presentation opens two private worlds with both author styles"
	if not select(lab.action,"lob_left"):return "Left vine action is selectable"
	lab.seek(.7);var pose:=transforms(lab.panels[0].fixture.rig)
	if not select(lab.shader_choice,"owner:lilac_charge") or not select(lab.particle_choice,"collaborator:sparse_spores"):return "independent example presets selectable"
	if not is_equal_approx(lab.clock,.7) or lab.panels[0].fixture.clock!=lab.panels[1].fixture.clock or lab.panels[0].camera.transform!=lab.panels[1].camera.transform:return "style comparison must keep same frame and camera"
	var a:Node3D=lab.panels[0].fixture.rig;var b:Node3D=lab.panels[1].fixture.rig
	if transforms(a)!=pose or transforms(b)!=pose:return "style selection must not modify animation or baseline pose"
	if a.fx.ribbon_material==b.fx.ribbon_material or a.fx.motes==b.fx.motes or a.fx.motes.mesh.surface_get_material(0)==b.fx.motes.mesh.surface_get_material(0):return "each candidate owns private material and emitter"
	if b.fx.motes.visible_instance_count>=a.fx.motes.visible_instance_count or not b.fx.shader_style.has("width"):return "both example styles consume their independent properties"
	select(lab.shader_choice,"off")
	if b.fx.ribbon.get_surface_count()!=0 or b.fx.motes.visible_instance_count<=0 or lab.particle_choice.get_item_metadata(lab.particle_choice.selected)!="collaborator:sparse_spores":return "shader Off preserves selected particles"
	select(lab.shader_choice,"production");select(lab.particle_choice,"off")
	if b.fx.ribbon.get_surface_count()==0 or b.fx.motes.visible_instance_count!=0:return "particle Off preserves production shader"
	lab.seek(1.35);lab.seek(.7)
	if transforms(b)!=pose:return "same-frame rewind after visual-only launch"
	lab.running=true;lab._process(lab.FRAME);lab.running=false
	if not is_equal_approx(lab.clock,.7+lab.FRAME):return "play, pause, single frame advance"
	lab.seek(lab.clock-lab.FRAME)
	if not is_equal_approx(lab.clock,.7):return "single backward frame"
	lab.refresh_styles()
	if not lab.styles.entries.has_all(["owner:lilac_charge","collaborator:sparse_spores"]) or lab.particle_choice.get_item_metadata(lab.particle_choice.selected)!="off":return "refresh preserves companion selection"
	if not select(lab.enemy,"brambleknot") or not select(lab.action,"mat"):return "Brambleknot mat selectable in the shared lab"
	lab.seek(1.71);var weight:Vector4=lab.panels[0].fixture.rig.weights
	if weight.w<.5 or lab.panels[0].fixture.rig.position.y<=lab.panels[0].fixture.rig.grounded_height:return "Brambleknot opens in flight"
	lab.seek(2.12);lab.seek(1.71)
	if lab.panels[0].fixture.rig.weights!=weight or lab.panels[1].fixture.rig.weights!=weight or lab.panels[0].fixture.rig.surface==lab.panels[1].fixture.rig.surface:return "Brambleknot frame-matched morph comparison is private and rewindable"
	if not select(lab.enemy,"huskwhorl") or not select(lab.action,"cycle"):return "Huskwhorl motion cycle is selectable"
	lab.seek(1.95)
	var husk_a:Node3D=lab.panels[0].fixture.rig;var husk_b:Node3D=lab.panels[1].fixture.rig
	var seed_pose:Transform3D=husk_a.seed.transform
	var shell_pose:Transform3D=husk_a.shells[0].transform
	if not select(lab.shader_choice,"off") or husk_b.tendrils.visible or not husk_a.tendrils.visible:return "Huskwhorl shader layer is private"
	lab.seek(4.30);lab.seek(1.95);select(lab.shader_choice,"production")
	if husk_b.seed.transform!=seed_pose or husk_b.shells[0].transform!=shell_pose or husk_a.seed_material==husk_b.seed_material:return "Huskwhorl deterministic rewind and private material"
	if not select(lab.enemy,"cinderbole") or not select(lab.action,"rupture2"):return "Cinderbole heat and ember study selectable"
	lab.seek(.8)
	var cinder_a:Node3D=lab.panels[0].fixture.rig;var cinder_b:Node3D=lab.panels[1].fixture.rig
	if not select(lab.shader_choice,"owner:cinder_warm_coals") or not select(lab.particle_choice,"owner:cinder_sparse_embers"):return "Cinderbole independently discovered shader and particle presets"
	var bough:Vector3=cinder_a.bough_position
	if cinder_a.material==cinder_b.material or cinder_b.embers.count>=cinder_a.embers.count or cinder_b.material.get_shader_parameter("intensity")>=cinder_a.material.get_shader_parameter("intensity"):return "Cinderbole comparison uses private materials and emitter values"
	lab.seek(1.35);lab.seek(.8)
	if not cinder_b.bough_position.is_equal_approx(bough) or cinder_b.crack_stage!=2:return "Cinderbole backward seek retains fissures and pose"
	select(lab.shader_choice,"off")
	if cinder_b.material.get_shader_parameter("intensity")!=0. or cinder_b.embers.count<=0:return "Cinderbole shader off retains independent particles"
	select(lab.shader_choice,"production");select(lab.particle_choice,"off")
	if cinder_b.material.get_shader_parameter("intensity")!=1. or cinder_b.embers.count!=0:return "Cinderbole particle off retains persistent glow"
	if not select(lab.enemy,"thornweft") or not select(lab.action,"wave"):return "Thornweft wave selectable in the shared lab"
	lab.seek(1.46);var thorn_weights:PackedFloat32Array=lab.panels[0].fixture.rig.weights.duplicate()
	var thorn_mesh:ImmediateMesh=lab.panels[0].fixture.ground.geometry
	var thorn_front:Vector2=lab.panels[0].fixture.ground.last_front
	if thorn_weights[2]<.9 or not thorn_front.is_finite() or thorn_mesh.get_surface_count()!=1:return "Thornweft opening and actual growing strand in private playback"
	lab.seek(4.3);lab.seek(1.46)
	if lab.panels[0].fixture.rig.weights!=thorn_weights or lab.panels[1].fixture.rig.weights!=thorn_weights or lab.panels[0].fixture.ground.geometry!=thorn_mesh or lab.panels[1].fixture.ground.geometry==thorn_mesh or lab.panels[0].fixture.ground.last_front!=thorn_front:return "Thornweft same-frame seek is isolated, bounded and rewindable"
	if not select(lab.enemy,"mouldmass") or not select(lab.action,"wake"):return "Mouldmass wake selectable in the shared lab"
	var left_mass:Node3D=lab.panels[0].fixture.rig
	var right_mass:Node3D=lab.panels[1].fixture.rig
	lab.seek(.2)
	if left_mass.visible or not left_mass.stone.visible:return "Mouldmass starts as a stone"
	lab.seek(.74)
	if not left_mass.visible or not left_mass.stone.visible or left_mass.weights.y<.8:return "live opening silhouette and receding stone cap"
	if not select(lab.action,"rush") or not select(lab.shader_choice,"off"):return "select Mouldmass rush without wet glints"
	lab.seek(1.85)
	var held:Transform3D=left_mass.transform
	lab.seek(3.96);lab.seek(1.85)
	if left_mass.weights.w!=1. or right_mass.transform!=held or left_mass.transform!=held or left_mass.stone.visible:return "Rootglass recovery and paired backward seek"
	if left_mass.surface==right_mass.surface or left_mass.surface.get_shader_parameter("wet")!=1. or right_mass.surface.get_shader_parameter("wet")!=0.:return "private Rootglass wet highlights"
	if not select(lab.enemy,"blightbell") or not select(lab.action,"cast"):return "Blightbell high cast selectable"
	if not select(lab.particle_choice,"off") or not select(lab.shader_choice,"off"):return "Blightbell styles selectable"
	var left_flower:Node3D=lab.panels[0].fixture
	var right_flower:Node3D=lab.panels[1].fixture
	lab.seek(3.12)
	var bead:Transform3D=left_flower.bead.transform
	if not left_flower.bead.visible or right_flower.bead.visible or left_flower.rig.surface==right_flower.rig.surface:return "separate Blightbell venom and materials"
	if left_flower.rig.surface.get_shader_parameter("energy")!=1. or right_flower.rig.surface.get_shader_parameter("energy")!=0.:return "isolated Blightbell energy"
	lab.seek(57./24.)
	if left_flower.bead.visible or left_flower.rig.bell.get_blend_shape_value(0)<.98:return "rewind to the closed bud"
	lab.seek(3.12)
	if not left_flower.bead.visible or not bead.is_equal_approx(left_flower.bead.transform) or not left_flower.rig.bell.transform.is_equal_approx(right_flower.rig.bell.transform):return "matched high cast after rewind"
	if not select(lab.enemy,"pollenveil"):return "Pollenveil selectable"
	for strain in 3:
		if not select(lab.action,["movement","recovery","slow"][strain]) or not select(lab.particle_choice,"off") or not select(lab.shader_choice,"off"):return "Lace Wake strain and style controls"
		var left:Node3D=lab.panels[0].fixture.rig
		var right:Node3D=lab.panels[1].fixture.rig
		lab.seek(3.45)
		if left.strain!=strain or right.strain!=strain or not left.charge.visible or right.charge.visible:return "Lace Wake matched strain and local particles"
		if left.surface.get_shader_parameter("energy")!=1. or right.surface.get_shader_parameter("energy")!=0.:return "independent pollen glow"
		var drift:float=left.flower.get_blend_shape_value(1)
		lab.seek(.5)
		if left.charge.visible or left.flower.get_blend_shape_value(0)<.99:return "Lace Wake rewind closes into walking pose"
		lab.seek(3.45)
		if not is_equal_approx(drift,right.flower.get_blend_shape_value(1)) or not left.flower.transform.is_equal_approx(right.flower.transform):return "repeated petal and veil sample"
	if not select(lab.enemy,"mantlefern"):return "Mantlefern selectable"
	for angle in ["curtain","side"]:
		if not select(lab.action,angle) or not select(lab.shader_choice,"off"):return "Weeping Arch views and styles"
		var arch:Node3D=lab.panels[0].fixture.rig
		var preview:Node3D=lab.panels[1].fixture.rig
		lab.seek(3.7)
		var fall:float=arch.body.get_blend_shape_value(5)
		if fall<.9 or arch.body.mesh!=preview.body.mesh or arch.surface==preview.surface:return "shared arch, independent drape"
		lab.seek(2.)
		if arch.body.get_blend_shape_value(2)<.99 or preview.body.get_blend_shape_value(2)<.99:return "rewind restores the spread"
		if arch.surface.get_shader_parameter("energy")!=1. or preview.surface.get_shader_parameter("energy")!=0.:return "independent fern glow"
		lab.seek(3.7)
		if not is_equal_approx(fall,preview.body.get_blend_shape_value(5)):return "repeatable collapse"
	if not select(lab.enemy,"coilpod"):return "Coilpod selectable"
	for action in ["upper","middle"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "individual lashes selectable"
		var pod:Node3D=lab.panels[0].fixture.rig
		var other_pod:Node3D=lab.panels[1].fixture.rig
		var key:=3 if action=="upper" else 9
		var contact:=1.395 if action=="upper" else 1.345
		lab.seek(contact)
		if pod.body.get_blend_shape_value(key)<.99 or pod.body.mesh!=other_pod.body.mesh or pod.surface==other_pod.surface:return "one shared pod mesh, independent materials"
		if pod.surface.get_shader_parameter("energy")!=1. or other_pod.surface.get_shader_parameter("energy")!=0.:return "independent raspberry seam"
		lab.seek(0.)
		if pod.body.get_blend_shape_value(key)>0. or pod.surface.get_shader_parameter("strike")!=0.:return "rewind clears the extended tip"
		lab.seek(contact)
		if other_pod.body.get_blend_shape_value(key)<.99:return "repeatable lash"
	if not select(lab.enemy,"seamroot"):return "Seamroot selectable"
	for action in ["burrow","lash","crawl"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "independent Seamroot actions"
		var bundle:Node3D=lab.panels[0].fixture.rig
		var preview:Node3D=lab.panels[1].fixture.rig
		if bundle.body.mesh!=preview.body.mesh or bundle.surface==preview.surface:return "shared braid geometry, independent materials"
		if bundle.surface.get_shader_parameter("energy")!=1. or preview.surface.get_shader_parameter("energy")!=0.:return "independent copper highlights"
		var t:float=.5+bundle.windup(action=="lash")+.125
		var key:=11 if action=="lash" else 1
		lab.seek(t)
		if action=="crawl":
			if not is_equal_approx(bundle.stride,preview.stride) or bundle.stride<=0.:return "shared gait clock"
			continue
		if bundle.body.get_blend_shape_value(key)<.99:return "sampled emergence or sweep"
		lab.seek(0.)
		if bundle.body.get_blend_shape_value(key)>0.:return "rewind clears the root pose"
		lab.seek(t)
		if preview.body.get_blend_shape_value(key)<.99:return "reproducible root pose"
	if not select(lab.enemy,"lanternmaw"):return "Lanternmaw selectable"
	for action in ["rise","pull","bite"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "independent Lanternmaw actions"
		var left:Node3D=lab.panels[0].fixture
		var right:Node3D=lab.panels[1].fixture
		if left.rig.cap.mesh!=right.rig.cap.mesh or left.rig.skin==right.rig.skin or left.parts.skin==right.parts.skin:return "shared husk, independent shaders"
		var time:float=.5+left.rig.windup(action=="bite")-.01 if action!="rise" else 1.32
		lab.seek(time)
		if not left.parts.bulb.visible or left.parts.crop.visible or left.parts.skin.get_shader_parameter("energy")!=1. or right.parts.skin.get_shader_parameter("energy")!=0.:return "isolated lamp styles"
		var lamp_pose:Transform3D=left.parts.bulb.transform
		if action=="pull" and left.rig.swelling<.95:return "lure gathers"
		if action=="bite" and left.rig.upper.rotation.x>-.62:return "hinge opens for bite"
		lab.seek(0.)
		if left.parts.crop.visible!=(action=="rise") or left.rig.swelling>0.:return "rewind returns to the correct lure state"
		lab.seek(time)
		if not right.parts.bulb.transform.is_equal_approx(lamp_pose):return "frame-matched stem and lamp"
	if not select(lab.enemy,"gravegraft"):return "Gravegraft selectable"
	for action in ["rite","interrupt","lash"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "independent Gravegraft samples"
		var left:Node3D=lab.panels[0].fixture
		var right:Node3D=lab.panels[1].fixture
		lab.seek(1.35)
		if left.rig.bloom.mesh!=right.rig.bloom.mesh or left.rig.skin==right.rig.skin:return "shared arch, separate materials"
		if left.rig.skin.get_shader_parameter("energy")!=1. or right.rig.skin.get_shader_parameter("energy")!=0.:return "isolated pearl glow"
		var point:Vector3=left.rig.socket.position
		if left.thread.get_surface_count()!=int(action!="lash"):return "only rites draw the strand"
		lab.seek(2.8)
		if (left.rig.scale.y<.52)!=(action=="rite") or left.thread.get_surface_count()!=0:return "no lingering thread, fold only after a full rite"
		lab.seek(0.)
		if left.thread.get_surface_count()!=0 or left.rig.pose>=25.:return "rewind clears ritual"
		lab.seek(1.35)
		if not right.rig.socket.position.is_equal_approx(point):return "same-frame amber drop"
	if not select(lab.enemy,"sporemidden"):return "Sporemidden selectable"
	for action in ["hatch","walk","run","lunge"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "Husk choices"
		var left:Node3D=lab.panels[0].fixture
		var right:Node3D=lab.panels[1].fixture
		lab.seek(1.16)
		if left.rig.skin==right.rig.skin or left.child.skeleton==right.child.skeleton:return "independent Husk comparison"
		if left.rig.skin.get_shader_parameter("energy")!=1. or right.child.skin.get_shader_parameter("energy")!=0.:return "independent Husk emission"
		if action=="hatch" and left.child.visible:return "no early hatch"
		if action=="lunge" and (not left.child.visible or left.child.position.y<.5):return "study spring clears ground"
		var before:Transform3D=left.child.transform
		lab.seek(2.46)
		if action=="hatch" and not left.child.visible:return "study hatch"
		lab.seek(1.16)
		if not before.is_equal_approx(right.child.transform) or (action=="hatch" and right.child.visible):return "rewind hatch and flight"
	if not select(lab.enemy,"chorusreed"):return "Chorusreed selectable"
	for action in ["walk","solo","chain","chorus"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "Cantor choices"
		var left:Node3D=lab.panels[0].fixture.rig
		var right:Node3D=lab.panels[1].fixture.rig
		lab.seek(.63)
		if left.body.mesh!=right.body.mesh or left.skeleton==right.skeleton or left.skin==right.skin:return "shared Cantor mesh and independent rigs"
		if left.skin.get_shader_parameter("energy")!=1. or right.skin.get_shader_parameter("energy")!=0.:return "independent Cantor emission"
		var before:Transform3D=left.skeleton.get_bone_global_pose(left.lips[1])
		lab.seek(1.4)
		lab.seek(.63)
		if not before.is_equal_approx(right.skeleton.get_bone_global_pose(right.lips[1])):return "repeatable Cantor lips"
	if not select(lab.enemy,"rootwrought_colossus"):return "Windfall selectable"
	for action in ["walk","sweep","slam"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "Windfall actions"
		var left: Node3D = lab.panels[0].fixture.rig
		var right: Node3D = lab.panels[1].fixture.rig
		lab.seek(1.72)
		if left.body.mesh!=right.body.mesh or left.skeleton==right.skeleton or left.skin==right.skin:return "shared Windfall mesh and private rig"
		if left.skin.get_shader_parameter("energy")!=1. or right.skin.get_shader_parameter("energy")!=0.:return "independent amber light"
		var before: Transform3D = left.skeleton.get_bone_global_pose(left.stone)
		lab.seek(.1)
		lab.seek(1.72)
		if not before.is_equal_approx(right.skeleton.get_bone_global_pose(right.stone)):return "repeatable Windfall animation"
	if not select(lab.enemy,"wiltshade"):return "Wiltshade selectable"
	for action in ["bloom","copy","links","swap"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "Wiltshade choices"
		var left:Node3D=lab.panels[0].fixture
		var right:Node3D=lab.panels[1].fixture
		lab.seek(1.65)
		if left.rig.skin==right.rig.skin or left.rig.fans.mesh!=right.rig.fans.mesh:return "private Wiltshade materials and shared geometry"
		if left.rig.skin.get_shader_parameter("energy")!=1. or right.rig.skin.get_shader_parameter("energy")!=0.:return "independent vein light"
		if left.rig.lily.visible!=(action!="copy") or right.rig.charge.visible!=(action!="copy"):return "only originals charge"
		var fan_weight:float=left.rig.fans.get_blend_shape_value(2)
		lab.seek(2.25)
		if action=="swap" and (left.rig.lily.visible or not left.other.lily.visible):return "ivory bloom exchanges sides"
		lab.seek(1.65)
		if right.other.lily.visible or not is_equal_approx(right.rig.fans.get_blend_shape_value(2),fan_weight):return "independent repeatable Wiltshade poses"
	if not select(lab.enemy,"hookthief"):return "Hookthief selectable"
	for action in ["grab","miss","escape","rake"]:
		if not select(lab.action,action) or not select(lab.shader_choice,"off"):return "Hookthief exhibition actions"
		var left:Node3D=lab.panels[0].fixture
		var right:Node3D=lab.panels[1].fixture
		lab.seek(1.45)
		if left.rig.skin==right.rig.skin or left.rig.hooks.mesh!=right.rig.hooks.mesh:return "Hookthief meshes shared, uniforms private"
		if left.rig.skin.get_shader_parameter("energy")!=1. or right.rig.skin.get_shader_parameter("energy")!=0.:return "separate Hookthief resin light"
		if left.prop.visible or left.rig.socket.visible!=(action!="miss"):return "only a successful theft or carrier can show resin"
		var pos:Vector3=left.rig.socket.global_position
		lab.seek(0.)
		if right.prop.visible!=(action in ["grab","miss"]) or right.rig.socket.visible!=(action in ["escape","rake"]):return "rewind restores loose versus held cargo"
		lab.seek(1.45)
		if not pos.is_equal_approx(right.rig.socket.global_position):return "deterministic Hookthief attachment"
	if not select(lab.enemy,"nightbloom"):return "Nightbloom remains independently selectable"
	if arena.encounter.savepoint()!=encounter or arena.round_stats()!=stats:return "visual-only sample, replay and style mutations leave combat and statistics unchanged"
	wb.toggle();await arena.get_tree().process_frame
	if lab.loaded or lab.panels[0].has("fixture") or lab.panels[1].has("fixture"):return "closing cleans both private scenes"
	wb.toggle();await arena.get_tree().process_frame
	if not lab.loaded:return "re-enter creates fresh scenes"
	wb.tabs.current_tab=previous
	if lab.loaded:return "tab change clears both private scenes"
	print("ENEMY_PRESENTATION_WORKBENCH: verified two independent styles, same-frame rewind, layer reset, refresh, close and re-enter")
	return ""
