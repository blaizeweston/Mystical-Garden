extends Node3D
## One bounded mesh per actual runner hint. Its only input is the captured
## polyline and current visible length. No gameplay mutation or timer.
const Runner=preload("res://mob_sim/abilities/runner_path.gd")
const SIDES:=5
const BARK=Color("#31190d")
const RIDGE=Color("#5e311b")
const TIP=Color("#c6884f")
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

func tube(a:Vector3,b:Vector3,r0:float,r1:float,c0:Color,c1:Color,observer:Vector3,sight:float,
		start_axis:Vector3,end_axis:Vector3)->void:
	if a.distance_squared_to(b)<.000001:return
	var span:=clipped(a,b,observer,maxf(0.,sight-maxf(r0,r1)))
	if span.y<=span.x:return
	if segments==0:geometry.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var aa:=a.lerp(b,span.x);var bb:=a.lerp(b,span.y)
	var left:=lerpf(r0,r1,span.x);var right:=lerpf(r0,r1,span.y)
	# Adjacent sections share their joint ring even around tight bends.
	var side0:=start_axis.cross(Vector3.UP).normalized()
	var side1:=end_axis.cross(Vector3.UP).normalized()
	var up0:=side0.cross(start_axis)
	var up1:=side1.cross(end_axis)
	var n:=side0
	var m:=side1
	for i in SIDES:
		var angle:=TAU*(i+1)/SIDES
		var x:=cos(angle);var y:=sin(angle)
		var next_n:=side0*x+up0*y
		var next_m:=side1*x+up1*y
		var ca:=c0.lerp(RIDGE,.2 if i%2==0 else 0.);var cb:=c1
		vertex(aa+n*left,n,ca);vertex(aa+next_n*left,next_n,ca);vertex(bb+next_m*right,next_m,cb)
		vertex(aa+n*left,n,ca);vertex(bb+next_m*right,next_m,cb);vertex(bb+m*right,m,cb)
		n=next_n;m=next_m
	segments+=1

# The hook folds alongside the cane, then the elbow opens and the point
# follows. All offsets are relative to the one captured capsule radius.
func _hook(base:Vector3,side:Vector3,forward:Vector3,width:float,index:int,
		growth:float,bark:Color,tip:Color,observer:Vector3,sight:float)->void:
	if growth<.025:return
	var vigour:=.5+.5*sin(index*4.27)
	var height:=lerpf(.38,.65,vigour)
	var length:=lerpf(.28,.51,.5+.5*cos(index*1.74))
	var spread:=side*width*length
	var lift:=Vector3.UP*width*height
	var elbow:=base+growth*(spread*.72+lift*.38-forward*width*.17)
	var unfurl:=smoothstep(.13,.96,growth)
	var point:=elbow+growth*((spread*.28+lift*.62)*unfurl+forward*width*lerpf(-.18,.13,unfurl))
	var radius:=width*(.085+.034*vigour)*growth
	var wood:=bark.lerp(tip,.31)
	var hinge:=base.direction_to(point)
	tube(base,elbow,radius,radius*.64,bark,wood,observer,sight,base.direction_to(elbow),hinge)
	tube(elbow,point,radius*.64,.002,wood,tip,observer,sight,hinge,elbow.direction_to(point))

# Two shoots weave around the exact path. Use fixed stations on the full
# path so existing hooks stay rooted when the front moves in either direction.
func sample(event:Dictionary,observer:Vector3,sight:float)->bool:
	clear()
	last_phase=int(event.get("runner_phase",0))
	if last_phase<1 or last_phase>3:return false
	var path:=PackedVector2Array()
	for at in event.runner_points:path.append(Vector2(at[0],at[2]))
	var full:=Runner.length(path)
	var shown:=clampf(float(event.runner_length),0.,full)
	if shown<.0001:return false
	var width:float=event.width
	var pull:=float(event.get("runner_progress",0.)) if last_phase==3 else 0.
	var dim:=smoothstep(0.,.20,pull)
	var tip:=TIP.darkened(dim*.47)
	var walked:=0.
	var previous:=[Vector3.ZERO,Vector3.ZERO]
	var previous_axis:=Vector3.ZERO
	var previous_radius:=[0.,0.]
	var shades:=[BARK.darkened(dim*.33),RIDGE.darkened(dim*.38)]
	for i in range(1,path.size()):
		var edge:=path[i]-path[i-1]
		var span:=edge.length()
		if span<.0001:continue
		var along:=edge/span
		for part in range(0 if i==1 else 1,3):
			var station_end:=walked+.5*part*span
			var distance:=minf(station_end,shown)
			var at:=path[i-1].lerp(path[i],clampf((distance-walked)/span,0.,1.))
			var direction:=along
			if part==2 and i+1<path.size():
				direction=(along+path[i].direction_to(path[i+1])).normalized()
			var forward:=Vector3(direction.x,0.,direction.y)
			var side:=Vector3(-direction.y,0.,direction.x)
			var left:=maxf(0.,shown-distance)
			var station:=2*(i-1)+part
			var angle:=distance*5.5+.46*sin(distance*3.1)
			var coil:=smoothstep(0.,.32,left)
			var fold:=dim*(1.-smoothstep(0.,.86,left))
			var scale_here:=(1.-.46*distance/full)*(1.-.38*dim-.30*fold)
			var center:=Vector3(at.x,.13*scale_here+.10*fold,at.y)
			var braid:=(side*cos(angle)*.19+Vector3.UP*sin(angle)*.093)*width*coil*scale_here
			for lane in 2:
				var shoot:=center+braid*(1. if lane==0 else -1.)
				var girth:=.155 if lane==0 else .128
				var radius:=width*girth*scale_here*lerpf(.025,1.,smoothstep(0.,.22,left))
				if station>0:
					tube(previous[lane],shoot,previous_radius[lane],radius,shades[lane],shades[lane].lerp(tip,.6*(1.-coil)),observer,sight,previous_axis,forward)
				previous[lane]=shoot
				previous_radius[lane]=radius
			previous_axis=forward
			if station_end>=shown:
				last_front=at
				if segments>0:geometry.surface_end()
				return segments>0
			# Vary spacing, side, emergence and size without touching gameplay RNG.
			if station>=3 and station%5!=0:
				var sign_:=-1. if (station+floori(station/7.))%2==0 else 1.
				var outer:=0 if cos(angle)*sign_>0. else 1
				var opening:=smoothstep(.025,.36+.13*sin(station*2.7),left)
				var growth:=opening*(1.-.47*dim)*(1.-fold)
				_hook(previous[outer],side*sign_,forward,width,station,growth,shades[outer],tip,observer,sight)
		walked+=span
	if segments>0:geometry.surface_end()
	return segments>0
