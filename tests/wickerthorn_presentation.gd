extends SceneTree
const Models=preload("res://enemy_redesign_prototype_models.gd")
const Art=preload("res://wickerthorn_presentation.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:failed=true;printerr("FAIL Wickerthorn art: ",note)
	else:print("PASS ",note)

func run()->void:
	var prefix:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(prefix) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="wickerthorn_presentation":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var model:=Models.make_model("thornmaw");root.add_child(model)
	var art:Node3D=model.get_node("WickerthornPresentation")
	var triangles:=0
	for i in art.skin.mesh.get_surface_count():
		triangles+=int(art.skin.mesh.surface_get_array_index_len(i)/3.)
	check(triangles>0 and triangles<=10000 and art.skeleton.get_bone_count()==115 and model.find_children("*","MeshInstance3D",true,false).size()==1,"single optimized cane rig within geometry budget")
	check(art.timeline.has_animation("Unspool") and art.timeline.get_animation("Unspool").length>=223./30.,"in-place study covers wrap through both recoveries")
	check(art.surfaces.size()==3 and art.skin.get_active_material(2).get_shader_parameter("kind")==2,"bark, leaf and isolated sage split surfaces")
	art.sample_pose("wrapped",0.)
	var left:Vector3=art.thorn_tip(1);var right:Vector3=art.thorn_tip(0)
	check(left.is_finite() and right.is_finite() and art.reveal==0. and art.surfaces[2].get_shader_parameter("reveal")==0.,"the split stays dark until reveal")
	art.sample_pose("peel",.28)
	check(art.thorn_tip(0).distance_to(right)>.20 and art.thorn_tip(1).distance_to(left)<.09,"one arm peels before the second arm releases")
	art.sample_pose("peel",.85)
	check(art.reveal>.9 and art.camouflage<.1,"sage glow appears only through the reveal while bark releases")
	art.sample_pose("idle",0.)
	var neutral:Vector3=art.joint("Braid.0.00")
	art.sample_pose("land",0.)
	check(art.joint("Braid.0.00").y<neutral.y-.10 and art.joint("Runner.0.07").y<.18,"root feet catch the ground and the torso compresses on landing")
	for arm in [0,1]:
		art.sample_pose("stab",.60,arm)
		var load_tip:Vector3=art.thorn_tip(arm)
		art.sample_pose("stab",1.,arm)
		var hit_tip:Vector3=art.thorn_tip(arm)
		print("STAB tip arm=",arm," load=",load_tip," hit=",hit_tip)
		check(hit_tip.z>1.25 and hit_tip.z<1.78 and hit_tip.z>load_tip.z+.6,"selected thorn arm snaps in the marked narrow direction")
		art.sample_pose("recover",0.,arm)
		check(art.thorn_tip(arm).distance_to(hit_tip)<.025,"accepted contact and first recovery pose match")
		art.sample_pose("recover",1.,arm)
		check(art.thorn_tip(arm).z<hit_tip.z-.6,"the same cane retracts after the stab")
	art.gait_phase=0.;art.step_motion(.25,.016,1.)
	var phase:float=art.gait_phase
	check(art.presentation_mode=="dart" and is_equal_approx(phase,.25/Art.STRIDE),"root gait advances only by actual visual travel")
	art.step_motion(0.,.016,1.)
	check(is_equal_approx(float(art.gait_phase),phase),"stationary foot settle does not march in place")
	var second:=Models.make_model("thornmaw");root.add_child(second)
	var other:Node3D=second.get_node("WickerthornPresentation")
	other.sample_pose("wrapped",0.)
	check(art.material!=other.material and art.reveal==1. and other.reveal==0.,"separate actor material and face states")
	check_wrap(model,art)
	second.free();model.free()
	if not failed:print("PASS: Wickerthorn imported plant poses, sage split, actual distance and independent actor materials")
	quit(1 if failed else 0)


func check_wrap(model:Node3D,art:Node3D)->void:
	const Scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd")
	var scenery:=Scenery.new()
	scenery.env_key="wilds"
	var prop:={"kind":"tree","center":Vector2(6.,-2.),"family":0,"variant":0,"tint":.55,"elevation":.15}
	for asset_id in ["tree_a","tree_b","tree_c","tree_d"]:
		prop.family=1 if asset_id=="tree_d" else 0
		for k in 120:
			prop.id=str(k)
			if scenery.choose(prop,"tree")==asset_id:break
		var asset:=scenery.asset(asset_id)
		var tree:TriangleMesh=asset.mesh.generate_triangle_mesh()
		for n in 2:
			prop.yaw=.37+2.4*n
			prop.height=3.2+2.9*n
			var growth:=1.+.21*n
			var anchor:=Vector3(prop.center.x,0.,prop.center.y+1.35)
			var pose:=Art.Geometry.placed_pose(asset.bounds,Art.Geometry.plant_basis(prop,asset.bounds),prop.center,prop.elevation)
			Models.wicker_bark(model,prop,Vector3.RIGHT,anchor,growth)
			art.sample_pose("wrapped",0.)
			var body:=Transform3D(Basis(Vector3.UP,art.grip_yaw).scaled(Vector3.ONE*growth),anchor)
			var contacts:=0
			for chain in ["Hook","Needle"]:
				for i in range(0,15,2):
					var pt:Vector3=pose.affine_inverse()*(body*art.joint(chain+".%02d"%i))
					# Probe a small physical neighborhood on the actual rotated bark.
					var reach:=.10/float(prop.height)
					for axis in [Vector3.RIGHT,Vector3.BACK,Vector3.UP]:
						if not tree.intersect_segment(pt-axis*reach,pt+axis*reach).is_empty():
							contacts+=1
							break
			print("BARK ",asset_id," h=",prop.height," found=",contacts,"/16")
			check(art.bark_asset==asset_id and contacts>=14 and art.material.get_shader_parameter("pigment")==asset.material.albedo_texture,"both canes fit selected "+asset_id+" and sample its bark")
			var tip:Vector3=art.thorn_tip(1)
			art.sample_pose("peel",.28)
			check(tip.distance_to(art.thorn_tip(1))<.09,"second cane remains pinned at early release")
			art.sample_pose("wrapped",0.)
			check(tip.distance_to(art.thorn_tip(1))<.002,"cancelled release restores the original wrap")
			Models.wicker_reset_bark(model)
			art.sample_pose("stab",1.,1)
			check(art.thorn_tip(1).z>1.25 and art.material.get_shader_parameter("camouflage")==0.,"no residual fitting after leaving the host")
