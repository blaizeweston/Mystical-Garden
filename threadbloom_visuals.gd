extends RefCounted
## Pure presentation: two flexible filaments and one traveling bead. An actor
## owns a bounded reusable set of meshes, not a projectile or collision volume.
const SEGMENTS:=9
static var strand_mesh:CylinderMesh
static var bead_mesh:SphereMesh
static var silk:StandardMaterial3D
static var gold:StandardMaterial3D

static func _resources()->void:
	if strand_mesh!=null:return
	strand_mesh=CylinderMesh.new();strand_mesh.top_radius=.5;strand_mesh.bottom_radius=.5;strand_mesh.height=1.;strand_mesh.radial_segments=5;strand_mesh.rings=1
	bead_mesh=SphereMesh.new();bead_mesh.radius=.038;bead_mesh.height=.076;bead_mesh.radial_segments=8;bead_mesh.rings=4
	silk=StandardMaterial3D.new();silk.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	silk.albedo_color=Color("#e8c9f4")
	gold=StandardMaterial3D.new();gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	gold.albedo_color=Color("#ffe1a2")

static func _mesh(parent:Node3D,resource:Mesh,material:Material)->MeshInstance3D:
	var instance:=MeshInstance3D.new();instance.mesh=resource;instance.material_override=material
	instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance

static func _point(a:Vector3,b:Vector3,side:Vector3,t:float,phase:float,strand:int)->Vector3:
	var wave:=sin(t*PI)*sin(t*TAU*1.55+phase*TAU+strand*PI)
	return a.lerp(b,t)+side*wave*.06+Vector3.UP*sin(t*PI)*(.07+wave*.03)

static func update(prop:Node3D,point:Vector3,phase:float,active:bool,pulsed:=true)->void:
	var root:=prop.get_node_or_null("ThreadbloomConnection") as Node3D
	if not active or not point.is_finite():
		if root!=null:root.hide()
		return
	var marker:=prop.get_node_or_null("WeaponTip") as Node3D
	if marker==null:return
	if root==null:
		_resources()
		root=Node3D.new();root.name="ThreadbloomConnection";prop.add_child(root);root.top_level=true
		for lane in 2:
			for segment in SEGMENTS:_mesh(root,strand_mesh,silk if lane==0 else gold)
		_mesh(root,bead_mesh,gold).name="Pulse"
	root.global_transform=Transform3D.IDENTITY
	root.show()
	var origin:=marker.global_position
	var end:=point+Vector3.UP*.58
	root.set_meta("source",origin);root.set_meta("endpoint",end)
	var side:Vector3=(end-origin).cross(Vector3.UP).normalized()
	if side.is_zero_approx():side=Vector3.RIGHT
	for lane in 2:
		var from:=origin
		for step in SEGMENTS:
			var along:float=float(step+1)/SEGMENTS
			var to:=_point(origin,end,side,along,phase,lane)
			var mesh:=root.get_child(lane*SEGMENTS+step) as MeshInstance3D
			var delta:=to-from
			var width:=.026 if lane==0 else .011
			mesh.position=(from+to)*.5
			if delta.length_squared()>.000001:
				mesh.basis=Basis(Quaternion(Vector3.UP,delta.normalized())).scaled_local(Vector3(width,delta.length(),width))
			from=to
	var bead:=root.get_node("Pulse") as MeshInstance3D
	bead.visible=pulsed
	bead.position=_point(origin,end,side,clampf(phase,0,1),phase,0)

## Don't reveal an unseen target of another participant. No false contact
## accent is manufactured at the sight boundary.
static func apply_sight(prop:Node3D,observer:Vector3,radius:float)->void:
	var root:=prop.get_node_or_null("ThreadbloomConnection") as Node3D
	if root==null or not root.visible:return
	var a:Vector3=root.get_meta("source");var b:Vector3=root.get_meta("endpoint")
	a.y=observer.y;b.y=observer.y
	if a.distance_to(observer)>radius or b.distance_to(observer)>radius:root.hide()
