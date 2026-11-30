extends Node3D
## Detached examples built by the same sculpt, path, station and particle factories as the Garden.
const Ambient = preload("res://assets/terrain_m02/garden_ambient.gd")
const Heart = preload("res://assets/terrain_m02/terrain_heart_preview.gd")
const Stations = preload("res://assets/terrain_m02/garden_station_art.gd")
const StructureArt=preload("res://assets/structures/structure_art.gd")
const Joint=preload("res://assets/structures/structure_root_art.gd")
const Links = preload("res://garden_infrastructure_view.gd")
const Roots = preload("res://assets/terrain_m02/garden_heart_roots.gd")
const GROUPS := ["heart","root","intake","spray","pollen"]
var controlled: Array[ShaderMaterial] = []
var animated: Array[ShaderMaterial] = []
var heart_preview:Heart
var receiving_beds:Array=[]

func create(group: String, supplied: bool, age: int) -> void:
	if group in ["heart","root"]:
		var heart := Heart.new()
		heart.sculpt_only = true
		add_child(heart)
		heart.show_stage(age,false)
		heart_preview=heart
		controlled.append(heart.ambient_fissure)
		if group=="root":
			var links: Array[Dictionary] = []
			var terrain := {"layout":{"water":[]}}
			for at: Vector2 in [Vector2(7.1,.65),Vector2(6.2,3.35)]:
				var connection:=Joint.approach("bed",at,0.,links.size()+1,terrain,age,links,[],Links._route)
				var plan:Dictionary=connection.plan
				links.append(plan)
				var root := MeshInstance3D.new()
				root.mesh = Joint.mesh("bed",connection)
				var bark := ShaderMaterial.new()
				bark.shader = Links.Bark
				Roots.bark_stage(bark,age)
				bark=Joint.material(bark,"bed",connection,at,0.)
				bark.set_shader_parameter("living",true)
				root.material_override = bark
				controlled.append(bark)
				add_child(root)
				var bed := MeshInstance3D.new()
				bed.position = Vector3(at.x,0,at.y)
				add_child(bed)
				StructureArt.mount(bed,"bed")
				receiving_beds.append([bed,connection])
		return

	var station := MeshInstance3D.new()
	var art := "pollination_bloom" if group=="pollen" else "sprinkler" if group=="spray" else "intake"
	add_child(station)
	StructureArt.mount(station,art)
	var shore := Vector3(.38,.045,.13)
	if group=="intake":
		StructureArt.fit_intake(station,Vector2(shore.x,shore.z))
		var surface := MeshInstance3D.new()
		var pool := CylinderMesh.new()
		pool.top_radius = .84
		pool.bottom_radius = .84
		pool.height = .035
		var water := StandardMaterial3D.new()
		water.albedo_color = Color("#37534c")
		pool.material = water
		surface.mesh = pool
		surface.position = shore + Vector3(.45,-.045,0)
		add_child(surface)
	if group!="pollen" and not supplied: return
	var particles := Ambient.batch(group)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	if group=="intake":Ambient.emitter(tool,group,shore,0.)
	else:Ambient.structure_emitters(tool,group,Transform3D.IDENTITY,StructureArt.DATA.data[art])
	particles.mesh = tool.commit()
	add_child(particles)
	controlled.append(particles.material_override)

## Fit the visible sculpt in camera space; the imported stages have different crowns.
func frame_heart(camera: Camera3D, age: int) -> void:
	var mesh: MeshInstance3D=get_child(0).sculpt_models[age]
	var bounds:=mesh.mesh.get_aabb()
	var canopy := mesh.get_node_or_null("Canopy") as MeshInstance3D
	if canopy != null: bounds=bounds.merge(canopy.get_aabb())
	var points:=PackedVector2Array()
	for i in 8:
		var corner:=camera.to_local(mesh.to_global(bounds.get_endpoint(i)))
		points.append(Vector2(corner.x,corner.y))
	var rect:=Rect2(points[0],Vector2.ZERO)
	for at in points: rect=rect.expand(at)
	var mid:=rect.get_center()
	camera.translate_object_local(Vector3(mid.x,mid.y,0.))
	var size:=camera.get_viewport().get_visible_rect().size
	camera.size=maxf(rect.size.y,rect.size.x*size.y/maxf(1.,size.x))*1.08

func configure(group: String, values: Dictionary, seconds: float) -> void:
	if is_instance_valid(heart_preview):heart_preview.apply_scar_ambient(values,true)
	for pair in receiving_beds:StructureArt.receiver(pair[0],"bed",pair[1],values,true,1.)
	for mat in controlled:
		if is_instance_valid(heart_preview) and mat==heart_preview.ambient_fissure:continue
		Ambient.configure(mat,group,values,seconds)
	seek(seconds)

func seek(seconds: float) -> void:
	if is_instance_valid(heart_preview):
		heart_preview.ambient_fissure.set_shader_parameter("sample_time",seconds)
		heart_preview.sculpt_models[heart_preview.stage].material_override.set_shader_parameter("sample_time",seconds)
	for pair in receiving_beds:
		for body in pair[0].find_children("*","MeshInstance3D",true,false):
			for i in body.mesh.get_surface_count():
				var mat=body.get_active_material(i)
				if mat!=null and mat.next_pass is ShaderMaterial:mat.next_pass.set_shader_parameter("sample_time",seconds)
	for mat in controlled: mat.set_shader_parameter("sample_time",seconds)
	for mat in animated: mat.set_shader_parameter("sample_time",seconds)
