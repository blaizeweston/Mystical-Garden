extends RefCounted
## Read-only projection of the same ring and paired-cone geometry used by
## the host contact owner. The moving fronts countdown to a single impact.
const Rules=preload("res://bloom_moves.gd")
const Model=preload("res://bloom_model.gd")
const ROLE:=["bloom_ring","bloom_lane","bloom_restore","bloom_regrow"]

static var bed_shape:ArrayMesh

static func root_path(slot:int,side:float)->Array[Vector3]:
	var anchor:=Rules.anchor(slot);var direction:=anchor.normalized();var tangent:=direction.cross(Vector3.UP)
	return [direction*1.45+tangent*side*.20+Vector3.UP*.035,
		anchor*.30+tangent*(side*.36+.18*sin(slot*2.1))+Vector3.UP*.025,
		anchor*.45+tangent*(side*.28+.30*cos(slot*1.1))+Vector3.UP*.012,
		anchor*.65+tangent*(side*.34+.24*sin(slot*2.3))+Vector3.UP*.035,
		anchor*.81+tangent*side*.20+Vector3.UP*.025,anchor-direction*.50+tangent*side*.13+Vector3.UP*.035]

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

static func build(stage:Node,parent:Node,_field:RefCounted)->void:
	Model.resources()
	var garden:=Node3D.new();garden.name="BloomRootGarden";parent.add_child(garden);garden.position=stage.WILD_OFFSET
	var soil:=Model.material(Color("#827165"));soil.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png");soil.roughness=.98
	var moss:=Model.material(Color("#63566d"));moss.albedo_texture=soil.albedo_texture;moss.roughness=.96
	for slot in Rules.ANCHOR_COUNT:
		var at:=Rules.anchor(slot)
		var patch:=Model.mesh(garden,bed(),soil,at+Vector3.UP*.027,Vector3(1.18,1,1.10));patch.rotation.y=.73*slot
		var inner:=Model.mesh(garden,bed(),moss,at+Vector3.UP*.035,Vector3(.86,1,.80));inner.rotation.y=.73*slot+.42
		var dir:=at.normalized();var tangent:=dir.cross(Vector3.UP)
		for side in [-1.0,1.0]:
			var path:=root_path(slot,side)
			for index in path.size()-1:
				Model.branch(garden,path[index],path[index+1],lerpf(.28,.17,float(index)/(path.size()-1)))
				if index==1 or index==3:
					Model.branch(garden,path[index+1],path[index+1]+dir*.40+tangent*side*.40+Vector3.DOWN*.025,.13)
		for j in 7:
			var direction:=ray(TAU*j/7.0+slot+.19*sin(j*3.0))
			var extent:=.65+.14*sin(j*1.4+slot)
			var leaf:=Model.mesh(garden,Model.petal_mesh,Model.petal_materials[2],at+direction*extent+Vector3.UP*.04,Vector3(.27,.14,.33+.12*cos(j*2.0)));leaf.rotation.y=atan2(direction.x,direction.z)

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

static func label(hint:Dictionary,text:String,at:Vector3,visible:bool)->void:
	if visible and not text.is_empty():
		if not hint.has("label"):
			var node:=Label3D.new();hint.root.add_child(node);hint.label=node;node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			node.font_size=28;node.pixel_size=.009;node.no_depth_test=true;node.outline_size=9
		hint.label.text=text;hint.label.position=at;hint.label.show()
	elif hint.has("label"):hint.label.hide()

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var role:String=event.role
	var active:bool=event.get("active",false)
	var progress:float=event.get("elapsed",0.0);var decay:float=event.get("decay",0.0)
	var at:Vector3=fx.point(event.to);var center:=Vector3.UP*.085
	var tint:=Color("#ffccad");var segments:Array=[];var fill:Array=[];var fronts:Array=[]
	var label_at:=at+Vector3.UP*1.5
	var label_visible:=false
	var show_bud:=false
	match role:
		"bloom_ring":
			var inner:float=event.inner;var outer:float=event.radius
			tint=Color("#f3b7d1") if active else Color("#f5cfa9")
			ring_outline(fx,segments,center,inner,.13 if active else .095)
			ring_outline(fx,segments,center,outer,.13 if active else .095)
			ring_fill(fx,fill,center-Vector3.UP*.015,inner,outer)
			var crest:=lerpf(inner,outer,progress)
			if not active:ring_outline(fx,segments,center+Vector3.UP*.02,crest,.065,true)
			else:
				for i in maxi(20,ceili(outer*4.0)):
					var direction:=ray(TAU*i/maxi(20,ceili(outer*4.0)))
					var location:=center+direction*lerpf(inner,outer,.35+.3*sin(i*2.5))
					line(fx,segments,location,location+Vector3.UP*(.45+.4*(1.0-decay))+direction*.12,.06)
			var heading:=Vector3(fx.observer.x,0,fx.observer.z).normalized()
			if heading.length_squared()<.01:heading=Vector3.FORWARD
			label_at=heading*maxf(3.3,(inner+outer)*.5)+Vector3.UP*.92+heading.cross(Vector3.UP)*.75;label_visible=not active and local(fx,label_at)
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
			else:
				lane_strip(fx,fronts,shape,0.0,1.0,.103)
			label_at=Vector3(shape.from).lerp(shape.to,.70)+Vector3.UP*.82;label_visible=not active and local(fx,label_at)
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
						var begin:Vector3=path[index]+Vector3.UP*.09
						var end:Vector3=path[index].lerp(path[index+1],fraction)+Vector3.UP*.09
						line(fx,segments,begin,end,.105 if active else .075)
				ring_outline(fx,segments,destination+center,.60 if active else .22,.085,true)
			ring_outline(fx,segments,center,reach,.13,true)
			label_at=Vector3(fx.observer.x,0,fx.observer.z)*.8+Vector3.UP*1.8;label_visible=true
		"bloom_regrow":
			tint=Color("#a6d6b3")
			show_bud=local(fx,at)
			if show_bud:
				if not hint.has("bud"):
					var bud:=Model.make(true);hint.root.add_child(bud);hint.bud=bud;bud.position=at
				Model.bud(hint.bud,progress,event.enhanced);hint.bud.show()
				ring_outline(fx,segments,at+center,.95,.05,true)
				label_at=at+Vector3.UP*1.35;label_visible=true
	if hint.has("bud") and not show_bud:hint.bud.hide()
	var stroke:=hint.mesh as MeshInstance3D
	var mat:=stroke.material_override as StandardMaterial3D
	var stroke_tint:=tint;stroke_tint.a=(.95-.80*decay) if active and role!="bloom_restore" else .88
	mat.albedo_color=stroke_tint;mat.emission=stroke_tint
	paint_lines(fx,stroke,segments)
	paint_triangles(surface(hint,"fill",fx,.26*(1.0-decay) if active else .105,tint),fill)
	paint_triangles(surface(hint,"fronts",fx,.31*(1.0-decay) if active else .21,tint),fronts)
	label(hint,str(event.get("cue","")),label_at,label_visible)
	hint.root.visible=not segments.is_empty() or not fill.is_empty() or not fronts.is_empty() or label_visible or show_bud
