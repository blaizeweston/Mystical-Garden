extends RefCounted
## The same polygons certify feet and form the visible causeways. Wet banks
## are a low sculptural ground treatment, not new collision or elevation.
const Rules=preload("res://drowned_moves.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Layout=preload("res://assets/terrain_m02/drowned_basin_layout.gd")

static func dirt(tint:Color)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new();mat.albedo_color=tint
	mat.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png")
	mat.roughness=.94;mat.cull_mode=BaseMaterial3D.CULL_DISABLED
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

static func batch(parent:Node3D,records:Array[Transform3D],mesh:Mesh,mat:Material)->void:
	if records.is_empty():return
	var multimesh:=MultiMesh.new();multimesh.transform_format=MultiMesh.TRANSFORM_3D;multimesh.mesh=mesh;multimesh.instance_count=records.size()
	for i in records.size():multimesh.set_instance_transform(i,records[i])
	var node:=MultiMeshInstance3D.new();node.multimesh=multimesh;node.material_override=mat;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(node)

static func dress(parent:Node3D,layout:Dictionary,phase:int)->void:
	# Sparse water-edge vegetation makes the raised wet shelves distinguishable
	# without adding any new blocker or hiding the crossing. Just two batches.
	var stones:Array[Transform3D]=[];var reeds:Array[Transform3D]=[]
	var edges:Array=[]
	if Rules.final_basin(phase):edges.append(Layout.circle(Rules.INNER_WATER_RADIUS))
	else:edges=[Layout.shore(-1.0),Layout.shore(1.0)]
	for edge:PackedVector2Array in edges:
		for index in range(1,edge.size(),3):
			var at:=edge[index]
			if at.length()>Rules.ARENA_RADIUS-1.25 or Shape.in_any(layout.crossings,at,.40):continue
			var dry:=at.normalized() if Rules.final_basin(phase) else Vector2(signf(at.x),0)
			var tangent:=dry.orthogonal();var wave:=sin(index*2.76)
			for j in 2:
				var rock:=at+dry*(.10-j*.23)+tangent*(wave*.14+j*.29)
				var size:=Vector3(.54+.18*cos(index+j),.18+.05*sin(index*1.8+j),.62+.22*wave)
				stones.append(Transform3D(Basis(Vector3.UP,index*.87+j).scaled(size),Vector3(rock.x,.025 if j==0 else -.12,rock.y)))
			if index%2==1:
				for j in 3:
					var point:=at-dry*.17+tangent*(float(j)-1.0)*.18
					var length:=.35+.16*cos(index*2.1+j)
					var direction:=(Vector3.UP+Vector3(dry.x,0,dry.y)*(.12+.15*j)).normalized()
					reeds.append(Transform3D(Basis(Quaternion(Vector3.UP,direction)).scaled(Vector3(.030,length,.030)),Vector3(point.x,length*.43,point.y)))
	var pebble:=SphereMesh.new();pebble.radius=.5;pebble.height=1.0;pebble.radial_segments=7;pebble.rings=4
	var reed:=CylinderMesh.new();reed.top_radius=.12;reed.bottom_radius=.5;reed.height=1.0;reed.radial_segments=5
	var stone_mat:=StandardMaterial3D.new();stone_mat.albedo_color=Color("#544c42");stone_mat.roughness=.84
	var reed_mat:=StandardMaterial3D.new();reed_mat.albedo_color=Color("#7d8764");reed_mat.roughness=.92
	batch(parent,stones,pebble,stone_mat);batch(parent,reeds,reed,reed_mat)

static func update(stage:Node,field:RefCounted)->bool:
	var old:Node=stage.terrain.get_node_or_null("DrownedBasin")
	if old==null:return false
	stage.terrain.remove_child(old);old.queue_free();build(stage,stage.terrain,field)
	return true

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	var basin:=Node3D.new();basin.name="DrownedBasin";parent.add_child(basin);basin.position=stage.WILD_OFFSET
	basin.set_meta("map_key",field.configured_key);basin.set_meta("phase",field.boss_phase)
	var layout:Dictionary=field.generated.layout
	var bank:=dirt(Color("#697466"));var mud:=dirt(Color("#443e33"))
	var water:=ShaderMaterial.new();water.shader=preload("res://assets/shaders/drowned_basin_water.gdshader")
	for pool in layout.water:top(basin,Shape.boundary(pool),-.24,water)
	if Rules.final_basin(field.boss_phase):
		var shore:=Layout.circle(Rules.INNER_WATER_RADIUS);var raised:=Layout.circle(Rules.INNER_WATER_RADIUS+.60)
		strip(basin,Layout.circle(Rules.ARENA_RADIUS),raised,.068,.068,bank)
		strip(basin,raised,shore,.068,-.23,mud)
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
			strip(basin,outer,inner,.073,-.23,mud,false)
		# A wet moss-and-earth finish on the exact certified crossing.
		const Banks=preload("res://assets/terrain_m02/revised/landform_art.gd")
		var crossing:=Banks.coat(Vector3.UP)
		crossing.set_shader_parameter("deck",true)
		crossing.set_shader_parameter("earth",preload("res://assets/terrain_m02/revised/ground/B.png"))
		crossing.set_shader_parameter("tint",Color("#856644"))
		for deck in layout.crossings:
			var outline:=Shape.boundary(deck)
			# Low, continuous raised edges let players read where the actual deck ends.
			var inset:=PackedVector2Array()
			for point in outline:inset.append(point.lerp(deck.bounds.get_center(),.032))
			top(basin,inset,.092,crossing)
			strip(basin,inset,outline,.097,-.225,mud)
	dress(basin,layout,field.boss_phase)
