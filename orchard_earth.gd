extends RefCounted
## Local, time-sampled wood, displaced loam and leaves. One reusable surface per
## active display. No physics bodies, persistent particles or free-running clock.
const Rules=preload("res://orchard_moves.gd")
static var finish:StandardMaterial3D

static func root_tube(tool:SurfaceTool,points:Array[Vector3],widths:Array[float],offset:float)->void:
	const SIDES:=9
	var rings:Array[PackedVector3Array]=[];var normals:Array[PackedVector3Array]=[];var lengths:Array[float]=[0.0]
	for i in points.size():
		var axis:Vector3=(points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
		var side:=axis.cross(Vector3.UP).normalized()
		if side.length_squared()<.001:side=Vector3(points[i].x,0,points[i].z).normalized()
		var up:=side.cross(axis).normalized()
		var ring:=PackedVector3Array();var directions:=PackedVector3Array()
		for j in SIDES+1:
			var a:=TAU*float(j)/SIDES
			var normal:=side*cos(a)+up*sin(a)
			var width:=widths[i]*(1.0+.10*sin(a*3.0+offset+i*.61))
			ring.append(points[i]+normal*width);directions.append(normal)
		rings.append(ring);normals.append(directions)
		if i>0:lengths.append(lengths.back()+points[i].distance_to(points[i-1]))
	for i in range(points.size()-1):
		for j in SIDES:
			for pair:Vector2i in [Vector2i(i,j),Vector2i(i,j+1),Vector2i(i+1,j),Vector2i(i,j+1),Vector2i(i+1,j+1),Vector2i(i+1,j)]:
				tool.set_uv(Vector2(float(pair.y)/SIDES+offset,lengths[pair.x]*.48))
				tool.set_normal(normals[pair.x][pair.y]);tool.add_vertex(rings[pair.x][pair.y])

static func surface(parent:Node3D)->MeshInstance3D:
	if finish==null:
		finish=StandardMaterial3D.new()
		finish.cull_mode=BaseMaterial3D.CULL_DISABLED
		finish.vertex_color_use_as_albedo=true
		finish.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		finish.vertex_color_is_srgb=true
		finish.roughness=.95
		finish.metallic_specular=.10
	var node:=MeshInstance3D.new()
	node.mesh=ImmediateMesh.new()
	node.name="LoosenedEarth"
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override=finish
	parent.add_child(node)
	return node

static func tri(m:ImmediateMesh,a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
	var normal:=(b-a).cross(c-a).normalized()
	if normal.y<0:normal=-normal
	m.surface_set_normal(normal)
	m.surface_set_color(tint)
	m.surface_add_vertex(a);m.surface_add_vertex(b);m.surface_add_vertex(c)

static func clod(m:ImmediateMesh,at:Vector3,ray:Vector3,r:float,tint:Color)->void:
	var along:=ray*r
	var side:=ray.cross(Vector3.UP)*r*.8
	var top:=at+along*.22+Vector3.UP*r*.92
	var bottom:=at-side*.28-Vector3.UP*r*.68
	var a:=at+along
	var b:=at+side
	var c:=at-along*.75
	var d:=at-side*.82
	tri(m,a,b,top,tint);tri(m,b,c,top,tint.lightened(.09))
	tri(m,c,d,top,tint.darkened(.15));tri(m,d,a,top,tint.darkened(.28))
	tri(m,b,a,bottom,tint.darkened(.32));tri(m,c,b,bottom,tint.darkened(.43))
	tri(m,d,c,bottom,tint.darkened(.5));tri(m,a,d,bottom,tint.darkened(.36))

static func leaf(m:ImmediateMesh,at:Vector3,ray:Vector3,size:float,angle:float,tint:Color)->void:
	var mid:=at+Vector3.UP*size*.21
	var point:=at+ray*size
	var stem:=at-ray*size*.66
	var side:=ray.cross(Vector3.UP).rotated(ray,angle)*size*.41
	tri(m,stem,at+side,mid,tint);tri(m,mid,at+side,point,tint)
	tri(m,stem,mid,at-side,tint.darkened(.33));tri(m,mid,point,at-side,tint.darkened(.2))

## Tapered fork with a raised, lighter ridge along the grain.
static func wood(m:ImmediateMesh,a:Vector3,b:Vector3,r:float,s:float,tint:Color)->void:
	var side:=(b-a).cross(Vector3.UP).normalized()
	var crest:=a+Vector3.UP*r
	var end:=b+Vector3.UP*s
	var left:=a-side*r;var right:=a+side*r
	var far_left:=b-side*s;var far_right:=b+side*s
	tri(m,left,crest,far_left,tint);tri(m,far_left,crest,end,tint)
	tri(m,crest,right,end,tint.darkened(.39));tri(m,end,right,far_right,tint.darkened(.39))
	tri(m,right,left,far_right,tint.darkened(.5));tri(m,far_right,left,far_left,tint.darkened(.5))

static func in_view(fx:Node,p:Vector3)->bool:
	return Vector2(p.x,p.z).distance_squared_to(Vector2(fx.observer.x,fx.observer.z))<fx.sight*fx.sight and (fx.stage.visual_field==null or fx.stage.visual_field.inside_floor(p,-.15))

static var furrows:ArrayMesh
static func fan_mesh()->ArrayMesh:
	if furrows!=null:return furrows
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for strip in 5:
		var ray:=Vector3.BACK.rotated(Vector3.UP,(strip-2)*Rules.FURROW_SPAN*.186)
		var side:=ray.cross(Vector3.UP)
		var points:Array[Vector3]=[];var widths:Array[float]=[]
		var phase:=strip*2.36
		for k in 33:
			var u:=k/32.
			var reach:=lerpf(Rules.SWEEP_INNER,Rules.FURROW_RADIUS-.08,u)
			var twist:=sin(phase+u*11.)*.18+sin(phase*.6+u*27.)*.066
			var arch:=.16+.52*pow(.5+.5*sin(phase+u*11.3),2.)+.12*sin(phase+u*22.)
			var p:=ray*reach+side*twist*(u+.20)
			p.y=arch*smoothstep(0.,.15,u)*(1.-smoothstep(.86,1.,u))-.05
			points.append(p)
			widths.append(lerpf(.255,.018,u)*(.95+.09*cos(17.*u+phase)))
		root_tube(tool,points,widths,phase)
		# Lateral branchlets grow back along the furrow, then hook upwards.
		for k in [6,14,20,26]:
			var start:Vector3=points[k]
			var hand:=1. if (k+strip)%3==1 else -1.
			if strip==0:hand=-1.
			if strip==4:hand=1.
			var twig:Array[Vector3]=[]
			var sizes:Array[float]=[]
			for j in 8:
				var u:=float(j)/7.
				twig.append(start+ray*(1.16*u)+side*hand*sin(u*2.15)*.42+Vector3.UP*(.39*u+.23*sin(u*4.+phase)*u))
				sizes.append(.115*(1.-u)+.005)
			root_tube(tool,twig,sizes,phase)
	tool.index()
	furrows=tool.commit()
	return furrows

static func fan_instance(parent:Node3D)->MeshInstance3D:
	var branch:=MeshInstance3D.new()
	var surface_material:=ShaderMaterial.new()
	surface_material.shader=preload("res://assets/shaders/orchard_furrow.gdshader")
	surface_material.set_shader_parameter("bark",preload("res://assets/enemies/orchard_walking_grove_Bark albedo.png"))
	branch.material_override=surface_material
	branch.mesh=fan_mesh()
	branch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(branch)
	return branch

static func draw_fan(fx:Node,hint:Dictionary,event:Dictionary,origin:Vector3,axis:Vector3,segments:Array)->bool:
	var hit:=event.has("elapsed")
	var age:=float(event.get("elapsed",0.))
	var load_fraction:=1.-clampf(float(event.remaining)/(Rules.FURROW_WINDUP_MS*.001),0.,1.)
	var spread:=float(event.span)
	var radius:=float(event.radius)
	var inner:=float(event.inner)
	if not hit:
		for edge in [-.5,.5]:
			var side:=axis.rotated(Vector3.UP,spread*float(edge))
			for i in 21:
				var a:=origin+side*lerpf(inner,radius,i/21.)
				var b:=origin+side*lerpf(inner,radius,(i+1)/21.)
				if in_view(fx,a.lerp(b,.5)):segments.append([a,b,.086])
		for distance in [radius,inner]:
			for i in 28:
				var a:=origin+axis.rotated(Vector3.UP,spread*(i/28.-.5))*float(distance)
				var b:=origin+axis.rotated(Vector3.UP,spread*((i+1)/28.-.5))*float(distance)
				if in_view(fx,a.lerp(b,.5)):segments.append([a,b,.11])
	var node:MeshInstance3D=hint.loam
	var mesh:ImmediateMesh=node.mesh
	mesh.clear_surfaces()
	var drawn:=false
	if not hint.has("fan"):hint.fan=fan_instance(hint.root)
	var fan:MeshInstance3D=hint.fan
	fan.position=origin-Vector3.UP*.075
	fan.rotation.y=atan2(axis.x,axis.z)
	var bark:=fan.material_override as ShaderMaterial
	bark.set_shader_parameter("sight",fx.sight)
	# The battlefield can be translated (including the Arena's 80 m offset).
	var eye:=fan.to_local(hint.root.to_global(fx.observer))
	bark.set_shader_parameter("observer",Vector2(eye.x,eye.z))
	bark.set_shader_parameter("warning",(1. if hit else load_fraction)*(radius+1.))
	bark.set_shader_parameter("heave",1.-smoothstep(.08,.79,age) if hit else 0.)
	fan.visible=true
	for strip in 5:
		var ray:=axis.rotated(Vector3.UP,(strip-2)*spread*.186)
		var cross:=ray.cross(Vector3.UP)
		for k in 11:
			var u:=(k+.5)/11.
			var at:=origin+ray*lerpf(inner,radius-.3,u)
			if not in_view(fx,at):continue
			if not hit:
				if k%3==0 and u<load_fraction:
					segments.append([at-ray*.26+cross*.07,at+ray*.14,.044])
				continue
			var seed_value:=strip*11.+k*6.7
			var flight:=clampf(age*(1.58+.36*sin(seed_value)),0.,1.)
			if flight>=1.:continue
			if not drawn:mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES);drawn=true
			var debris:=at+cross*cos(seed_value)*flight*.46+Vector3.UP*(sin(PI*flight)*(.87+.45*sin(seed_value)))
			clod(mesh,debris,ray,(.09+.043*cos(seed_value))*(1.-flight),Color("#98633b"))
			if k%2==1:leaf(mesh,debris+Vector3.UP*.18,ray,.145*sin(flight*PI),seed_value+flight*8.,Color("#cc923c"))
	if drawn:mesh.surface_end()
	node.visible=drawn
	return true

static func rock(fx:Node,node:MeshInstance3D,start:Vector3,at:Vector3,t:float)->bool:
	var center:=start.lerp(at,t)+Vector3.UP*(sin(t*PI)*5.7+.22*(1.-t))
	var visible_clod:=in_view(fx,center)
	var visible_mark:=in_view(fx,at)
	node.visible=visible_clod or visible_mark
	if not node.visible:return false
	var m:ImmediateMesh=node.mesh
	m.clear_surfaces();m.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	if visible_mark:
		var width:=.17+.58*smoothstep(.58,1.,t)
		for i in 13:
			var a:=Vector3.RIGHT.rotated(Vector3.UP,TAU*i/13.)
			var b:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/13.)
			tri(m,at,at+a*width,at+b*width,Color("#2b1c1a"))
	if visible_clod:
		# A sod core, irregular satellites and a pair of torn root ends.
		var tumble:=Basis(Vector3(1,.32,.25).normalized(),t*8.)
		var mass:=Vector3.RIGHT.rotated(Vector3.UP,t*5.)
		clod(m,center,mass,.56,Color("#684029"))
		for i in 12:
			var ray:=Vector3.RIGHT.rotated(Vector3.UP,i*2.4+t*4.)
			var chunk:=center+tumble*(ray*.36+Vector3.UP*sin(i*4.)*.19)
			clod(m,chunk,ray,.21+.09*cos(i*5.),Color("#95643d") if i%3 else Color("#574938"))
			if i%5==0:wood(m,chunk,chunk+tumble*ray*.5,.079,.006,Color("#cc8b52"))
			var past:=maxf(0.,t-.018*(i+1))
			var grit:=start.lerp(at,past)+Vector3.UP*(sin(past*PI)*5.7+.2)+ray*.39
			if in_view(fx,grit):clod(m,grit,ray,.04+.04*sin(i+1.),Color("#ad7345"))
	m.surface_end()
	return true

## Low feathered soil wake, kept below the crowns and the danger outline.
static func dust(parent:Node3D)->MeshInstance3D:
	var clouds=preload("res://weapon_area_visuals.gd")
	clouds._resources()
	var node:=surface(parent)
	var mat:=finish.duplicate() as StandardMaterial3D
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture=clouds.mist_texture
	node.material_override=mat
	return node

static func trace(mesh:ImmediateMesh,at:Vector3,along:Vector3,side:Vector3,alpha:float)->void:
	mesh.surface_set_color(Color(.76,.55,.34,alpha))
	for uv:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
		mesh.surface_set_uv(uv)
		mesh.surface_add_vertex(at+along*(2.*uv.x-1.)+side*(2.*uv.y-1.))

## Short, low burst at the island rim. Only the existing traveling
## wave leaves the boss, so the soil gives no second danger boundary.
static func pulse(node:MeshInstance3D,dust_mesh:ImmediateMesh,forward:Vector3,t:float)->void:
	if t<0. or t>=.44:return
	var mesh:ImmediateMesh=node.mesh
	mesh.clear_surfaces();dust_mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	dust_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 20:
		var ray:=forward.rotated(Vector3.UP,TAU*i/20.+.06*sin(i*2.3))
		var side:=ray.cross(Vector3.UP)
		var progress:=minf(1.,t*(2.28+.58*absf(cos(i*1.7))))
		var arc:=sin(progress*PI)
		var lift:=.32+.32*absf(sin(i*3.8))+.27*maxf(0.,forward.dot(ray))
		var at:=ray*(2.32+progress*.84)+Vector3.UP*(.12+arc*lift)
		clod(mesh,at,ray,(.115+.055*cos(i*2.8))*(1.-progress),Color("#9e713d"))
		trace(dust_mesh,ray*(2.36+.48*progress)+Vector3.UP*(.19+.25*arc),side*.76,ray*.42+Vector3.UP*(.29+arc*.35),.58*(1.-progress))
	mesh.surface_end();dust_mesh.surface_end()
	node.show()

## Six hooked ploughs throw off staggered showers of grit. The tips are
## sampled from the actual pose. No frame history is needed on rejoin.
static func spin(node:MeshInstance3D,dust_mesh:ImmediateMesh,tips:Array[Vector3],time:float)->void:
	var mesh:ImmediateMesh=node.mesh
	mesh.clear_surfaces();dust_mesh.clear_surfaces()
	node.visible=time>-.67 and time<1.24
	if not node.visible:return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	dust_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in tips.size():
		var tip:=tips[i]
		var ray:=Vector3(tip.x,0,tip.z).normalized()
		var age:=clampf((time+.67-.032*i)/1.64,0.,1.)
		var force:=sin(PI*age)
		var bite:=smoothstep(-.25,.0,time)*(1.-smoothstep(.12,.64,time))
		var reach:=minf(Rules.SPIN_RADIUS-.07,Vector2(tip.x,tip.z).length()+.29+.43*bite)
		# Short cutting edge, turbulent streak and soil lifting behind it.
		var last:=tip
		var ground:=Vector3(tip.x,0,tip.z)
		for k in range(1,8):
			var u:=k/7.
			var edge:=ray.rotated(Vector3.UP,-u*(.07+.56*force))
			var at:=edge*lerpf(ground.length(),reach-.24*u,smoothstep(0.,.5,u))+Vector3.UP*lerpf(tip.y,.11+.22*u+.07*sin(4.*u+i),smoothstep(0.,.44,u))
			var thick:=.145*force*(1.-u)
			wood(mesh,last,at,thick+.002,thick*.74,Color("#c18743") if k<4 else Color("#e4bc70"))
			if k%2==1:clod(mesh,at+Vector3.UP*.14*sin(age*PI*2.+k),edge,force*(.04+.068*u),Color("#855036"))
			if k%2==1:
				var drag:=edge.cross(Vector3.UP)
				trace(dust_mesh,at-edge*.22+Vector3.UP*.04,drag*(.72+.16*u),edge*.45+Vector3.UP*.25,force*(.30-.17*u))
			last=at
		for j in 9:
			var seed_value:=i*13.+j*5.35
			var flight:=clampf((time+.46-j*.093-.14*sin(seed_value))/1.05,0.,1.)
			if flight<=0. or flight>=1.:continue
			var dir:=ray.rotated(Vector3.UP,-flight*.87+sin(seed_value)*.21)
			var pos:=dir*(2.05+flight*(1.53+.48*cos(seed_value)))
			var size:=sin(flight*PI)
			pos.y=.10+(1.5+.69*sin(seed_value))*size+.46*(1.-flight)
			leaf(mesh,pos,dir.rotated(Vector3.UP,seed_value+flight*5.),.235*size,flight*9.+i,Color("#e5ad4c") if j%2==0 else Color("#b2ba4c"))
	mesh.surface_end();dust_mesh.surface_end()
