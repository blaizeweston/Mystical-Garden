extends RefCounted
## A single deterministic presentation of the uprooted orchard. All raised
## trees sit beyond the existing outer floor; only step-over remnants occupy
## its routes. The real final collision and wall tendrils remain OrchardFight.
const Layout=preload("res://assets/terrain_m02/wilds_boss_layout.gd")
const Shape=preload("res://assets/terrain_m02/terrain_feature_geometry.gd")
const Scenery=preload("res://assets/terrain_m02/revised/scenery_art.gd")
const Props=preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const Boundary=preload("res://assets/terrain_m02/wilds_boundary_mesh.gd")
const Landforms=preload("res://assets/terrain_m02/revised/landform_art.gd")
const Rules=preload("res://orchard_moves.gd")
const Cage=preload("res://orchard_arena_visuals.gd")
const Model=preload("res://orchard_model.gd")
const FLOOR_SHADER=preload("res://assets/shaders/orchard_floor.gdshader")
const SOIL=preload("res://assets/terrain_m02/revised/ground/B.png")
const LITTER=preload("res://assets/terrain_m02/revised/ground/D.png")
const ROW_SPACING:=4.2
const ROW_PITCH:=4.6
const ROW_START:=-19.1
const ROW_SHIFT:=.55
const TREE_TYPES:=["tree_a","tree_b","tree_c","tree_d"]
const LOW_HEIGHT:=.16

static func opening_outline()->PackedVector2Array:
	return Layout.open_outline(Layout.BOSS_RADII[20])

static func phase_seed(seed_value:int)->float:
	return float(posmod(seed_value,1001))*.006

static func root_hollows(seed_value:int)->Array[Vector2]:
	var points:Array[Vector2]=[]
	var arena:=Shape.shape("old_orchard","playable",opening_outline())
	for row in [-4,-3,-2,-1,1,2,3,4]:
		for col in range(9):
			var z:float=float(col)*ROW_PITCH+ROW_START+float(posmod(absi(row),2))*ROW_SHIFT
			var x:float=float(row)*ROW_SPACING+sin(z*.35+phase_seed(seed_value))*.24+sin(z*.82)*.10
			var at:=Vector2(x,z)
			if Shape.signed_distance(arena,at)<-1.4:points.append(at)
	return points

static func record(id:String,role:String,at:Vector2,size:Vector3,yaw:float)->Dictionary:
	return {"id":id,"role":role,"at":at,"size":size,"yaw":yaw}

static func dressing(seed_value:int)->Array[Dictionary]:
	# Local seed affects only art; rotations/variants do not consume gameplay RNG.
	var phase:=phase_seed(seed_value)
	var result:Array[Dictionary]=[]
	var arena:=Shape.shape("old_orchard","playable",opening_outline())
	# Two broken rows beside each gate. Trunk centers and their lower bands
	# remain well beyond the physical approach, even at maximum model scale.
	for side:float in [-1.0,1.0]:
		for end:float in [-1.0,1.0]:
			result.append(record("tree_b","tree",Vector2(side*5.30,end*23.80),Vector3(.77,5.5,0),phase+side*.9))
			result.append(record("tree_a","tree",Vector2(side*6.05,end*24.10),Vector3(.92,6.10,0),phase-side*.6))
			result.append(record("stump","fallen_timber",Vector2(side*7.5,end*22.35),Vector3(1.35,.74,1.3),phase+side))
	for i in 18:
		var a:=TAU*(float(i)+.25)/18.0
		var at:=Vector2.from_angle(a)*(26.05+.32*sin(i*3.31+phase))
		if Shape.signed_distance(arena,at)<1.3:continue
		if absf(at.x)<8.5 and absf(at.y)>21.0:continue
		var height:=5.6+.85*sin(i*2.55+phase)
		result.append(record(TREE_TYPES[posmod(i+seed_value,4)],"tree",at,Vector3(1.0,height,0),a+phase+i*.43))
	# Socket sites retain a row pattern; not all contain an obvious stump.
	# Everything within the walkable floor is at most the normal step-over
	# height, including exposed roots and the tiny pieces of fallen timber.
	var hollows:=root_hollows(seed_value)
	for i in hollows.size():
		var at:=hollows[i];var r:=posmod(i*7+seed_value,11)
		var angle:=phase+float(i)*2.39996
		if r<4:
			result.append(record("stump","fallen_timber",at+Vector2.from_angle(angle)*.21,Vector3(1.20,LOW_HEIGHT,1.10),angle))
		elif r<9:
			result.append(record("roots","root_arch",at+Vector2.from_angle(angle)*.74,Vector3(1.8,.14,1.30),angle))
		if i%4==0:
			result.append(record("log","fallen_timber",at+Vector2.from_angle(angle+1.5)*1.1,Vector3(.70,.14,1.85),angle))
		if i%9==0:
			result.append(record("rock_a","rock",at+Vector2.from_angle(angle-1.2)*.90,Vector3(.60,.12,.62),angle))
	# Part-buried wood at irregular intervals exposes the future cage seam
	# without an emissive warning or a free-standing wall before the tell.
	for i in range(0,48,4):
		var at:=Vector2.from_angle(TAU*float(i)/48.0)*Rules.CAGE_RADIUS
		result.append(record("roots","root_arch",at,Vector3(.72,.12,1.52),atan2(at.x,at.y)+.65*sin(float(i))))
	return result

static func ground(parent:Node3D,outline:PackedVector2Array,seed_value:int)->void:
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		var at:=outline[index];tool.set_uv(at);tool.set_normal(Vector3.UP);tool.add_vertex(Vector3(at.x,.022,at.y))
	var material:=ShaderMaterial.new();material.shader=FLOOR_SHADER
	material.set_shader_parameter("soil",SOIL);material.set_shader_parameter("litter",LITTER)
	material.set_shader_parameter("seed_phase",phase_seed(seed_value));material.set_shader_parameter("cage_radius",Rules.CAGE_RADIUS)
	material.set_shader_parameter("row_spacing",ROW_SPACING);material.set_shader_parameter("row_pitch",ROW_PITCH)
	material.set_shader_parameter("row_start",ROW_START);material.set_shader_parameter("row_shift",ROW_SHIFT)
	var surface:=MeshInstance3D.new();surface.name="TornEarth";surface.mesh=tool.commit();surface.material_override=material
	surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(surface)

static func dressing_pose(row:Dictionary,bounds:AABB)->Transform3D:
	var size:Vector3=row.size
	var scale:=Vector3(size.x,1.0,size.x)*size.y/bounds.size.y if row.role=="tree" else size/bounds.size
	return Props.placed_pose(bounds,Basis(Vector3.UP,row.yaw)*Basis.from_scale(scale),row.at,.027)

static func place_dressing(stage:Node,parent:Node3D,scenery,records:Array[Dictionary])->void:
	var groups:Dictionary={}
	for row in records:
		var asset:Dictionary=scenery.asset(row.id)
		var pose:=dressing_pose(row,asset.bounds)
		if not groups.has(row.id):groups[row.id]={"role":row.role,"transforms":[]}
		groups[row.id].transforms.append(pose)
	for id:String in groups:
		var group:Dictionary=groups[id];var model:Dictionary=scenery.entry(id,group.role,group.role=="tree")
		# Bark and uprooted wood should retain their warm material identity
		# even in a green or cold biome. These are floor-local material copies.
		if group.role in ["tree","fallen_timber","root_arch"]:
			model.material=model.material.duplicate()
			model.material.set_shader_parameter("bark_color",Vector3(.91,.71,.50))
			model.material.set_shader_parameter("leaf_color",Vector3(.58,.54,.35) if group.role=="tree" else Vector3(.74,.56,.35))
		var multimesh:=MultiMesh.new();multimesh.transform_format=MultiMesh.TRANSFORM_3D;multimesh.mesh=model.mesh
		multimesh.instance_count=group.transforms.size()
		for i in multimesh.instance_count:multimesh.set_instance_transform(i,group.transforms[i])
		var batch:=MultiMeshInstance3D.new();batch.name="Orchard_"+id;batch.multimesh=multimesh
		batch.material_override=model.material;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(batch)
		# Use the same canopy-thinning and local graphics preference owner as
		# ordinary Wilds assets. No per-frame update or duplicated observer.
		stage.wilds_air.materials[model.key]=model.material

static func dress_bank(bank:MeshInstance3D,weights:Vector3)->void:
	# The existing x/z stop line remains exactly where it was. Lower the
	# visible bank so the orchard trunks emerge through it, not behind a
	# tall green curtain. Match the torn soil with a weathered warm tint.
	bank.scale.y=.63
	bank.material_override=Landforms.coat(weights)
	bank.material_override.set_shader_parameter("tint",Color("#6c553a"))

## Only the visible remains of the previous draw can wilt. Never restore a
## dead scout or revive a wall when loading an already completed floor.
static func withdraw(stage:Node,orchard:Node3D,pack:PackedFloat32Array,release_wall:bool)->void:
	var now:=Model.Clock.now()
	var debris:Node3D=orchard.get_node_or_null("WitheringWood")
	if release_wall:
		debris=Node3D.new()
		debris.name="WitheringWood"
		orchard.add_child(debris)
		var rim:=Cage.wall_view(Layout.inner_outline(Rules.CAGE_RADIUS))
		rim.set_meta("fell",now)
		rim.set_meta("rim",true)
		debris.add_child(rim)
	for slot in stage.scout_models.size():
		if stage.support_hp[slot]<=0 or not stage.support_models[slot].visible:continue
		var actor:Dictionary=stage.scout_models[slot]
		if not actor.get("orchard_presentation",false):continue
		var index:int=slot*stage.PACK_STRIDE+2
		if not release_wall and (index>=pack.size() or pack[index]>0.):continue
		if debris==null:
			debris=Node3D.new()
			debris.name="WitheringWood"
			orchard.add_child(debris)
		var shed:=Model.make_wall()
		shed.transform=stage.support_models[slot].transform*actor.model.transform
		shed.position-=stage.WILD_OFFSET
		shed.material_override=actor.model.material_override.duplicate()
		shed.material_override.set_shader_parameter("bruised",0.)
		shed.set_meta("fell",now)
		debris.add_child(shed)
	if debris==null:return
	for part:MeshInstance3D in debris.get_children():
		var wall:=part.has_meta("rim")
		var amount:float=(now-int(part.get_meta("fell")))/(1010. if wall else 790.)
		if amount>=1. or amount<0.:
			debris.remove_child(part)
			part.queue_free()
		else:
			part.material_override.set_shader_parameter("release_amount" if wall else "fall",amount)
	if debris.get_child_count()==0:
		orchard.remove_child(debris)
		debris.queue_free()

static func update_rise(stage:Node,radius:float,pack:PackedFloat32Array,release_wall:bool)->void:
	var orchard:Node3D=stage.terrain.get_node_or_null("TornOrchard")
	if orchard==null:return
	if orchard.get_meta("phase") in [Rules.CAGED_PHASE,Rules.RELEASED_PHASE]:
		withdraw(stage,orchard,pack,release_wall)
		return
	var rise:MeshInstance3D=orchard.get_node_or_null("EmergingRoots")
	if radius<=0.0:
		if rise!=null:orchard.remove_child(rise);rise.queue_free()
		return
	var progress:=clampf((Rules.CAGE_START_RADIUS-radius)/(Rules.CAGE_START_RADIUS-Rules.CAGE_RADIUS),0.0,1.0)
	if rise==null:
		rise=Cage.wall_view(Layout.inner_outline(Rules.CAGE_RADIUS))
		rise.name="EmergingRoots"
		rise.extra_cull_margin=Rules.CAGE_START_RADIUS-Rules.CAGE_RADIUS
		orchard.add_child(rise)
	rise.material_override.set_shader_parameter("radius",radius)
	rise.material_override.set_shader_parameter("growth",progress)
	rise.set_meta("radius",radius)

static func build(stage:Node,parent:Node3D,field:RefCounted)->void:
	var orchard:=Node3D.new();orchard.name="TornOrchard";parent.add_child(orchard);orchard.position=stage.WILD_OFFSET
	var seed_value:int=field.configured_key.z
	orchard.set_meta("map_key",field.configured_key);orchard.set_meta("phase",field.boss_phase)
	var outline:=opening_outline()
	ground(orchard,outline,seed_value)
	var features:Node3D=parent.get_node("Wilds/Features")
	place_dressing(stage,orchard,features.scenery,dressing(seed_value))
	if field.boss_phase==Rules.CAGED_PHASE:
		# Do not replace the old orchard with a new dirt embankment inside
		# the fight. The roots rise through the dormant seams and the former
		# routes remain visibly outside the wall but physically unavailable.
		# Only the *view* of the outer bank is restored, not its navigation.
		features.boundary_view.hide()
		var border:=Layout.border(Shape.shape("old_orchard","playable",outline),0)
		var bank:=MeshInstance3D.new();bank.name="OldPerimeter"
		bank.mesh=Landforms.weathered_mesh(Boundary.build(border,seed_value,true),Vector3.ZERO,features.scenery.weights)
		dress_bank(bank,features.scenery.weights);orchard.add_child(bank)
		Cage.build(stage,parent,field)
	else:
		var bank:=features.boundary_view.get_child(0) as MeshInstance3D
		if bank!=null:dress_bank(bank,features.scenery.weights)
	stage.set_wilds_art(stage.wilds_art_values)
