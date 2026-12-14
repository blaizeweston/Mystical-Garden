extends SceneTree
const Models=preload("res://enemy_redesign_prototype_models.gd")
const Flower=preload("res://nightbloom_presentation.gd")
const Styles=preload("res://developer_arena/enemy_style_catalog.gd")
var failures:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,text:String)->bool:
	if ok:print("PASS ",text)
	else:failures+=1;printerr("FAIL Nightbloom presentation: ",text)
	return ok

func transforms(rig:Node3D)->Array:
	var result:Array=[]
	for i in rig.skeleton.get_bone_count():result.append(rig.skeleton.get_bone_pose(i))
	for node in rig.tips+rig.orbs:result.append(node.transform)
	return result

func run()->void:
	var profile:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(profile) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="nightbloom_presentation":
		printerr("FAIL disposable fixture profile required");quit(1);return
	var model:=Models.make_model("nightbloom");root.add_child(model)
	var rig:Node3D=model.get_node("NightbloomPresentation")
	check(rig.skeleton.get_bone_count()==47 and rig.tips.size()==2 and rig.orbs.size()==3 and rig.timeline.has_animation("NightbloomReview"),"actual imported skin, review animation, two sockets and three independently animated orbs")
	var body:MeshInstance3D=rig.skeleton.get_node("NightbloomBody")
	var hem:MeshInstance3D=rig.skeleton.get_node("TrailingPetals")
	check(hem.mesh is ArrayMesh and hem.skin==body.skin and hem.material_override!=body.get_active_material(0),"trailing petals use the original skin and a separate tint")
	var binds:PackedInt32Array=hem.mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
	var used:Dictionary={}
	for bone in binds:
		if bone!=0:used[rig.skeleton.get_bone_name(bone)]=true
	check(used.size()==3 and used.has_all(["Stalk 02","Stalk 03","Stalk 04"]),"petal skin maps to the three lower stalk joints")
	var directions:Array[Vector3]=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3(1,0,1).normalized(),Vector3(-1,0,-1).normalized()]
	var seen:Array=[]
	for travel in directions:
		rig.pose_at(.38,travel,.46,1.)
		seen.append(transforms(rig))
		var folded:=true
		for step in 12:
			rig.pose_at(step*.1,travel,step/12.,1.)
			var left:Vector3=rig.tips[0].position
			var right:Vector3=rig.tips[1].position
			folded=folded and left.x>0. and right.x<0. and minf(left.z,right.z)>.1 and minf(left.y,right.y)>.58 and left.y>right.y
		check(folded,"vines stay crossed at the waist through a full stride "+str(travel))
		check(rig.rig.position.is_zero_approx() and model.position.is_zero_approx(),"authored direction does not inject root translation "+str(travel))
	for i in range(1,seen.size()):check(seen[i]!=seen[i-1],"distinct root poses for neighboring travel directions")
	for side in 2:
		model.position=Vector3(2.,0.,-1.);model.rotation.y=.7;model.scale=Vector3.ONE*1.21
		rig.pose_at(.9,Vector3.ZERO,0.,0.,1.,side)
		var heading:=Vector3.BACK.rotated(Vector3.UP,.7)
		var expected:=Flower.emitter(model.position,model.position+heading*5.,3,side)
		check(rig.tips[side].global_position.distance_to(expected)<.002 and rig.orbs[side].global_position.distance_to(expected)<.002 and rig.orbs[2].visible,"growth-scaled vine socket is the actual accepted source "+str(side))
		check(rig.fx.ribbon.get_surface_count()>0 and rig.fx.motes.visible_instance_count>27,"charge draws root/stalk/vine ribbons and spores")
		rig.pose_at(1.2,Vector3.ZERO,0.,0.,-1.,side,.15)
		check(not rig.orbs[side].visible and rig.orbs[2].visible,"only released orb leaves model")
		rig.pose_at(2.2,Vector3.ZERO,0.,0.)
		check(rig.orbs[side].visible and rig.tips[0].position.x>0. and rig.tips[1].position.x<0.,"orb returns and vines refold after release "+str(side))
	rig.pose_at(.48,Vector3.ZERO,0.,0.,.72,0);var reference:=transforms(rig)
	rig.pose_at(.98,Vector3.ZERO,0.,0.,.97,1);rig.pose_at(.48,Vector3.ZERO,0.,0.,.72,0)
	check(transforms(rig)==reference,"backward seek recovers the same authored pose, independent of previous action")
	model.free()
	check_catalog()
	if failures==0:print("PASS: Nightbloom directional motion, imported sockets, deterministic replay and independent style discovery")
	quit(1 if failures else 0)

func check_catalog()->void:
	var catalog:=Styles.new();catalog.refresh()
	check(catalog.entries.has("owner:lilac_charge") and catalog.entries.has("collaborator:sparse_spores"),"two contributor namespaces discovered without central registration")
	check(catalog.choices("shader","nightbloom","idle").any(func(item):return item.id=="owner:lilac_charge") and catalog.choices("particle","nightbloom","idle").any(func(item):return item.id=="collaborator:sparse_spores"),"layer-specific choices")
	var folder:="user://release-fixtures/style-discovery/"
	for author in ["owner","collaborator"]:DirAccess.make_dir_recursive_absolute(folder+author)
	var a:=Styles.Style.new();a.author_namespace="owner";a.stable_id="sample";a.display_name="Twilight";a.layer="shader"
	var b:=Styles.Style.new();b.author_namespace="collaborator";b.stable_id="sample";b.display_name="Twilight";b.layer="shader"
	check(ResourceSaver.save(a,folder+"owner/sample.tres")==OK and ResourceSaver.save(b,folder+"collaborator/sample.tres")==OK,"independent typed style additions in disposable storage")
	var invalid:=Styles.Style.new();invalid.author_namespace="wrong-author";invalid.stable_id="bad";invalid.display_name="Invalid"
	check(ResourceSaver.save(invalid,folder+"owner/invalid.tres")==OK,"invalid test descriptor isolated")
	catalog.refresh(folder)
	check(catalog.entries.size()==2 and catalog.issues.size()==1,"refresh accepts both valid styles despite bad descriptor")
	var labels:=catalog.choices("shader","nightbloom","idle").map(func(item):return item.label)
	check(labels.has("Twilight · owner") and labels.has("Twilight · collaborator"),"duplicate display names distinguish the author")
