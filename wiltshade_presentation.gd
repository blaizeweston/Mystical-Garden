extends Node3D
## Widow's Fan. The simulation owns copy creation, identity and exchange.
## Both versions sample the same Blender meshes, with a private material.
const SOURCE = preload("res://assets/enemies/wiltshade_presentation/widows_fan.glb")
const SKIN = preload("res://assets/shaders/wiltshade.gdshader")
const SPELL_SECONDS := 1.45
const LINK_SECONDS := 1.75
const POSES := [17.,42.,53.,62.,68.,77.,90.]
static var meshes := {}
static var bud: ArrayMesh
var skin := ShaderMaterial.new()
var crown := Node3D.new()
var fans: MeshInstance3D
var lily: MeshInstance3D
var charge := MeshInstance3D.new()
var released := -1
var pending := ""
var last_time := -1

# Five folded petals at the existing warning socket. One shared surface.
static func _bud() -> ArrayMesh:
	var petals := SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 5:
		var axis := Vector3.UP.rotated(Vector3.BACK,TAU*i/5.)
		var side := axis.cross(Vector3.BACK)*.155
		var mid := axis*.26
		var tip := axis*.57 + Vector3.BACK*.16
		for p in [Vector3.ZERO,mid-side,tip,Vector3.ZERO,tip,mid+side]:
			petals.set_color(Color("#fff6cb") if p==Vector3.ZERO else Color("#ed9c8c") if p==tip else Color("#be4756"))
			petals.add_vertex(p)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	petals.set_material(paint)
	return petals.commit()

func _piece(label: String, parent: Node3D) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = meshes[label]
	part.name = label
	part.material_override = skin
	parent.add_child(part)
	return part

func install(model: Node3D) -> void:
	if meshes.is_empty():
		var scene := SOURCE.instantiate()
		for part in scene.get_children():
			if part is MeshInstance3D:meshes[part.name] = part.mesh
		scene.free()
		bud = _bud()
	skin.shader = SKIN
	name = "TwistedTree"
	model.add_child(self)
	_piece("Rootstock",self)
	crown.name = "WiltCrown"
	add_child(crown)
	fans = _piece("Fans",crown)
	lily = _piece("OriginalBloom",crown)
	for part in [fans,lily]:
		part.custom_aabb = AABB(Vector3(-1.45,.35,-.95),Vector3(2.9,2.2,1.9))
	var origin := Node3D.new()
	origin.name = "SpellOrigin"
	origin.position = Vector3(.02,1.26,.23)
	crown.add_child(origin)
	charge.name = "SpellCharge"
	charge.mesh = bud
	charge.rotation.x = -.57
	charge.position = origin.position
	crown.add_child(charge)
	sample("",0.,-1.,0.)

func set_copy(is_copy: bool) -> void:
	lily.visible = not is_copy
	skin.set_shader_parameter("echo",float(is_copy))
	if is_copy:
		charge.hide()
		released = -1
		pending = ""

func _pose(frame: float) -> void:
	var hi := 1
	while hi<POSES.size()-1 and POSES[hi]<frame:hi+=1
	var t := inverse_lerp(POSES[hi-1],POSES[hi],frame)
	for i in POSES.size()-1:
		var weight := t if i+1==hi else 1.-t if i+2==hi else 0.
		if not is_equal_approx(fans.get_blend_shape_value(i),weight):
			fans.set_blend_shape_value(i,weight)
			lily.set_blend_shape_value(i,weight)

func sample(action: String, draw: float, age: float, time: float, hit := false) -> void:
	var copy := action=="copy"
	set_copy(copy)
	var casting := action!="" and not copy
	var link := action=="wilt_link"
	var frame := 17.
	var light := 0.
	charge.visible = casting and age<0.
	if charge.visible:
		frame = lerpf(17.,42.,draw/.34) if draw<.34 else lerpf(42.,56. if link else 62.,(draw-.34)/.66)
		light = .14+.86*draw
		charge.scale = Vector3.ONE*(.07+light*(.27 if action=="wilt_manifest" else .19))
	else:
		charge.scale = Vector3.ONE
	if casting and age>=0.:
		frame = minf(90.,(56. if link else 62.) + age*36.)
		light = 1.-smoothstep(0.,.33,age)
	_pose(frame)
	# Sway about the knot, keeping the rootstock fixed to the floor.
	var knot := Vector3(.021,1.02,0.)
	crown.rotation.z = .033*sin(time*1.63)
	crown.rotation.x = .021*cos(time*1.28)
	crown.position = knot - crown.basis*knot
	skin.set_shader_parameter("charge",light)
	skin.set_shader_parameter("flash",float(hit))

func live(cue: Dictionary, winding: bool, recovery: bool, copy: bool, now: int, hit: bool) -> void:
	if now<last_time or now-last_time>300 or copy:
		pending = ""
		released = -1
	last_time = now
	var draw := 0.
	var age := -1.
	if winding and not copy:
		var mode: String = cue.get("mode","")
		pending = "wilt_manifest" if mode=="wilt_manifest" or cue.has("manifest_sites") else "wilt_link" if mode=="wilt_link" else "wilt_windup"
		var duration := LINK_SECONDS if pending=="wilt_link" else SPELL_SECONDS
		draw = clampf(1.-float(cue.get("remaining",duration))/duration,0.,1.)
		released = -1
	elif pending!="":
		if released<0:released = now
		age = float(now-released)*.001
		if not recovery or age>=1.:
			pending = ""
			released = -1
	sample("copy" if copy else pending,draw,age,float(now)*.001,hit)
