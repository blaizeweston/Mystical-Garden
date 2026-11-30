extends MeshInstance3D
## Visuals are rebuilt from placed structure poses. One branched mesh and one animated spray batch.
const HeartRoots = preload("res://assets/terrain_m02/garden_heart_roots.gd")
const Bark = preload("res://assets/terrain_m02/heart_bark.gdshader")
const Water = preload("res://garden_water.gd")
const Irrigation = preload("res://garden_irrigation.gd")
const Art=preload("res://assets/structures/structure_art.gd")
const Joint=preload("res://assets/structures/structure_root_art.gd")

const STARTER_ORDER := [1,4,2,3,-1,-2]
var starter_plans := {} # Shared with the one-time cinematic while those six sites exist.
var paths := {} # stable structure ID -> ground path, for inspection
var receivers := {}
var growth_revision:=0
var growing_ids:Dictionary={}
var _limb_materials:Array[ShaderMaterial]=[]
var _vital_radius:=0.0
const Ambient = preload("res://assets/terrain_m02/garden_ambient.gd")
var spray := Ambient.batch("spray")
var pollen := Ambient.batch("pollen")
var intake := Ambient.batch("intake")
var _supplied := false
var _sites := {}
var _frontier_count := -1
var _terrain_revision := -1
var _stage := -1
var _water: Array = []
var _growth: Tween
var _bark := ShaderMaterial.new()
var _growing_bark := ShaderMaterial.new()

func sync_layout(records: Dictionary, garden, stage: int, frontiers: Array[Dictionary], supplied: bool, live: bool, vital_radius:=4.0) -> void:
	var sites := {}
	var new_limbs := {}
	for id: int in records:
		var at: Vector2 = records[id].at
		sites[id] = Vector3(at.x, at.y, records[id].yaw)
		if live and _stage >= 0 and (not _sites.has(id) or _sites[id]!=sites[id]):
			new_limbs[id] = true
	if frontiers.size() == _frontier_count and stage == _stage and garden.revision == _terrain_revision and is_same(garden.layout.water, _water) and supplied == _supplied and sites == _sites and vital_radius==_vital_radius:
		return
	_supplied = supplied
	_sites = sites
	_frontier_count = frontiers.size()
	_stage = stage
	_terrain_revision = garden.revision
	_water = garden.layout.water
	_vital_radius=vital_radius
	rebuild(records, garden, stage, frontiers, supplied, new_limbs)

func _init() -> void:
	name = "HeartInfrastructure"
	_bark.shader = Bark
	_growing_bark.shader = Bark
	_growing_bark.set_shader_parameter("growing_root", true)
	for effect in [spray,pollen,intake]: add_child(effect)
	apply_ambient({})

func set_root_opacity(amount: float) -> void:
	for material: ShaderMaterial in [_bark,_growing_bark]+_limb_materials: material.set_shader_parameter("heart_opacity",amount)

func apply_ambient(values: Dictionary, moving := true) -> void:
	for bark: ShaderMaterial in [_bark,_growing_bark]+_limb_materials:
		bark.set_shader_parameter("living",moving and values.get("heart.intensity",Ambient.CONTROLS["heart.intensity"][0])>0.)
		Ambient.configure(bark,"root",values)
	for effect in [spray,pollen,intake]:
		effect.visible = moving
		Ambient.configure(effect.material_override,effect.name.to_lower(),values)


func rebuild(records: Dictionary, garden, stage: int, frontiers: Array[Dictionary], supplied: bool, new_limbs := {}) -> void:
	HeartRoots.bark_stage(_bark,stage)
	HeartRoots.bark_stage(_growing_bark,stage)
	paths.clear()
	receivers.clear()
	growth_revision+=1
	growing_ids=new_limbs.duplicate()
	_limb_materials.clear()
	starter_plans.clear()
	if _growth != null:
		_growth.kill()
		_growth = null
	var batch:=ArrayMesh.new()
	var growing_materials:Array[ShaderMaterial]=[]
	var drops := SurfaceTool.new()
	drops.begin(Mesh.PRIMITIVE_TRIANGLES)
	var flowers := SurfaceTool.new()
	flowers.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ripples := SurfaceTool.new()
	ripples.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blooming := false
	var sipping := false
	var spraying := false
	var network:Array[Dictionary]=[]
	for frontier:Dictionary in frontiers:
		network.append(frontier if frontier.has("bark_u") else HeartRoots.attached(frontier,stage,network))
	var ids := records.keys()
	ids.sort()
	# In the opening, every parent must be present before its offshoot can emerge.
	for index in range(STARTER_ORDER.size()-1,-1,-1):
		var starter: int=STARTER_ORDER[index]
		if ids.has(starter):
			ids.erase(starter)
			ids.push_front(starter)
	for id: int in ids:
		var entry: Dictionary = records[id]
		var target: Vector2 = entry.at
		var kind:String=entry.kind if id not in [-1,-2] else ("living_archive" if id==-1 else "garden_gate")
		# Only physical footprints can bury a branch. A door's walkable approach stays visible.
		var corridor := Rect2(Vector2.ZERO, Vector2.ZERO).expand(target).grow(3.5)
		var footprints: Array = []
		for other: Dictionary in records.values():
			if corridor.intersects(other.footprint.bounds):
				footprints.append(other.footprint)
		var connection:=Joint.approach(kind,target,entry.yaw,id,garden,stage,network,footprints,_route)
		var plan:Dictionary=connection.plan
		receivers[id]=connection
		if id in [-2,-1,1,2,3,4]: starter_plans[id]=plan
		var main: Array[Vector3] = plan.main
		paths[id] = PackedVector3Array(main)
		network.append(plan)
		var is_growing := new_limbs.has(id)
		var surface:=Joint.mesh(kind,connection)
		var material:=Joint.material(_growing_bark if is_growing else _bark,kind,connection,target,entry.yaw)
		_append_limb(batch,surface,material)
		if is_growing:growing_materials.append(material)
		if entry.kind=="intake":
			var shore := Water.intake_shore(garden.layout.water,target)
			if shore.is_finite():
				if supplied:
					Ambient.emitter(ripples,"intake",Vector3(shore.x,.065,shore.y),entry.yaw)
					sipping = true
		elif entry.kind=="sprinkler" and supplied:
			Ambient.structure_emitters(drops,"spray",Art.pose(target,entry.yaw),Art.DATA.data.sprinkler)
			spraying = true
		elif entry.kind=="pollination_bloom":
			Ambient.structure_emitters(flowers,"pollen",Art.pose(target,entry.yaw),Art.DATA.data.pollination_bloom)
			blooming = true
	_support_links(batch,records,garden,stage)
	if not growing_materials.is_empty():
		for material in growing_materials:material.set_shader_parameter("root_progress",0.)
		_growth = create_tween()
		_growth.tween_method(func(progress:float):
			for material in growing_materials:material.set_shader_parameter("root_progress",progress),0.,1.,.85)
	mesh = batch if not records.is_empty() else null
	spray.mesh = drops.commit() if spraying else null
	pollen.mesh = flowers.commit() if blooming else null
	intake.mesh = ripples.commit() if sipping else null

func _append_limb(batch:ArrayMesh,surface:ArrayMesh,material:ShaderMaterial)->void:
	batch.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface.surface_get_arrays(0))
	batch.surface_set_material(batch.get_surface_count()-1,material)
	_limb_materials.append(material)

func _support_links(batch:ArrayMesh,records:Dictionary,_garden,stage:int)->void:
	var supports:Array=[]
	for id:int in records:
		if records[id].kind=="vital_roots":supports.append(id)
	if supports.is_empty():return
	for id:int in records:
		var bed:Dictionary=records[id]
		if bed.kind!="bed":continue
		var closest:Dictionary={}
		var nearest:=_vital_radius if _vital_radius>0. else 4.
		var source_id:=0
		for support_id:int in supports:
			var support:Dictionary=records[support_id]
			var distance:float=bed.at.distance_to(support.at)
			if distance<=nearest:
				nearest=distance
				closest=support
				source_id=support_id
		if closest.is_empty():continue
		var end:Vector3=receivers[id].socket
		var support_pose:=Art.pose(closest.at,closest.yaw)
		var tip:=support_pose.origin
		var best:=INF
		for anchor_name in Art.DATA.data.vital_roots.anchors:
			if not anchor_name.begins_with("Tip"):continue
			var point:=support_pose*Art.anchor("vital_roots",anchor_name)
			if point.distance_to(end)<best:
				best=point.distance_to(end)
				tip=point
		var out:=Art.pose(bed.at,bed.yaw).basis.x
		var direction:=(tip-support_pose.origin).slide(Vector3.UP).normalized()
		var exposed:=out.dot((tip-end).normalized())>.18
		var start:=tip-direction*.055+Vector3.DOWN*.025
		var control1:=tip+direction*minf(.48,best*.25)
		var landing:=end if exposed else end+out*.41
		var control2:=landing+out*.46
		var points:Array[Vector3]=[]
		var steps:=maxi(16,ceili(best/.095))
		for i in steps+1:
			var t:=float(i)/steps
			var p:=start.bezier_interpolate(control1,control2,landing,t)
			if not exposed:p.y=lerpf(p.y,-.19,smoothstep(.10,.22,t))
			points.append(HeartRoots._under_soil(p,HeartRoots.soil_radius(stage)))
		if not exposed:
			for part in [Vector3(.42,-.085,.08),Vector3(.34,-.015,.035),Vector3(.27,.020,.01),Vector3(.17,.035,0),Vector3(.075,.039,0),Vector3(0,.043,0)]:
				points.append(HeartRoots._under_soil(Vector3(end.x,part.y,end.z)+out*part.x+out.cross(Vector3.UP)*part.z,HeartRoots.soil_radius(stage)))
		points[-1]=HeartRoots._under_soil(end,HeartRoots.soil_radius(stage))
		var flow:float=receivers[source_id].arrival+receivers[source_id].socket.distance_to(tip)
		var plan={"main":points,"branches":[],"radius":.049,"bark_u":.29,"flow_start":flow}
		var link:=Joint.Joint.fit(HeartRoots.mesh(plan),plan,exposed,.50,true)
		receivers[id].support_arrival=flow+HeartRoots._arc_length(points,points.size()-1)
		var material:=Joint.material(_bark,"bed",receivers[id],bed.at,bed.yaw)
		_append_limb(batch,link,material)

## A short route to the structure supplies the same socket and branch planner used by reclamation.
static func _route(target: Vector2, id: int) -> PackedVector2Array:
	var route := PackedVector2Array()
	var side := target.normalized().orthogonal()
	var steps := maxi(7,ceili(target.length()/0.38))
	for step in steps+1:
		var t := float(step)/steps
		var curve := sin(PI*t)*sin(id*1.73+t*3.1)*minf(0.65,target.length()*0.14)
		route.append(target*t+side*curve)
	route[-1] = target
	return route

static func preview(center: Vector2, beds: Dictionary, slots: Array[int], radius := Irrigation.RADIUS_M) -> ImmediateMesh:
	var rings := ImmediateMesh.new()
	rings.surface_begin(Mesh.PRIMITIVE_LINES)
	_ring(rings,center,radius,72)
	for slot in slots: _ring(rings,beds[slot],0.83,24)
	rings.surface_end()
	return rings

static func _ring(rings: ImmediateMesh, center: Vector2, radius: float, steps: int) -> void:
	for i in steps:
		for j in [i,i+1]:
			var at := center + Vector2.from_angle(j*TAU/steps)*radius
			rings.surface_add_vertex(Vector3(at.x,0.28,at.y))
