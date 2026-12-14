extends Node3D
## The rig is in place. Only the host moves the creature or resolves an attack.
const Sources = preload("res://enemy_scene_sources.gd")
const Geometry = preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const ART = "res://assets/enemies/wickerthorn_presentation/wickerthorn_unspool.glb"
const SHADER = preload("res://assets/shaders/wickerthorn_skin.gdshader")
const STRIDE := 1.48
# Native frame numbers in the 30 Hz study. Flight between 54 and 62 is
# omitted because the real release places the actor directly at its mark.
const FRAMES := {
	"idle": Vector2(79,102), "wrapped": Vector2(30,30), "peel": Vector2(30,54),
	"land": Vector2(63,79), "dart": Vector2(106,136), "bound": Vector2(48,54),
	"stab": Vector2(145,160), "recover": Vector2(160,180)
}
# Trunk centerlines in the four GLBs, bottom to top of the usable bark.
# C leans far from its pivot. D splits into exposed legs below the grip.
const SPINES := {
	"tree_a": [Vector3(.005,.085,.0), Vector3(.01,.283,-.028)],
	"tree_b": [Vector3(.003,.05,-.014), Vector3(-.003,.30,-.016)],
	"tree_c": [Vector3(.313,.082,.0), Vector3(.213,.302,-.002)],
	"tree_d": [Vector3(-.023,.186,.01), Vector3(-.008,.356,0)]
}
var source:Node3D
var skin:MeshInstance3D
var skeleton:Skeleton3D
var timeline:AnimationPlayer
var material:ShaderMaterial
var playback_time:=0.0
var presentation_mode:="idle"
var progress:=0.0
var reveal:=1.0
var camouflage:=0.0
var side:=0
var gait_phase:=0.0
var settle_time:=1.0
var bark_asset:=""

const BODY_BOUNDS:=AABB(Vector3(-1.6,-.16,-1.5),Vector3(3.2,2.65,3.4))
var surfaces:Array[ShaderMaterial]=[]
var grip_yaw:=0.0
var _grip_offsets:=PackedVector3Array()
var _release:=PackedVector2Array()
var _holding:=false

func _ready()->void:
	source=Sources.scene(ART).instantiate()
	add_child(source)
	skeleton=source.find_children("*","Skeleton3D",true,false)[0]
	skin=source.find_children("*","MeshInstance3D",true,false)[0]
	skin.name="WickerthornBody"
	# The rest mesh is in Blender study space, whereas all samples play in place.
	skin.custom_aabb=BODY_BOUNDS
	timeline=source.find_child("AnimationPlayer",true,false)
	timeline.play("Unspool")
	for i in skin.mesh.get_surface_count():
		var mat:=ShaderMaterial.new()
		mat.shader=SHADER
		mat.set_shader_parameter("kind",i)
		surfaces.append(mat)
		skin.set_surface_override_material(i,mat)
	material=surfaces[0]
	sample_pose("idle",0.)

func set_bark(asset_id:String,patch:Dictionary,prop:Dictionary,bark:Variant,tone:float,anchor:Vector3,growth:float)->void:
	bark_asset=asset_id
	var uv:PackedVector2Array=patch.uv
	var center:Vector2=(uv[0]+uv[1]+uv[2])/3.0
	for mat in surfaces:
		mat.set_shader_parameter("pigment",patch.texture)
		mat.set_shader_parameter("bark_color",Vector3(bark.r,bark.g,bark.b) if bark is Color else bark)
		mat.set_shader_parameter("local_tone",tone)
		for i in 3:mat.set_shader_parameter(["uv_a","uv_b","uv_c"][i],center.lerp(uv[i],.90))
	_fit_perch(prop,patch.bounds,patch.trunk,anchor,growth)

func reset_bark()->void:
	bark_asset=""
	_grip_offsets.clear()
	_release.clear()
	_holding=false
	for mat in surfaces:mat.set_shader_parameter("camouflage",0.)

# Compute the wrap once on assignment, never on the physics or navigation mesh.
# The cast starts outside the bark, so a split trunk catches the outer roots.
func _fit_perch(prop:Dictionary,bounds:AABB,trunk:TriangleMesh,anchor:Vector3,growth:float)->void:
	var pose:=Geometry.placed_pose(bounds,Geometry.plant_basis(prop,bounds),prop.center,prop.get("elevation",0.))
	var spine:Array=SPINES[bark_asset]
	var bottom:Vector3=spine[0]
	var top:Vector3=spine[1]
	var facing:=anchor-pose*bottom.lerp(top,.58)
	grip_yaw=atan2(facing.x,facing.z)
	var space:=Transform3D(Basis(Vector3.UP,grip_yaw).scaled(Vector3.ONE*growth),anchor).affine_inverse()*pose
	var height:=space.basis.y.length()
	var width:=.03 if bark_asset=="tree_b" else .13 if bark_asset=="tree_d" else .096
	var span:=clampf(.32/(width*height),.42,1.)
	_sample(30.)
	_holding=false
	_grip_offsets.clear()
	_release.clear()
	for i in skeleton.get_bone_count():
		var part:=String(skeleton.get_bone_name(i))
		var p:=skeleton.get_bone_pose_position(i)
		# In the Blender binding pose, the host axis is 1.10 m behind the
		# neutral stance with the narrow reference tree's slight lean.
		var angle:=atan2(p.x-.008+.04*(p.y-1.),p.z+1.10+.132)
		var hook:=part.begins_with("Hook.")
		var needle:=part.begins_with("Needle.")
		if hook and angle>PI*.5:angle-=TAU
		if needle and angle<-PI*.5:angle+=TAU
		var level:=clampf((p.y-.38)/1.70,0.,1.)
		var axis:=bottom.lerp(top,level)
		var radial:=Vector3.BACK.rotated(Vector3.UP,grip_yaw-float(prop.yaw)+angle*span)
		var contact:=trunk.intersect_segment(axis+radial*.33,axis)
		var point:Vector3=contact.get("position",axis+radial*width)
		var lift:=.036 if hook else .022
		if part=="Crown":lift=-.018
		var target:=space*point+(space.basis*radial).normalized()*lift
		_grip_offsets.append(target-p)
		var tip:=float(part.get_slice(".",1).to_int())/14. if hook else 0.
		_release.append(Vector2(38.-4.*tip,52.-4.*tip) if hook else Vector2(43.,54.))
	# Include the displaced trunk in frustum culling while the body clings.
	skin.custom_aabb=BODY_BOUNDS.merge(AABB(space*bottom,Vector3.ZERO).expand(space*top).grow(width*height*2.+.35))

func _sample(frame:float)->void:
	playback_time=frame/30.
	timeline.seek(playback_time,true)
	timeline.pause()

func sample_pose(mode:String,at:float,arm:=0)->void:
	presentation_mode=mode
	progress=clampf(at,0.,1.)
	side=clampi(arm,0,1)
	if mode=="wrapped" and _holding:return
	_holding=mode=="wrapped"
	var interval:Vector2=FRAMES.get(mode,FRAMES.idle)
	var frame:=lerpf(interval.x,interval.y,progress)
	if side==1 and mode in ["stab","recover"]:frame+=43.
	_sample(frame)
	if mode in ["wrapped","peel"]:
		for i in _grip_offsets.size():
			var window:=_release[i]
			var weight:=1.-smoothstep(window.x,window.y,frame)
			skeleton.set_bone_pose_position(i,skeleton.get_bone_pose_position(i)+weight*_grip_offsets[i])
	reveal=0. if mode=="wrapped" else smoothstep(.28,.84,progress) if mode=="peel" else 1.
	camouflage=1. if mode=="wrapped" else 1.-smoothstep(.18,.90,progress) if mode=="peel" else 0.
	for mat in surfaces:
		mat.set_shader_parameter("reveal",reveal)
		mat.set_shader_parameter("camouflage",camouflage if not bark_asset.is_empty() else 0.)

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

func joint(bone:String)->Vector3:
	var index:=skeleton.find_bone(bone)
	if index<0:return Vector3.INF
	return to_local(skeleton.to_global(skeleton.get_bone_global_pose(index).origin))

func thorn_tip(selected_side:int)->Vector3:
	return joint("Hook.14" if selected_side==0 else "Needle.14")
