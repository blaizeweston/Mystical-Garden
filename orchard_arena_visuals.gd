extends RefCounted
## Project the real authored boundary and committed hazard samples. The wall
## mesh is not a second collision map, and the crest never advances itself.
const Rules=preload("res://orchard_moves.gd")
const Model=preload("res://orchard_model.gd")
const ROLE:=["orchard_wave","orchard_wave_pending","orchard_drag","orchard_rockfall","orchard_cage_rise"]
static var stone_mesh:SphereMesh
static var stone_material:StandardMaterial3D

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	var rim:PackedVector2Array=field.generated.layout.boundary.playable.outline
	var wall:=Node3D.new();wall.name="OrchardRootCage";parent.add_child(wall);wall.position=stage.WILD_OFFSET
	for strand in 3:
		var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var vertices:Array[Vector3]=[]
		for edge in rim.size():
			var radial:=rim[edge].normalized()
			var a:float=TAU*edge/float(rim.size())
			var height:=.45+strand*.59+sin(a*5.0+strand*1.7)*.24
			var depth:=.08+.16*sin(a*7.0+strand)
			var center:=Vector3(rim[edge].x+radial.x*depth,height,rim[edge].y+radial.y*depth)
			var size:=.42 if strand==0 else .31 if strand==1 else .25
			for slice in 8:
				var cross:=TAU*slice/8.0
				vertices.append(center+Vector3(radial.x*cos(cross),sin(cross),radial.y*cos(cross))*size)
		for edge in rim.size():
			for side in 8:
				var next_edge: int=(edge+1)%rim.size()
				var next_side:int=(side+1)%8
				var a: int=edge*8+side;var b:int=next_edge*8+side;var c:int=next_edge*8+next_side;var d:int=edge*8+next_side
				for index in [a,b,c,a,c,d]:
					tool.set_uv(Vector2(float(floori(float(index)/8.0))*.32,float(index%8)/8.0))
					tool.add_vertex(vertices[index])
		tool.generate_normals();tool.generate_tangents()
		var mesh:=MeshInstance3D.new();mesh.mesh=tool.commit();mesh.material_override=Model.bark_material();wall.add_child(mesh)
	# Unbroken boundary remains visible between destructible lash actors.
	for index in range(0,rim.size(),3):
		var point:=rim[index];var outward:=Vector3(point.x,0,point.y).normalized()
		var tip:=Vector3(point.x,2.15+sin(float(index)*1.7)*.31,point.y)+outward*.34
		Model.root_segment(wall,Vector3(point.x,.1,point.y),tip,.34,.09)

static func local(point:Vector3,observer:Vector3,sight:float)->bool:
	return Vector2(point.x,point.z).distance_to(Vector2(observer.x,observer.z))<=sight

static func line_segments(fx:Node,event:Dictionary,center:Vector3,radius:float,style:String)->Array:
	var result:Array=[]
	if radius<=0.01:return result
	var count:=maxi(32,ceili(radius*6.0))
	for index in count:
		var a:=TAU*float(index)/count;var b:=TAU*(float(index)+1)/count
		if style=="dashes":b=lerpf(a,b,.64)
		var left:=center+Vector3(cos(a),0,sin(a))*radius
		var right:=center+Vector3(cos(b),0,sin(b))*radius
		var nearest:=Geometry3D.get_closest_point_to_segment(fx.observer,left,right)
		if not local(nearest,fx.observer,fx.sight-.04):continue
		if fx.stage.visual_field!=null and not fx.stage.visual_field.inside_floor(left.lerp(right,.5),-.20) and event.role!="orchard_cage_rise":continue
		result.append([left,right,.16 if style=="crest" else .085])
		if style=="crest":
			# Broken, dirt-coloured raised teeth and a short wake behind the
			# actual front. No extra swept edge exists ahead of it.
			var ray:Vector3=(left-center).normalized()
			var high:float=.22+float(posmod(index*37,9))*.045
			result.append([left-ray*.20+Vector3.UP*high,right-ray*.12+Vector3.UP*(high*.70),.19])
			if index%3==0:result.append([left-ray*.44,left+Vector3.UP*.07,.075])
	return result

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var role:String=event.role
	# The snapshot retains every scheduled wave for recovery and network
	# comparison; only the upcoming crest needs an on-screen forecast.
	if role=="orchard_wave_pending" and event.get("future",false) and float(event.remaining)>1.5:
		hint.root.hide();return
	var at:Vector3=fx.point(event.to)+Vector3.UP*.075
	var from:Vector3=fx.point(event.from)+Vector3.UP*.075
	var radius:float=event.radius
	var segments:Array=[]
	var tint:=Color("#f1bf88")
	var show_rock:=false
	var label_point:=at+Vector3.UP*1.2
	match role:
		"orchard_wave":
			segments=line_segments(fx,event,at,radius,"crest")
			tint=Color("#f4a766") if event.profile!="small" else Color("#dec188")
		"orchard_wave_pending":
			segments=line_segments(fx,event,at,float(event.inner),"dashes")
			segments.append_array(line_segments(fx,event,at,radius,"dashes"))
			var ray:=Vector3(fx.observer.x-at.x,0,fx.observer.z-at.z).normalized()
			# A local inward/outward indication warns distant players without
			# drawing a solid damage disc or a false contact at sight's edge.
			var middle:Vector3=at+ray*clampf(fx.observer.distance_to(at),float(event.inner)+.8,radius-.7)
			if local(middle,fx.observer,fx.sight) and fx.stage.visual_field.inside_floor(middle,.3):
				var side:=ray.cross(Vector3.UP)
				segments.append([middle-ray*.5,middle+ray*.43,.06]);segments.append([middle+side*.22,middle+ray*.43,.06]);segments.append([middle-side*.22,middle+ray*.43,.06])
			label_point=middle+Vector3.UP*1.0+ray.cross(Vector3.UP)*1.0
		"orchard_drag":
			tint=Color("#c4d0a3")
			segments=line_segments(fx,event,at,.9,"dashes")
			var ray:Vector3=(at-from).normalized()
			for i in 3:
				var point:=from.lerp(at,float(i+1)/4.0)
				var side:=ray.cross(Vector3.UP)
				if local(point,fx.observer,fx.sight):
					segments.append([point-side*.32,point+ray*.37,.075]);segments.append([point+side*.32,point+ray*.37,.075])
		"orchard_cage_rise":
			segments=line_segments(fx,event,at,radius,"dashes")
			var growth:=1.0-clampf(float(event.remaining)/(Rules.CAGE_MIN_MS*.001),0.0,1.0)
			for i in 96:
				var ray:=Vector3(cos(TAU*i/96.0),0,sin(TAU*i/96.0))
				var middle:=at+ray*radius
				if local(middle,fx.observer,fx.sight):segments.append([middle,middle+ray*.13+Vector3.UP*(.22+growth*.65),.12])
			for packed in event.get("sites",[]):
				var site:Vector3=fx.point(packed)+Vector3.UP*.075
				segments.append_array(line_segments(fx,event,site,.82,"dashes"))
			var direction:=Vector3(fx.observer.x,0,fx.observer.z).normalized()
			if direction.length_squared()>.01 and fx.observer.length()>radius-5.0:
				var middle:=direction*(radius-.8)+Vector3.UP*.075
				var side:=direction.cross(Vector3.UP)
				segments.append([middle+side*.5,middle-direction*.65,.13]);segments.append([middle-side*.5,middle-direction*.65,.13])
				label_point=middle-direction*1.0+Vector3.UP*1.35
			else:label_point=fx.observer+Vector3.UP*1.8
		"orchard_rockfall":
			tint=Color("#ffbe83")
			segments=line_segments(fx,event,at,radius,"solid")
			if local(at,fx.observer,fx.sight):
				for turn in [Vector3.RIGHT,Vector3.FORWARD]:segments.append([at-turn*radius*.40,at+turn*radius*.40,.10])
			var launch:Vector3=fx.point(event.launch)
			label_point=at+Vector3.UP*.75+Vector3.RIGHT*.8
			var t:float=event.flight
			var rock:=launch.lerp(at,t)+Vector3.UP*(sin(t*PI)*5.7+.22*(1-t))
			show_rock=local(rock,fx.observer,fx.sight)
			if show_rock:
				if not hint.has("rock"):
					if stone_mesh==null:
						stone_mesh=SphereMesh.new();stone_mesh.radius=.53;stone_mesh.height=1.06;stone_mesh.radial_segments=7;stone_mesh.rings=3
						stone_material=StandardMaterial3D.new();stone_material.albedo_color=Color("#87765c");stone_material.roughness=1.0
					var node:=MeshInstance3D.new();node.mesh=stone_mesh;node.material_override=stone_material;node.scale=Vector3(1.0,.77,1.23)
					hint.root.add_child(node);hint.rock=node
				hint.rock.position=rock;hint.rock.rotation=Vector3(t*5.0,t*12.0,t*3.0);hint.rock.show()
	if hint.has("rock") and not show_rock:hint.rock.hide()
	var mesh:ImmediateMesh=hint.mesh.mesh;mesh.clear_surfaces()
	if not segments.is_empty():
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in segments:fx.ribbon(mesh,row[0],row[1],row[2])
		mesh.surface_end()
	var material:=hint.mesh.material_override as StandardMaterial3D
	tint.a=.88;material.albedo_color=tint;material.emission=tint
	var cue:String=event.get("cue","")
	var show_label:=not cue.is_empty() and local(label_point,fx.observer,fx.sight)
	if show_label:
		if not hint.has("label"):
			var label:=Label3D.new();hint.root.add_child(label);hint.label=label
			label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;label.font_size=26;label.pixel_size=.008;label.outline_size=10;label.no_depth_test=true
		hint.label.position=label_point;hint.label.text=cue;hint.label.show()
	elif hint.has("label"):hint.label.hide()
	hint.root.visible=not segments.is_empty() or show_rock or show_label
