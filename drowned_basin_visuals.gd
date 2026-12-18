extends RefCounted
## The same polygons certify feet and form the visible causeways. Wet banks
## are a low sculptural ground treatment, not new collision or elevation.
const Rules=preload("res://drowned_moves.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Layout=preload("res://assets/terrain_m02/drowned_basin_layout.gd")

static func waterline(lake:bool,land:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://assets/shaders/drowned_basin_water.gdshader")
	mat.set_shader_parameter("land",land)
	mat.set_shader_parameter("lake",lake)
	mat.set_shader_parameter("lake_radius",Rules.INNER_WATER_RADIUS)
	mat.set_shader_parameter("rim",Rules.ARENA_RADIUS)
	mat.set_shader_parameter("narrows",Rules.NARROW_WIDTH)
	mat.set_shader_parameter("channel",Rules.WATER_HALF_WIDTH)
	mat.set_shader_parameter("crossing",Rules.CROSSING_Z[1])
	mat.set_shader_parameter("earth",preload("res://assets/terrain_m02/revised/ground/B.png"))
	mat.set_shader_parameter("leaves",preload("res://assets/terrain_m02/revised/ground/D.png"))
	return mat

static func top(parent:Node3D,outline:PackedVector2Array,height:float,mat:Material)->void:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris:=Geometry2D.triangulate_polygon(outline)
	for index in tris:
		var p:=outline[index];tool.set_uv(p*.6);tool.set_normal(Vector3.UP);tool.add_vertex(Vector3(p.x,height,p.y))
	if tris.is_empty():return
	var piece:=MeshInstance3D.new();piece.mesh=tool.commit();piece.material_override=mat;piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(piece)

static func strip(parent:Node3D,outer:PackedVector2Array,inner:PackedVector2Array,h1:float,h2:float,mat:Material,closed:=true)->void:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in (outer.size() if closed else outer.size()-1):
		var o:=Vector3(outer[i].x,h1,outer[i].y);var p:=Vector3(outer[(i+1)%outer.size()].x,h1,outer[(i+1)%outer.size()].y)
		var q:=Vector3(inner[(i+1)%inner.size()].x,h2,inner[(i+1)%inner.size()].y);var r:=Vector3(inner[i].x,h2,inner[i].y)
		for point in [o,p,q,o,q,r]:tool.set_uv(Vector2(point.x,point.z)*.6);tool.add_vertex(point)
	tool.generate_normals()
	var piece:=MeshInstance3D.new();piece.mesh=tool.commit();piece.material_override=mat;piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(piece)

# A single opaque, flat-shaded batch per topology. The seeded clumps are
# local decoration and never consume encounter RNG or change ground queries.
class WaterGarden:
	var mesh:=SurfaceTool.new()
	var rng:=RandomNumberGenerator.new()

	func _init():
		mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

	func tri(a:Vector3,b:Vector3,c:Vector3,tint:Color)->void:
		var n:=(b-a).cross(c-a).normalized()
		if n.y<0:n=-n
		mesh.set_normal(n)
		mesh.set_color(tint)
		mesh.add_vertex(a);mesh.add_vertex(b);mesh.add_vertex(c)

	func plate(center:Vector3,along:Vector3,across:Vector3,tint:Color,height:float)->void:
		# Broken corners and a bevel catch light on both slate and rootwood.
		var outline:Array[Vector3]=[]
		for cut in [Vector2(-1,-.64),Vector2(-.72,-1),Vector2(.72,-1),Vector2(1,-.68),Vector2(1,.61),Vector2(.76,1),Vector2(-.65,1),Vector2(-1,.65)]:
			outline.append(along*cut.x*rng.randf_range(.88,1.)+across*cut.y*rng.randf_range(.92,1.))
		for i in outline.size():
			var a:=outline[i-1];var b:=outline[i]
			var p:=center+a*.94;var q:=center+b*.94
			var u:=center+a-Vector3.UP*height;var v:=center+b-Vector3.UP*height
			tri(center+Vector3.UP*height*.15,p,q,tint)
			tri(p,u,v,tint.darkened(.23));tri(v,q,p,tint.darkened(.16))

	func leaf(base:Vector3,stem:Vector3,side:Vector3,lift:float,shade:Color)->void:
		var tip:=base+stem
		var ridge:=base+stem*.53+Vector3.UP*lift
		var mid:=ridge-Vector3.UP*side.length()*.38
		tri(base,mid-side,ridge,shade.darkened(.30));tri(ridge,mid-side,tip,shade)
		tri(base,mid+side,ridge,shade.darkened(.18));tri(ridge,mid+side,tip,shade.lightened(.09))

	func pad(pos:Vector3,size:float,flower:bool)->void:
		var turn:=rng.randf_range(.0,TAU)
		var tint:=Color("#437969").lerp(Color("#839956"),rng.randf()*.84)
		for i in 13:
			var a:=Vector3.RIGHT.rotated(Vector3.UP,turn+i*.45)
			var b:=Vector3.RIGHT.rotated(Vector3.UP,turn+(i+1)*.45)
			var p:=pos+size*(a+Vector3.UP*.12)
			var q:=pos+size*(b+Vector3.UP*.12)
			tri(pos,p,q,tint.darkened(.039*sin(i*3.)))
			tri(pos,p,pos+(a*.94+b*.04+Vector3.UP*.13)*size,tint.lightened(.103))
		if not flower:return
		var center:=pos+Vector3.UP*.064
		for i in 12:
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/7.)
			var height:=.29 if i<7 else .57
			leaf(center,((.72 if i<7 else .42)*axis+Vector3.UP*height)*size,axis.cross(Vector3.UP)*size*.153,.012,Color("#f2ddb1") if i<7 else Color("#fffae5"))
		plate(center+Vector3.UP*size*.34,Vector3.LEFT*size*.18,Vector3.BACK*size*.18,Color("#ecab44"),.045)

	func rushes(base:Vector3,size:float)->void:
		var leaf_color:=Color("#327369").lerp(Color("#9b9b55"),rng.randf())
		for j in 11:
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,j*2.4)
			var arc:=(axis*rng.randf_range(.12,.55)+Vector3.UP*(.24+.038*j))*size
			leaf(base,arc,axis.cross(Vector3.UP)*size*.052,size*.14,leaf_color)
		for j in 2:
			var slope:=Vector3(.18*j-.072,.77+.153*j,.10)*size
			leaf(base,slope,Vector3(.017,0,.012),0.,Color("#a68a51"))
			leaf(base+slope*.76,slope*.32,Vector3(.042,0,.03),0.,Color("#d0af6b"))

	func grow(decks:Array,phase:int,owner:Node3D=null)->void:
		# Synchronous on entry or a direct restore. During play the current
		# basin prepares only its successor, spread over several idle frames.
		var warming:=owner!=null
		var task:=self # Keep this builder alive across frame awaits.
		var lake:=Rules.final_basin(phase)
		var edges:=[Layout.circle(Rules.INNER_WATER_RADIUS)] if lake else [Layout.shore(-1.),Layout.shore(1.)]
		for edge:PackedVector2Array in edges:
			for i in edge.size():
				if warming and i%7==0:
					await owner.get_tree().process_frame
					if not is_instance_valid(owner) or not owner.is_inside_tree():return
				var point:=edge[i]
				# Flooding a crossing must not reshuffle the opposite shore.
				rng.seed=17106+i+(128 if point.x>0. else 0)
				if point.length()>Rules.ARENA_RADIUS-.95 or Shape.in_any(decks,point,.9):continue
				var dry:=Vector3(point.x,0,point.y).normalized() if lake else Vector3(signf(point.x),0,0)
				var side:=dry.cross(Vector3.UP)
				var base:=Vector3(point.x,-.205,point.y)
				if rng.randf()<.74:
					var size:=rng.randf_range(.22,.47)
					var pad_at:=base-dry*rng.randf_range(.22,.65)
					pad(pad_at,size,rng.randf()<.42)
					pad(pad_at-dry*(size+.18)+side*.19,size*.52,false)
				if sin(i*1.35+point.x*.54)<-.53:continue
				for j in 3:
					var radius:=rng.randf_range(.08,.27)
					var stone:=base+dry*(.18+.10*j)+Vector3.UP*(.157+.046*j)+side*rng.randf_range(-.32,.32)
					plate(stone,side*radius*1.3,dry*radius,Color("#426562").lerp(Color("#988e67"),rng.randf()),.16)
				if rng.randf()<.80:rushes(base+dry*.13,rng.randf_range(.62,1.11))
				# Scattered sedge and leaves spilling onto the bank. Keep paths low.
				if i%3==0:
					for j in 4:
						var toe:=base+Vector3.UP*.277+dry*rng.randf_range(.58,1.24)+side*rng.randf_range(-.57,.57)
						rushes(toe,rng.randf_range(.15,.33))
		# A broken garland around the high water mark, clear of the inner route.
		rng.seed=18203
		for j in 96:
			if warming and j%6==0:
				await owner.get_tree().process_frame
				if not is_instance_valid(owner) or not owner.is_inside_tree():return
			var dir:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/96.)
			if not lake and absf(dir.x)<.38:continue
			if cos(j*1.31)+.48*sin(j*.47)<-.55:continue
			var base:=dir*rng.randf_range(15.39,16.0)+Vector3.UP*.07
			for k in rng.randi_range(2,5):
				var drift:=dir.cross(Vector3.UP)*rng.randf_range(-.63,.63)+dir*rng.randf_range(-.53,.37)
				rushes(base+drift,rng.randf_range(.51,1.31))
			if j%3==1:
				for k in 3:
					var bloom:=base-dir*(.38+.21*k)+dir.cross(Vector3.UP)*.27*sin(k*2.1)
					pad(bloom,rng.randf_range(.15,.32),k==0)
			if j%4==0:
				plate(base+Vector3.UP*.095,dir*.26,dir.cross(Vector3.UP)*.34,Color("#606f58"),.145)

		for deck in decks:crossing(deck.bounds)
		if warming:
			await owner.get_tree().process_frame
			if not is_instance_valid(owner) or not owner.is_inside_tree():return
			owner.set_meta(&"next_planting",task.mesh.commit())

	func crossing(bounds:Rect2)->void:
		var z:=bounds.get_center().y
		rng.seed=19504 if z>0. else 19505
		# Offset, chipped paving laid between twisted borders. Keep its entire
		# tread below the surge fill and inside the authoritative rectangle.
		var pitch:=bounds.size.x/14.
		for i in 14:
			var x:=bounds.position.x+pitch*(i+.5)
			var cut:=.37*sin(i*2.38)
			for side:float in [-1.,1.]:
				var extent:=(bounds.size.y*.5-.11-side*cut)*.5
				var tint:=Color("#847765").lerp(Color("#a79775"),rng.randf())
				tint.a=.5
				plate(Vector3(x,.098,z+cut+side*extent),Vector3.RIGHT*pitch*.52,Vector3.BACK*extent*1.045,tint,.037)
		for side:float in [-1.,1.]:
			var lip:=z+side*(bounds.size.y*.5-.12)
			for strand in 2:
				var from:=Vector3.ZERO
				for i in 57:
					var a:=i*TAU/8.+strand*PI
					var p:=Vector3(bounds.position.x+i*pitch/4.,.114+.009*cos(a),lip+.055*sin(a))
					if i>0:
						var tint:=Color("#94734b") if strand==0 else Color("#a49963")
						tri(from-Vector3.BACK*.062,from+Vector3.BACK*.062,p+Vector3.BACK*.062,tint)
						tri(p+Vector3.BACK*.062,p-Vector3.BACK*.062,from-Vector3.BACK*.062,tint)
					from=p
			for end:float in [-1.,1.]:
				rushes(Vector3(end*3.38,.045,lip+side*.34),.65)
				pad(Vector3(end*1.78,-.19,lip+side*.53),.44,true)

	static func finish(parent:Node3D,planting:ArrayMesh)->void:
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://assets/shaders/drowned_basin_water.gdshader")
		mat.set_shader_parameter("earth",preload("res://assets/terrain_m02/revised/ground/B.png"))
		mat.set_shader_parameter("planted",true)
		var node:=MeshInstance3D.new()
		node.name="WaterGarden";node.mesh=planting;node.material_override=mat
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)

# Terrain clears its children and repaints in the same frame. Keep only a
# weak link across that handoff so leaving the fight releases both meshes.
static func plant(parent:Node,basin:Node3D,decks:Array,phase:int)->void:
	var previous:WeakRef=parent.get_meta(&"drowned_bank") if parent.has_meta(&"drowned_bank") else null
	var source:Node3D=previous.get_ref() if previous else null
	var planting:ArrayMesh
	if source and source.get_meta("map_key")==basin.get_meta("map_key") and source.has_meta(&"next_planting") and source.get_meta(&"next_phase")==phase:
		planting=source.get_meta(&"next_planting")
	if not planting:
		var direct:=WaterGarden.new()
		direct.grow(decks,phase)
		planting=direct.mesh.commit()
	WaterGarden.finish(basin,planting)
	parent.set_meta(&"drowned_bank",weakref(basin))
	if not basin.is_inside_tree() or Rules.final_basin(phase):return
	var next_phase:=Rules.FLOODED if phase==Rules.OPENING else Rules.WHIRLPOOL
	var remaining:=decks.slice(1)
	basin.set_meta(&"next_phase",next_phase)
	WaterGarden.new().grow(remaining,next_phase,basin)

static func update(stage:Node,field:RefCounted)->bool:
	var old:Node=stage.terrain.get_node_or_null("DrownedBasin")
	if old==null:return false
	stage.terrain.remove_child(old);old.queue_free();build(stage,stage.terrain,field)
	return true

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	var basin:=Node3D.new();basin.name="DrownedBasin";parent.add_child(basin);basin.position=stage.WILD_OFFSET
	basin.set_meta("map_key",field.configured_key);basin.set_meta("phase",field.boss_phase)
	var layout:Dictionary=field.generated.layout
	var lake:=Rules.final_basin(field.boss_phase)
	var bank:=waterline(lake,true)
	var water:=waterline(lake,false)
	for pool in layout.water:top(basin,Shape.boundary(pool),-.24,water)
	if Rules.final_basin(field.boss_phase):
		var shore:=Layout.circle(Rules.INNER_WATER_RADIUS);var raised:=Layout.circle(Rules.INNER_WATER_RADIUS+.60)
		strip(basin,Layout.circle(Rules.ARENA_RADIUS),raised,.068,.068,bank)
		strip(basin,raised,shore,.068,-.23,bank)
	else:
		var arena_outline:PackedVector2Array=layout.boundary.playable.outline
		var bank_cut:=PackedVector2Array();var right:=PackedVector2Array()
		for point in Layout.shore(-1.0):bank_cut.append(point+Vector2(-.54,0))
		for point in Layout.shore(1.0):right.append(point+Vector2(.54,0))
		right.reverse();bank_cut.append_array(right)
		for polygon in Geometry2D.clip_polygons(arena_outline,bank_cut):top(basin,polygon,.068,bank)
		for side:float in [-1.0,1.0]:
			var outer:=PackedVector2Array();var inner:=PackedVector2Array()
			for point in Layout.shore(side):
				var upper:=point+Vector2(side*.54,0)
				if upper.length()>Rules.ARENA_RADIUS-.12:continue
				inner.append(point);outer.append(upper)
			strip(basin,outer,inner,.073,-.23,bank,false)
		for deck in layout.crossings:
			var outline:=Shape.boundary(deck)
			var inset:=PackedVector2Array()
			for point in outline:inset.append(point.lerp(deck.bounds.get_center(),.032))
			top(basin,inset,.082,bank)
			strip(basin,inset,outline,.084,-.225,bank)
	plant(parent,basin,layout.crossings,field.boss_phase)
