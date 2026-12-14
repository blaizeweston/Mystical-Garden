extends Node3D
const Sources = preload("res://enemy_scene_sources.gd")
## One imported skinned rig, sampled from the actual visible movement and
## committed combat timeline. No decisions, damage, or motion authority.
const ART="res://assets/enemies/wickerthorn_presentation/wickerthorn_review.glb"
const MASK="res://assets/enemies/wickerthorn_presentation/wickerthorn_face_mask.png"
const MODEL_SCALE:=1.10
const STRIDE:=1.28*MODEL_SCALE
const STAB_RADIUS:=1.65
const SHADER=preload("res://assets/shaders/wickerthorn_skin.gdshader")
var source:Node3D
var skin:MeshInstance3D
var skeleton:Skeleton3D
var timeline:AnimationPlayer
var material:ShaderMaterial
var clip:=""
var playback_time:=0.0
var presentation_mode:="idle"
var progress:=0.0
var reveal:=1.0
var camouflage:=0.0
var side:=0
var gait_phase:=0.0
var settle_time:=1.0
var bark_asset:=""

func _ready()->void:
	source=Sources.scene(ART).instantiate();add_child(source)
	source.scale=Vector3.ONE*MODEL_SCALE
	skeleton=source.find_children("*","Skeleton3D",true,false)[0]
	skin=source.find_children("*","MeshInstance3D",true,false)[0]
	skin.name="WickerthornBody"
	timeline=source.find_child("AnimationPlayer",true,false)
	var base:BaseMaterial3D=skin.get_active_material(0)
	material=ShaderMaterial.new();material.shader=SHADER
	material.set_shader_parameter("source_albedo",base.albedo_texture)
	material.set_shader_parameter("source_normal",base.normal_texture)
	var orm:Texture2D=base.get("orm_texture") if base is ORMMaterial3D else base.get("roughness_texture")
	if orm==null:orm=base.get("metallic_texture")
	material.set_shader_parameter("source_orm",orm)
	material.set_shader_parameter("pigment",base.albedo_texture)
	material.set_shader_parameter("face_mask",load(MASK))
	skin.material_override=material
	sample_pose("idle",0.)

func set_bark(asset_id:String,patch:Dictionary,uv:PackedVector2Array,bark:Variant,tone:float)->void:
	bark_asset=asset_id
	material.set_shader_parameter("pigment",patch.texture)
	material.set_shader_parameter("bark_color",Vector3(bark.r,bark.g,bark.b) if bark is Color else bark)
	material.set_shader_parameter("local_tone",tone)
	var center:Vector2=(uv[0]+uv[1]+uv[2])/3.0
	for i in 3:material.set_shader_parameter(["uv_a","uv_b","uv_c"][i],center.lerp(uv[i],.90))

func reset_bark()->void:
	bark_asset=""
	material.set_shader_parameter("camouflage",0.)

func sample_clip(name:String,normalized:float)->void:
	# The draw pose is sampled synchronously, with no animation advancing
	# behind the host's accepted timing or developer inspection.
	if clip!=name:
		timeline.play(name);clip=name
	playback_time=clampf(normalized,0.,1.)*timeline.get_animation(name).length
	timeline.seek(playback_time,true)
	timeline.pause()

func sample_pose(mode:String,at:float,arm:=0)->void:
	presentation_mode=mode;progress=clampf(at,0.,1.);side=clampi(arm,0,1)
	var name:="WickerIdle"
	match mode:
		"wrapped":name="WickerWrap"
		"peel":name="WickerPeel"
		"land":name="WickerLand"
		"dart":name="WickerDart"
		"stab":name="WickerStabR" if side==0 else "WickerStabL"
		"recover":name="WickerRecoverR" if side==0 else "WickerRecoverL"
		"bound":name="WickerBound"
		_:pass
	sample_clip(name,progress)
	reveal=0. if mode=="wrapped" else smoothstep(.28,.84,progress) if mode=="peel" else 1.
	camouflage=1. if mode=="wrapped" else 1.-smoothstep(.18,.90,progress) if mode=="peel" else 0.
	material.set_shader_parameter("reveal",reveal)
	material.set_shader_parameter("camouflage",camouflage if not bark_asset.is_empty() else 0.)

## Actual rearward root travel in the plant's local pose offsets advances
## only while the actor moves. No looping feet during locked tells.
func step_motion(distance:float,delta:float,scale_factor:float)->void:
	if distance>.0015:
		gait_phase=fposmod(gait_phase+distance/maxf(.01,STRIDE*scale_factor),1.)
		settle_time=0.
		sample_pose("dart",gait_phase)
	else:
		settle_time=minf(1.,settle_time+delta/.18)
		if settle_time<1. and presentation_mode=="dart":
			# On stopping, hold the last foot contacts for the brief settle.
			sample_pose("dart",gait_phase)
		else:
			gait_phase=0.
			sample_pose("idle",fposmod(float(preload("res://combat_clock.gd").now())*.001,1.))

func joint(name:String)->Vector3:
	var index:=skeleton.find_bone("mixamorig_"+name)
	if index<0:index=skeleton.find_bone("mixamorig:"+name)
	if index<0:return Vector3.INF
	skeleton.force_update_all_bone_transforms()
	return to_local(skeleton.to_global(skeleton.get_bone_global_pose(index).origin))

func thorn_tip(selected_side:int)->Vector3:
	# The endpoint bone is meaningful for the skinned thorn fork, not an
	# authoritative hitbox or a synthetic projectile emitter.
	return joint(("Right" if selected_side==0 else "Left")+"HandMiddle4")
