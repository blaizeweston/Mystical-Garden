extends RefCounted
## Read-only projection of the same ring and paired-cone geometry used by
## the host contact owner. The moving fronts countdown to a single impact.
const Rules=preload("res://bloom_moves.gd")
const Model=preload("res://bloom_model.gd")
const FLOOR=preload("res://assets/shaders/bloom_garden_floor.gdshader")
const ROLE:=["bloom_ring","bloom_petal","bloom_lane","bloom_restore","bloom_regrow"]
const SOCKET_LIVE=Color("#63535f")
const SOCKET_EMPTY=Color("#383239")
const SOCKET_ENHANCED=Color("#50736e")

static var bed_shape:ArrayMesh

static func root_path(slot:int,side:float)->Array[Vector3]:
	var anchor:=Rules.anchor(slot);var direction:=anchor.normalized();var tangent:=direction.cross(Vector3.UP)
	var controls:Array[Vector3]=[direction*1.45+tangent*side*.27+Vector3.UP*.015,
		anchor*.30+tangent*(side*.50+.26*sin(slot*2.1))+Vector3.UP*.01,
		anchor*.45+tangent*(side*.40+.43*cos(slot*1.1))+Vector3.UP*.005,
		anchor*.65+tangent*(side*.55+.38*sin(slot*2.3))+Vector3.UP*.015,
		anchor*.81+tangent*side*.35+Vector3.UP*.01,anchor-direction*.38+tangent*side*.13+Vector3.UP*.025]
	var path:Array[Vector3]=[]
	for i in controls.size()-1:
		for j in 4:
			path.append(controls[i].cubic_interpolate(controls[i+1],controls[maxi(0,i-1)],controls[mini(controls.size()-1,i+2)],float(j)/4.0))
	path.append(controls.back());return path

static func bed()->ArrayMesh:
	if bed_shape!=null:return bed_shape
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 48:
		var a:=TAU*index/48.0;var b:=TAU*(index+1)/48.0
		var p:=ray(a)*(1.0+sin(a*5.0)*.075+cos(a*9.0)*.035)
		var q:=ray(b)*(1.0+sin(b*5.0)*.075+cos(b*9.0)*.035)
		for point in [Vector3.ZERO,q,p]:
			tool.set_uv(Vector2(point.x,point.z)*.6+Vector2.ONE*.5);tool.add_vertex(point)
	tool.generate_normals();bed_shape=tool.commit();return bed_shape

static func ground(garden:Node3D,field:RefCounted)->void:
	var outline:PackedVector2Array=field.generated.layout.boundary.playable.outline
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		var at:=outline[index];tool.set_uv(at);tool.set_normal(Vector3.UP);tool.add_vertex(Vector3(at.x,.022,at.y))
	var mat:=ShaderMaterial.new();mat.shader=FLOOR
	mat.set_shader_parameter("soil",preload("res://assets/terrain_m02/revised/ground/B.png"))
	mat.set_shader_parameter("litter",preload("res://assets/terrain_m02/revised/ground/D.png"))
	mat.set_shader_parameter("anchor_radius",Rules.ANCHOR_RADIUS)
	mat.set_shader_parameter("seed_phase",float(posmod(field.configured_key.z,1009))*.008)
	var floor_mesh:=Model.mesh(garden,tool.commit(),mat,Vector3.ZERO);floor_mesh.name="PetalEarth"
	floor_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func pose_segment(a:Vector3,b:Vector3,width:float)->Transform3D:
	return Transform3D(Basis(Quaternion(Vector3.UP,(b-a).normalized())).scaled_local(Vector3(width,a.distance_to(b),width)),(a+b)*.5)

static func root_tube(tool:SurfaceTool,path:Array[Vector3],start:float,end:float)->void:
	# Continuous taper rather than disconnected, straight cylinder links.
	# Half the root is buried, and its shadow/texture stays on the floor.
	const SIDES=8
	for i in path.size()-1:
		for j in SIDES:
			for pair in [Vector2i(i,j),Vector2i(i+1,j),Vector2i(i+1,j+1),Vector2i(i,j),Vector2i(i+1,j+1),Vector2i(i,j+1)]:
				var t:=float(pair.x)/float(path.size()-1)
				var center:=path[pair.x]
				var direction:=(path[mini(path.size()-1,pair.x+1)]-path[maxi(0,pair.x-1)]).normalized()
				var side:=direction.cross(Vector3.UP).normalized()
				var angle:=TAU*float(pair.y)/SIDES
				var normal:=(side*cos(angle)+Vector3.UP*sin(angle)).normalized()
				var radius:=lerpf(start,end,t)*(1.0+.13*sin(t*7.0+path[0].x))
				tool.set_normal(normal);tool.set_uv(Vector2(float(pair.y)/SIDES,t*6.0));tool.add_vertex(center+normal*radius)

static func batch(garden:Node3D,name:String,mesh:Mesh,mat:Material,poses:Array[Transform3D])->void:
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=poses.size()
	for i in poses.size():mm.set_instance_transform(i,poses[i])
	var model:=MultiMeshInstance3D.new();model.name=name;model.multimesh=mm;model.material_override=mat
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;garden.add_child(model)

static func flower_sites(seed_value:int)->Array[Dictionary]:
	# Leave the socket and its inward approach open and concentrate the
	# flowers on the flanks of each bed. No scenery RNG or solid bodies.
	var sites:Array[Dictionary]=[]
	var phase:=float(posmod(seed_value,997))*.011
	for slot in Rules.ANCHOR_COUNT:
		var at:=Rules.anchor(slot);var dir:=at.normalized();var side:=dir.cross(Vector3.UP)
		for i in 23:
			var a:=lerpf(-2.05,2.05,float(i)/22.0)+.14*sin(i*3.9+phase+slot)
			var distance:=1.48+.40*sin(i*2.6+slot+phase)
			var point:=at+(dir*cos(a)+side*sin(a))*distance
			var size:=.125+.155*(.5+.5*sin(i*4.04+slot*2.3+phase))
			sites.append({"at":point,"size":size,"yaw":phase+i*2.39996+slot,"slot":slot,"pale":posmod(i+slot,3)==0})
	# Sparse clusters frame the rim, but never cross an entrance or exit.
	for i in 36:
		var a:=TAU*(float(i)+.35)/36.0;var dir:=ray(a)
		if absf(dir.x)<.25:continue
		for j in 3:
			var point:=dir.rotated(Vector3.UP,.035*sin(j*2.5+phase))*(11.05+.33*sin(i*3.7+j*2.1+phase));var size:=.13+.11*(.5+.5*sin(i*2.7+j+phase))
			sites.append({"at":point,"size":size,"yaw":a+phase+j,"slot":-1,"pale":(i+j)%3==0})
	return sites

static func blooms(garden:Node3D,seed_value:int)->void:
	var petals:Array[Transform3D]=[];var pale:Array[Transform3D]=[];var leaves:Array[Transform3D]=[];var stems:Array[Transform3D]=[];var centers:Array[Transform3D]=[]
	for site in flower_sites(seed_value):
		var at:Vector3=site.at;var size:float=site.size;var yaw:float=site.yaw
		var base:=at+Vector3.UP*.028;var top:=base+Vector3.UP*(size*.65)
		stems.append(pose_segment(base,top,size*.36))
		centers.append(Transform3D(Basis.from_scale(Vector3(size*.42,size*.33,size*.42)),top+Vector3.UP*size*.05))
		for i in 2:
			var turn:=yaw+i*PI
			leaves.append(Transform3D(Basis(Vector3.UP,turn).scaled_local(Vector3(size*.62,size*.42,size*1.08)),base))
		for petal in 5:
			var turn:=yaw+TAU*petal/5.0
			var pose:=Transform3D((Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,.14)).scaled_local(Vector3.ONE*size),top)
			if site.pale:pale.append(pose)
			else:petals.append(pose)
	var purple:=Model.material(Color("#78628e"));purple.cull_mode=BaseMaterial3D.CULL_DISABLED
	var blush:=Model.material(Color("#ad819c"));blush.cull_mode=BaseMaterial3D.CULL_DISABLED
	var greenery:=Model.material(Color("#526b49"));greenery.cull_mode=BaseMaterial3D.CULL_DISABLED
	var bead:=SphereMesh.new();bead.radial_segments=8;bead.rings=4
	batch(garden,"LavenderFlowers",Model.petal_mesh,purple,petals)
	batch(garden,"PaleFlowers",Model.petal_mesh,blush,pale)
	batch(garden,"LowLeaves",Model.petal_mesh,greenery,leaves)
	batch(garden,"FlowerStems",Model.stem_mesh,greenery,stems)
	batch(garden,"FlowerCenters",bead,Model.material(Color("#b6a478")),centers)

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	Model.resources()
	var garden:=Node3D.new();garden.name="BloomRootGarden";parent.add_child(garden);garden.position=stage.WILD_OFFSET
	garden.set_meta("map_key",field.configured_key);garden.set_meta("phase",field.boss_phase)
	ground(garden,field)
	var roots:=SurfaceTool.new();roots.begin(Mesh.PRIMITIVE_TRIANGLES)
	for slot in Rules.ANCHOR_COUNT:
		var at:=Rules.anchor(slot)
		# A quiet, readable empty socket when its actual guardian falls.
		var mat:=Model.material(SOCKET_LIVE);mat.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png");mat.roughness=.96
		var inner:=Model.mesh(garden,bed(),mat,at+Vector3.UP*.035,Vector3(1.04,1,.99));inner.rotation.y=.73*slot+.42;inner.name="GuardianBed%d"%slot
		inner.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var dir:=at.normalized();var tangent:=dir.cross(Vector3.UP)
		for side in [-1.0,1.0]:
			var path:=root_path(slot,side)
			root_tube(roots,path,.13,.087)
			for index in [5,11,16]:
				var branch:Array[Vector3]=[path[index],path[index]+dir*.22+tangent*side*.26,path[index]+dir*.47+tangent*side*.56+Vector3.DOWN*.045]
				root_tube(roots,branch,.067,.012)
		# Curled roots form the outer rim of the bed, leaving the inward
		# opening intact. These remain low decorative geometry.
		var rim:Array[Vector3]=[]
		for i in 25:
			var a:=lerpf(-2.05,2.05,float(i)/24.0)
			rim.append(at+(dir*cos(a)+tangent*sin(a))*(1.67+.14*sin(i*.52+slot))+Vector3.UP*.012)
		root_tube(roots,rim,.10,.075)
	var root_skin:=Model.root_material.duplicate() as StandardMaterial3D
	root_skin.albedo_color=Color("#bba48f");root_skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	# Low warm ambient fill keeps bark grain distinguishable in the Mire.
	# The actual warning accent, not dormant bark, is the luminous cue.
	root_skin.emission_enabled=true;root_skin.emission=Color("#73594f");root_skin.emission_energy_multiplier=.12
	var root_mesh:=Model.mesh(garden,roots.commit(),root_skin,Vector3.ZERO);root_mesh.name="DormantRootChannels";root_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	blooms(garden,field.configured_key.z)

static func update_beds(parent:Node,phase:int,pack:PackedFloat32Array,stride:int)->void:
	var garden:=parent.get_node_or_null("BloomRootGarden")
	if garden==null:return
	for slot in Rules.ANCHOR_COUNT:
		var bed_node:=garden.get_node_or_null("GuardianBed%d"%slot) as MeshInstance3D
		var offset:=slot*stride+2
		if bed_node==null or offset>=pack.size():continue
		var state:=0 if pack[offset]<=0.0 else 2 if phase==Rules.FINAL else 1
		if bed_node.get_meta("life_state",-1)==state:continue
		bed_node.set_meta("life_state",state)
		(bed_node.material_override as StandardMaterial3D).albedo_color=[SOCKET_EMPTY,SOCKET_LIVE,SOCKET_ENHANCED][state]

static func local(fx:Node,at:Vector3)->bool:
	return Vector2(at.x,at.z).distance_to(Vector2(fx.observer.x,fx.observer.z))<=fx.sight-.04

static func clipped(fx:Node,a:Vector3,b:Vector3,width:float)->Array:
	var origin:=Vector2(a.x-fx.observer.x,a.z-fx.observer.z);var delta:=Vector2(b.x-a.x,b.z-a.z)
	var limit:float=maxf(.01,float(fx.sight)-width*.5);var qa:=delta.length_squared();var qc:=origin.length_squared()-limit*limit
	if qa<.0000001:return [a,b,width] if qc<=0 else []
	var qb:=2.0*origin.dot(delta);var d:=qb*qb-4.0*qa*qc
	if d<0.0:return []
	var low:=maxf(0.0,(-qb-sqrt(d))/(2.0*qa));var high:=minf(1.0,(-qb+sqrt(d))/(2.0*qa))
	return [a.lerp(b,low),a.lerp(b,high),width] if high>low else []

static func line(fx:Node,out:Array,a:Vector3,b:Vector3,width:float)->void:
	var segment:=clipped(fx,a,b,width)
	if not segment.is_empty():out.append(segment)

static func triangle(fx:Node,out:Array,a:Vector3,b:Vector3,c:Vector3)->void:
	if local(fx,a) and local(fx,b) and local(fx,c):out.append([a,b,c])

static func quad(fx:Node,out:Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3)->void:
	triangle(fx,out,a,b,c);triangle(fx,out,a,c,d)

static func ray(angle:float)->Vector3:return Vector3(cos(angle),0,sin(angle))

static func ring_outline(fx:Node,out:Array,center:Vector3,radius:float,width:float,dash:=false)->void:
	if radius<=.001:return
	var segments:=maxi(24,ceili(radius*7.0))
	for i in segments:
		var a:=TAU*i/segments;var b:=TAU*(float(i)+(.65 if dash else 1.0))/segments
		line(fx,out,center+ray(a)*radius,center+ray(b)*radius,width)

static func ring_fill(fx:Node,out:Array,center:Vector3,inner:float,outer:float)->void:
	var angular:=maxi(24,ceili(outer*7.0));var radial:=maxi(1,ceili((outer-inner)/.65))
	for i in angular:
		var a:=ray(TAU*i/angular);var b:=ray(TAU*(i+1)/angular)
		for j in radial:
			var r0:=lerpf(inner,outer,float(j)/radial);var r1:=lerpf(inner,outer,float(j+1)/radial)
			quad(fx,out,center+a*r0,center+b*r0,center+b*r1,center+a*r1)

static func halfwidth(shape:Dictionary,t:float)->float:
	var meet:float=shape.meet
	return lerpf(float(shape.tip),float(shape.width),t/meet if t<=meet else (1.0-t)/(1.0-meet))

static func lane_strip(fx:Node,out:Array,shape:Dictionary,start:float,finish:float,height:float)->void:
	if finish-start<=.002:return
	var a:Vector3=shape.from+Vector3.UP*height;var b:Vector3=shape.to+Vector3.UP*height
	var side:Vector3=(b-a).normalized().cross(Vector3.UP)
	var strips:=maxi(1,ceili((finish-start)*24.0))
	for index in strips:
		var t:=lerpf(start,finish,float(index)/strips);var n:=lerpf(start,finish,float(index+1)/strips)
		var left:Vector3=a.lerp(b,t);var right:Vector3=a.lerp(b,n)
		var w:=halfwidth(shape,t);var v:=halfwidth(shape,n)
		quad(fx,out,left-side*w,right-side*v,right+side*v,left+side*w)

static func lane_outline(fx:Node,out:Array,shape:Dictionary,height:float,width:float)->void:
	var a:Vector3=shape.from+Vector3.UP*height;var b:Vector3=shape.to+Vector3.UP*height
	var mid:Vector3=a.lerp(b,float(shape.meet));var side:Vector3=(b-a).normalized().cross(Vector3.UP)
	var tip:float=shape.tip;var half:float=shape.width
	var outline:=[a-side*tip,mid-side*half,b-side*tip,b+side*tip,mid+side*half,a+side*tip]
	for index in outline.size():line(fx,out,outline[index],outline[(index+1)%outline.size()],width)

static func surface(hint:Dictionary,name:String,fx:Node,alpha:float,tint:Color)->MeshInstance3D:
	if not hint.has(name):
		var instance:=MeshInstance3D.new();instance.mesh=ImmediateMesh.new();instance.material_override=fx.material(tint,.06)
		instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;hint.root.add_child(instance);hint[name]=instance
	var result:MeshInstance3D=hint[name]
	var mat:=result.material_override as StandardMaterial3D
	tint.a=alpha;mat.albedo_color=tint;mat.emission=tint
	return result

static func paint_triangles(node:MeshInstance3D,triangles:Array)->void:
	var mesh:ImmediateMesh=node.mesh;mesh.clear_surfaces()
	if triangles.is_empty():return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in triangles:
		for vertex in row:mesh.surface_add_vertex(vertex)
	mesh.surface_end()

static func paint_lines(fx:Node,node:MeshInstance3D,segments:Array)->void:
	var mesh:ImmediateMesh=node.mesh;mesh.clear_surfaces()
	if segments.is_empty():return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in segments:fx.ribbon(mesh,row[0],row[1],row[2])
	mesh.surface_end()

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var role:String=event.role
	var active:bool=event.get("active",false)
	var progress:float=event.get("elapsed",0.0);var decay:float=event.get("decay",0.0)
	var at:Vector3=fx.point(event.to);var center:=Vector3.UP*.085
	var tint:=Color("#e7c5fa");var segments:Array=[];var fill:Array=[];var fronts:Array=[];var channel:Array=[]
	var show_bud:=false
	match role:
		"bloom_petal":
			tint=Color("#ffac65") if event.half==0 else Color("#ff92ce")
			var radius:float=event.radius
			for index in Rules.ANCHOR_COUNT:
				var axis:float=event.axis+Rules.PETAL_STEP*(index+.5*event.half)
				var start:=axis-Rules.PETAL_STEP*.25
				for side in [-1.,1.]:
					var edge:=ray(axis+Rules.PETAL_STEP*.25*float(side))
					line(fx,segments,center,center+edge*radius,.11)
				for arc in 6:
					var a:=ray(start+Rules.PETAL_STEP*arc/12.)
					var b:=ray(start+Rules.PETAL_STEP*(arc+1)/12.)
					for k in 10:
						var r0:=radius*k*.1;var r1:=radius*(k+1)*.1
						quad(fx,fill,center+a*r0,center+b*r0,center+b*r1,center+a*r1)
					line(fx,segments,center+a*radius,center+b*radius,.10)
					var distance:=progress*radius
					if not active:line(fx,segments,center+a*distance,center+b*distance,.085)
				# Interior lines keep the threatened side clear near the rim.
				for d in [3.,5.,7.,9.,11.]:
					var mid:=center+ray(axis)*float(d)
					var tip:=mid+ray(axis)*.45+Vector3.UP*(.65 if active else .02)
					var side:=ray(axis+PI*.5)*.24
					line(fx,segments,mid-side,tip,.085)
					line(fx,segments,mid+side,tip,.085)
		"bloom_ring":
			var inner:float=event.inner;var outer:float=event.radius
			tint=Color("#f2b5de") if active else Color("#e7c5fa")
			ring_outline(fx,segments,center,inner,.13 if active else .095)
			ring_outline(fx,segments,center,outer,.13 if active else .095)
			ring_fill(fx,fill,center-Vector3.UP*.015,inner,outer)
			var crest:=lerpf(inner,outer,1.-progress if event.get("inward",false) else progress)
			if not active:ring_outline(fx,segments,center+Vector3.UP*.02,crest,.065,true)
			else:
				for i in maxi(20,ceili(outer*4.0)):
					var direction:=ray(TAU*i/maxi(20,ceili(outer*4.0)))
					var location:=center+direction*lerpf(inner,outer,.35+.3*sin(i*2.5))
					line(fx,segments,location,location+Vector3.UP*(.45+.4*(1.0-decay))+direction*.12,.06)
		"bloom_lane":
			var shape:=Rules.shape_from_hint(event)
			var enhancement:String=event.enhancement
			tint=Color("#ffd2a1") if enhancement=="extended" else Color("#e3c0ff") if enhancement in ["repeat","repeat_hit"] else Color("#f1bce0")
			lane_outline(fx,segments,shape,.10,.13 if active else .095)
			lane_strip(fx,fill,shape,0.0,1.0,.08)
			var meet:float=shape.meet
			if not active:
				var from_front:=progress*meet;var to_front:=lerpf(1.0,meet,progress)
				lane_strip(fx,fronts,shape,0.0,from_front,.096);lane_strip(fx,fronts,shape,to_front,1.0,.096)
				var side:Vector3=(Vector3(shape.to)-Vector3(shape.from)).normalized().cross(Vector3.UP)
				for t in [from_front,to_front]:
					var p:Vector3=Vector3(shape.from).lerp(shape.to,t)+Vector3.UP*.12
					var w:=halfwidth(shape,t)
					line(fx,segments,p-side*w,p+side*w,.22)
				# Only a committed guardian contributes a traveling accent. It is
				# much narrower than the dangerous lane, and disappears with it.
				var slot:=int(event.get("slot",-1))
				if slot>=0 and slot<Rules.ANCHOR_COUNT:
					for side_value in [-1.0,1.0]:
						var path:=root_path(slot,side_value)
						var count:=float(path.size()-1)
						for i in path.size()-1:
							var start:=clampf(progress*count-i-3.4,0.0,1.0);var end:=clampf(progress*count-i,0.0,1.0)
							if end>start:line(fx,channel,path[i].lerp(path[i+1],start)+Vector3.UP*.145,path[i].lerp(path[i+1],end)+Vector3.UP*.145,.05)
			else:
				lane_strip(fx,fronts,shape,0.0,1.0,.103)
		"bloom_restore":
			tint=Color("#9deadc")
			var reach:=Rules.ANCHOR_RADIUS*progress
			for slot in Rules.ANCHOR_COUNT:
				var destination:=Rules.anchor(slot).normalized()*reach
				for side in [-1.0,1.0]:
					var path:=root_path(slot,side)
					for index in path.size()-1:
						var fraction:=clampf(progress*float(path.size()-1)-index,0.0,1.0)
						if fraction<=0.0:continue
						var begin:Vector3=path[index]+Vector3.UP*.145
						var end:Vector3=path[index].lerp(path[index+1],fraction)+Vector3.UP*.145
						line(fx,segments,begin,end,.105 if active else .075)
				ring_outline(fx,segments,destination+center,.60 if active else .22,.085,true)
			ring_outline(fx,segments,center,reach,.13,true)
		"bloom_regrow":
			tint=Color("#a6d6b3")
			show_bud=local(fx,at)
			if show_bud:
				if not hint.has("bud"):
					var bud:=Model.make(true);hint.root.add_child(bud);hint.bud=bud;bud.position=at
				Model.bud(hint.bud,progress,event.enhanced);hint.bud.show()
				ring_outline(fx,segments,at+center,.95,.05,true)
	if hint.has("bud") and not show_bud:hint.bud.hide()
	var stroke:=hint.mesh as MeshInstance3D
	var mat:=stroke.material_override as StandardMaterial3D
	var stroke_tint:=tint;stroke_tint.a=(.95-.80*decay) if active and role!="bloom_restore" else .88
	mat.albedo_color=stroke_tint;mat.emission=stroke_tint
	paint_lines(fx,stroke,segments)
	paint_triangles(surface(hint,"fill",fx,(.32 if role=="bloom_petal" else .26)*(1.0-decay) if active else (.27 if role=="bloom_petal" else .105),tint),fill)
	paint_triangles(surface(hint,"fronts",fx,.31*(1.0-decay) if active else .21,tint),fronts)
	if not channel.is_empty() or hint.has("channel"):
		paint_lines(fx,surface(hint,"channel",fx,.46,Color("#dc9ab8")),channel)
	hint.root.visible=not segments.is_empty() or not fill.is_empty() or not fronts.is_empty() or not channel.is_empty() or show_bud
