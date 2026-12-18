extends RefCounted
## Project the real authored boundary and committed hazard samples. The wall
## mesh is not a second collision map, and the crest never advances itself.
const Rules=preload("res://orchard_moves.gd")
const Model=preload("res://orchard_model.gd")
const ROLE:=["orchard_wave","orchard_wave_pending","orchard_drag","orchard_rockfall","orchard_cage_rise",Rules.FURROW]
const Earth=preload("res://orchard_earth.gd")

static func rim_point(rim:PackedVector2Array,edge:float)->Vector2:
	var at:=posmod(floori(edge),rim.size())
	return rim[at].lerp(rim[(at+1)%rim.size()],fposmod(edge,1.0))

## Batched tapered wood. Bark grain follows the length of the root, not the
## cross section. Nothing here owns collision or a destructible life.
# The camera looks past the southern rim. Keep this lip low enough to
# see the player's boots during the push, including while closing.
static func lip(normal:Vector2)->float:
	return 1.-.50*smoothstep(.34,.92,normal.y)

static func wall_mesh(rim:PackedVector2Array)->ArrayMesh:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# An unbroken low root mass makes the boundary readable from either side.
	# A second irregular crossing root and individual arches break the old
	# fence silhouette, so the player sees the wood push out of the seams.
	for strand in 2:
		var points:Array[Vector3]=[];var widths:Array[float]=[]
		for index in range(rim.size()*2+1):
			var p:=rim_point(rim,float(index)*.5);var a:=TAU*float(index)/float(rim.size()*2)
			var radial:=p.normalized();var depth:=.07+.14*sin(a*11.0+strand*PI)
			var height:=.24+.09*sin(a*9.0) if strand==0 else .57+.25*sin(a*6.0)+.14*cos(a*11.0)
			points.append(Vector3(p.x+radial.x*depth,height*lip(radial),p.y+radial.y*depth));widths.append(.39+.035*cos(a*13.0) if strand==0 else .28+.04*sin(a*17.0))
		Earth.root_tube(tool,points,widths,float(strand)*.32)
	for i in 26:
		var start:=float(i)*float(rim.size())/26.0+.23*sin(i*1.2)
		var length:=2.7+.70*sin(i*3.7)
		var peak:=.88+.67*absf(sin(i*2.31+.6))
		var points:Array[Vector3]=[];var widths:Array[float]=[]
		for j in 13:
			var t:=float(j)/12.0;var p:=rim_point(rim,start+length*t);var radial:=p.normalized()
			var height:float=-.12+peak*pow(maxf(0.0,sin(PI*t)),.75)+.15*sin(TAU*t)
			var depth:float=.15+.22*sin(PI*t)*sin(i*2.6)
			points.append(Vector3(p.x+radial.x*depth,height*lip(radial),p.y+radial.y*depth));widths.append(lerpf(.40,.07,t)*(.76+.24*sin(PI*t)))
		Earth.root_tube(tool,points,widths,float(i)*.19)
	tool.generate_tangents() # Continuous bark grain.
	return tool.commit()

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	var rim:PackedVector2Array=field.generated.layout.boundary.playable.outline
	var wall:=Node3D.new();wall.name="OrchardRootCage";parent.add_child(wall);wall.position=stage.WILD_OFFSET
	wall.set_meta("rim",rim.duplicate())
	var mesh:=MeshInstance3D.new();mesh.mesh=wall_mesh(rim);mesh.material_override=Model.bark_material();wall.add_child(mesh)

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
	var show_earth:=false
	if role in [Rules.FURROW,"orchard_rockfall"] and not hint.has("loam"):hint.loam=Earth.surface(hint.root)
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
		Rules.FURROW:
			show_earth=Earth.draw_fan(fx,hint,event,from,(at-from).normalized(),segments)
		"orchard_rockfall":
			tint=Color("#ffbe83")
			segments=line_segments(fx,event,at,radius,"solid")
			if local(at,fx.observer,fx.sight):
				for turn in [Vector3.RIGHT,Vector3.FORWARD]:segments.append([at-turn*radius*.40,at+turn*radius*.40,.10])
			var launch:Vector3=fx.point(event.launch)
			var t:float=event.flight
			show_earth=Earth.rock(fx,hint.loam,launch,at,t)
	if hint.has("loam") and not show_earth:hint.loam.hide()
	if hint.has("fan") and role!=Rules.FURROW:hint.fan.hide()
	var mesh:ImmediateMesh=hint.mesh.mesh;mesh.clear_surfaces()
	if not segments.is_empty():
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for row in segments:fx.ribbon(mesh,row[0],row[1],row[2])
		mesh.surface_end()
	var material:=hint.mesh.material_override as StandardMaterial3D
	tint.a=.88;material.albedo_color=tint;material.emission=tint
	hint.root.visible=not segments.is_empty() or show_earth
