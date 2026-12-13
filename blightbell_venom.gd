extends MeshInstance3D
## One visual bead per admitted pool. All paths are sampled from the
## original mouth and the existing activation deadline, never a hit test.
const SIZE := .83
# HighCast frame 68, local -Y down the throat in the imported Veil mesh.
const SOCKET := Vector3(.10958,2.63302,.65548)
static var droplet: ArrayMesh

static func origin(at: Vector3, aim: Vector3, growth: int, body_scale: float) -> Vector3:
	var dir := aim-at
	var yaw := atan2(dir.x,dir.z) if dir.length_squared() > .00001 else 0.
	return at + SOCKET.rotated(Vector3.UP,yaw) * SIZE * body_scale * (1.+growth*.07)

static func arc(start: Vector3, end: Vector3, t: float) -> Vector3:
	var distance := Vector2(end.x-start.x,end.z-start.z).length()
	# A steep initial tangent and a falling finish, including short shots.
	return start.lerp(end,t) + Vector3.UP * (start.y-end.y+maxf(2.6,distance*1.54))*t*(1.-t)

static func make_drop() -> ArrayMesh:
	var profile := [Vector2(-.48,.004),Vector2(-.22,.035),Vector2(-.05,.092),Vector2(.035,.105),Vector2(.1,.072),Vector2(.13,.004)]
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in profile:
		for i in 8:
			builder.set_color(Color("#eac6ff") if i==1 else Color("#872de8"))
			builder.add_vertex(Vector3(p.y*cos(TAU*i/8.),p.x,p.y*sin(TAU*i/8.)))
	for j in profile.size()-1:
		for i in 8:
			var a := j*8+i
			var b := j*8+(i+1)%8
			for index in [a,b,a+8,b,b+8,a+8]:builder.add_index(index)
	builder.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.2
	mat.emission_enabled=true
	mat.emission=Color("#9d30fa")
	mat.emission_energy_multiplier=.39
	builder.set_material(mat)
	return builder.commit()

func _init() -> void:
	if droplet==null:droplet=make_drop()
	mesh=droplet
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sample(start: Vector3, end: Vector3, t: float, observer: Vector3, sight: float) -> void:
	visible=false
	if t<0. or t>=1.:return
	var at := arc(start,end,t)
	var tangent := (arc(start,end,t+.002)-arc(start,end,t-.002)).normalized()
	if tangent.is_zero_approx():return
	var stretch := clampf(at.distance_to(start)*2.,.12,1.)*(1.-.8*smoothstep(.91,1.,t))
	for point in [at-tangent*.48*stretch,at+tangent*.13*stretch]:
		if Vector2(point.x-observer.x,point.z-observer.z).length()>sight:return
	position=at
	quaternion=Quaternion(Vector3.UP,tangent)
	scale=Vector3(1.,stretch,1.)
	visible=true

static func draw(hint: Dictionary, event: Dictionary, target: Vector3, observer: Vector3, sight: float) -> void:
	hint.mesh.show()
	if event.active:
		if hint.has("venom"):hint.venom.hide()
		return
	if not hint.has("venom"):
		hint.venom=new()
		hint.root.add_child(hint.venom)
	var p: Array=event.blight_origin
	hint.venom.sample(Vector3(p[0],p[1],p[2]),target,event.blight_phase,observer,sight)
	if not hint.root.visible and hint.venom.visible:
		hint.mesh.hide()
		if hint.has("label"):hint.label.hide()
		hint.root.show()
