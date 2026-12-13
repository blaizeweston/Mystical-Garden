extends Node3D
## The Blender take is an editable pose library. Only the committed warning
## and the accepted release may drive its cast in a live encounter.
const SCENE := preload("res://assets/enemies/blightbell_presentation/widows_veil.glb")
const SKIN := preload("res://assets/shaders/blightbell.gdshader")
const VEINS := preload("res://assets/enemies/blightbell_presentation/veins.png")
const Venom := preload("res://blightbell_venom.gd")
var surface := ShaderMaterial.new()
var bell: MeshInstance3D
var stem: MeshInstance3D
var timeline: AnimationPlayer
var sampled := -1.
var released := -1.

func install(parent: Node3D) -> void:
	name="BlightbellPresentation"
	parent.add_child(self)
	scale=Vector3.ONE*Venom.SIZE
	var source:=SCENE.instantiate()
	add_child(source)
	bell=source.get_node("Veil")
	stem=source.get_node("Bast")
	surface.shader=SKIN
	surface.set_shader_parameter("veins",VEINS)
	for part in [stem,bell]:
		part.material_override=surface
		part.custom_aabb=AABB(Vector3(-1.6,-1.6,-1.6),Vector3(3.2,4.6,3.2))
	timeline=source.get_node("AnimationPlayer")
	timeline.play("HighCast")
	timeline.pause()
	sample(1.)

func sample(frame: float, hit := false) -> void:
	surface.set_shader_parameter("flashing",float(hit))
	if is_equal_approx(sampled,frame):return
	sampled=frame
	timeline.seek(frame/24.,true)
	surface.set_shader_parameter("charge",smoothstep(40.,57.,frame)*(1.-smoothstep(68.,80.,frame)))

func live(actor: Dictionary, winding: bool, cue: Dictionary, position_in_floor: Vector3, now: int) -> void:
	var model: Node3D=actor.model
	model.position=Vector3.ZERO
	model.rotation.x=0.
	model.rotation.z=0.
	var hit := now<int(actor.get("hit_until",0))
	if winding:
		released=-1.
		var target: Vector3=cue.get("target",position_in_floor)
		var dir:=target-position_in_floor
		if dir.length_squared()>.00001:model.rotation.y=atan2(dir.x,dir.z)
		var total:=maxf(.001,float(cue.get("total",1.6)))
		var w:=clampf(1.-float(cue.get("remaining",total))/total,0.,1.)
		sample(27.+41.*w,hit)
		return
	if actor.botanical_recovery and cue.has("blight_age"):
		released=now-float(cue.blight_age)*1000.
	if actor.botanical_recovery and released>=0. and now>=released:
		sample(minf(120.,68.+(now-released)*.026),hit)
	else:
		released=-1.
		sample(1.+25.*(.5-.5*cos(now*.0025)),hit)
