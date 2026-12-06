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
	check(art.material.get_shader_parameter("source_albedo") is Texture2D and art.material.get_shader_parameter("source_normal") is Texture2D and art.material.get_shader_parameter("source_orm") is Texture2D,"source bark, normal and surface maps retained")
	check(art.skeleton.get_bone_count()==58 and model.find_children("*","MeshInstance3D",true,false).size()==1,"original 58-joint skinned creature, no duplicate meshes")
	for clip_name in ["WickerIdle","WickerWrap","WickerPeel","WickerLand","WickerDart","WickerStabR","WickerStabL","WickerRecoverR","WickerRecoverL","WickerBound"]:
		check(art.timeline.has_animation(clip_name),"authored clip "+clip_name)
	art.sample_pose("wrapped",0.)
	var left:Vector3=art.thorn_tip(1);var right:Vector3=art.thorn_tip(0)
	check(left.is_finite() and right.is_finite() and art.reveal==0. and art.material.get_shader_parameter("face_mask")!=null,"wrapped face is dark and the split mask is bound")
	art.sample_pose("peel",.28)
	check(art.thorn_tip(1).distance_to(left)>.20 and art.thorn_tip(0).distance_to(right)<.09,"one arm peels before the second arm releases")
	art.sample_pose("peel",.85)
	check(art.reveal>.9 and art.camouflage<.1,"sage glow appears only through the reveal while bark releases")
	art.sample_pose("idle",0.)
	var neutral:Vector3=art.joint("Hips")
	art.sample_pose("land",0.)
	check(art.joint("Hips").y<neutral.y-.10 and art.joint("LeftToeBase").y<.18,"root feet catch the ground and the torso compresses on landing")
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
	second.free();model.free()
	if not failed:print("PASS: Wickerthorn imported plant poses, face mask, actual distance and independent actor materials")
	quit(1 if failed else 0)
