extends Node3D
## One bounded mesh per actual runner hint. Its only input is the captured
## polyline and current visible length. No gameplay mutation or timer.
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const SIDES:=6
const BARK=Color("#4e3020")
const RIDGE=Color("#79533a")
const TIP=Color("#b99b72")
var geometry:=ImmediateMesh.new()
var visual:MeshInstance3D
var segments:=0
var last_front:=Vector2.INF
var last_phase:=-1

func _ready()->void:
	visual=MeshInstance3D.new()
	visual.name="ThornRunnerMesh"
	visual.mesh=geometry
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.91
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	visual.material_override=material
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)

func clear()->void:
	geometry.clear_surfaces();segments=0;last_front=Vector2.INF

## Trim the segment itself, never generate new thorn tips at the sight
## boundary. A margin for the tube keeps entire decorative geometry in sight.
static func clipped(a:Vector3,b:Vector3,observer:Vector3,sight:float)->Vector2:
	var d:=Vector2(b.x-a.x,b.z-a.z)
	var o:=Vector2(a.x-observer.x,a.z-observer.z)
	var aa:=d.length_squared()
	if aa<.00000001:return Vector2(0.,1.) if o.length()<sight else Vector2.ZERO
	var bb:=2.*o.dot(d);var cc:=o.length_squared()-sight*sight
	var disc:=bb*bb-4.*aa*cc
	if disc<0.:return Vector2.ZERO
	var lo:=maxf(0.,(-bb-sqrt(disc))/(2.*aa))
	var hi:=minf(1.,(-bb+sqrt(disc))/(2.*aa))
	return Vector2(lo,hi) if hi>lo else Vector2.ZERO

func vertex(at:Vector3,normal:Vector3,tint:Color)->void:
	geometry.surface_set_color(tint);geometry.surface_set_normal(normal)
	geometry.surface_add_vertex(at)

func tube(a:Vector3,b:Vector3,r0:float,r1:float,c0:Color,c1:Color,observer:Vector3,sight:float)->void:
	if a.distance_squared_to(b)<.000001:return
	var span:=clipped(a,b,observer,maxf(0.,sight-maxf(r0,r1)))
	if span.y<=span.x:return
	if segments==0:geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var aa:=a.lerp(b,span.x);var bb:=a.lerp(b,span.y)
	var left:=lerpf(r0,r1,span.x);var right:=lerpf(r0,r1,span.y)
	var direction:Vector3=(b-a).normalized()
	var side:=direction.cross(Vector3.UP).normalized()
	if side.is_zero_approx():side=Vector3.RIGHT
	var up:=side.cross(direction).normalized()
	for i in SIDES:
		var ang:=TAU*i/SIDES;var end:=TAU*(i+1)/SIDES
		var n:=side*cos(ang)+up*sin(ang);var m:=side*cos(end)+up*sin(end)
		var ca:=c0.lerp(RIDGE,.2 if i%2==0 else 0.);var cb:=c1
		vertex(aa+n*left,n,ca);vertex(aa+m*left,m,ca);vertex(bb+m*right,m,cb)
		vertex(aa+n*left,n,ca);vertex(bb+m*right,m,cb);vertex(bb+n*right,n,cb)
	segments+=1

func sample(event:Dictionary,observer:Vector3,sight:float)->bool:
	clear()
	last_phase=int(event.get("runner_phase",0))
	if last_phase<1 or last_phase>3:return false
	var path:=PackedVector2Array()
	for at in event.runner_points:path.append(Vector2(at[0],at[2]))
	var full:=Runner.length(path)
	var visible_length:=clampf(float(event.runner_length),0.,full)
	var shown:=Runner.slice(path,0.,visible_length)
	if shown.size()<2:return false
	last_front=shown[-1]
	var width:float=event.width
	var shrink:=.52 if last_phase==3 else 1.
	var bark:=BARK.darkened(.27) if last_phase==3 else BARK
	var pale:=TIP.darkened(.36) if last_phase==3 else TIP
	var walked:=0.
	for i in range(1,shown.size()):
		var a2:=shown[i-1];var b2:=shown[i];var span:=a2.distance_to(b2)
		if span<.0001:continue
		var dir:=(b2-a2).normalized()
		var side:=Vector3(-dir.y,0,dir.x)
		var a:=Vector3(a2.x,.065+.045*shrink,a2.y)
		var b:=Vector3(b2.x,.065+.045*shrink,b2.y)
		# Thick at the botanical opening, tapering precisely to the front.
		var radius:=minf(.15,width*.29)*shrink
		var r0:=radius*lerpf(1.,.57,walked/maxf(.001,full))
		var tip_factor:=minf(1.,maxf(.06,(visible_length-walked-span)/.18))
		var r1:=radius*lerpf(1.,.57,(walked+span)/maxf(.001,full))*tip_factor
		tube(a,b,r0,r1,bark,bark,observer,sight)
		# Short lateral hooked thorns, strictly behind the advancing front
		# and inside the existing capsule. No interpolated contact event.
		if span>.10 and walked>.28 and visible_length-walked-span>.07:
			var middle:=a.lerp(b,.48)
			for sign_ in [-1.,1.]:
				var outer:Vector3=middle+side*float(sign_)*width*.48+Vector3.UP*.09*shrink
				var hook:Vector3=outer+side*float(sign_)*width*.16+Vector3.UP*.12*shrink-Vector3(dir.x,0,dir.y)*.055
				tube(middle,outer,r0*.59,r0*.35,bark,RIDGE,observer,sight)
				tube(outer,hook,r0*.35,.004,RIDGE,pale,observer,sight)
		walked+=span
	if segments>0:geometry.surface_end()
	return segments>0
