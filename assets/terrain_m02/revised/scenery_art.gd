extends RefCounted
## Render-only authored scenery. The terrain generator and its walking/cover
## geometry still own every prop record. Imported resources are loaded once.
const Pose = preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const SURFACE = preload("res://assets/terrain_m02/revised/scenery.gdshader")
const MODELS := {
	"tree_a": preload("res://assets/terrain_m02/revised/models/tree_a.glb"),
	"tree_b": preload("res://assets/terrain_m02/revised/models/tree_b.glb"),
	"tree_c": preload("res://assets/terrain_m02/revised/models/tree_c.glb"),
	"tree_d": preload("res://assets/terrain_m02/revised/models/tree_d.glb"),
	"sapling_a": preload("res://assets/terrain_m02/revised/models/sapling_a.glb"),
	"sapling_b": preload("res://assets/terrain_m02/revised/models/sapling_b.glb"),
	"shrub_c": preload("res://assets/terrain_m02/revised/models/shrub_c.glb"),
	"shrub_d": preload("res://assets/terrain_m02/revised/models/shrub_d.glb"),
	"thicket": preload("res://assets/terrain_m02/revised/models/thicket.glb"),
	"fern_e": preload("res://assets/terrain_m02/revised/models/fern_e.glb"),
	"fern_f": preload("res://assets/terrain_m02/revised/models/fern_f.glb"),
	"rock_a": preload("res://assets/terrain_m02/revised/models/rock_a.glb"),
	"rock_b": preload("res://assets/terrain_m02/revised/models/rock_b.glb"),
	"rock_c": preload("res://assets/terrain_m02/revised/models/rock_c.glb"),
	"log": preload("res://assets/terrain_m02/revised/models/log.glb"),
	"stump": preload("res://assets/terrain_m02/revised/models/stump.glb"),
	"arch": preload("res://assets/terrain_m02/revised/models/arch.glb"),
	"roots": preload("res://assets/terrain_m02/revised/models/roots.glb"),
	"fungus_a": preload("res://assets/terrain_m02/revised/models/fungus_a.glb"),
	"fungus_b": preload("res://assets/terrain_m02/revised/models/fungus_b.glb"),
}
static var assets: Dictionary = {}

var inks: Dictionary = {}
var env_key := ""
var weights := Vector3.RIGHT
var family_weights := {"tree":["tree_a","tree_a","tree_b","tree_c"],"sapling":["sapling_a","sapling_b"],
	"shrub":["shrub_c","shrub_d","thicket"],"fern":["fern_e","fern_f"],"wine_fern":["fern_e","fern_f"],
	"rock":["rock_a","rock_b","rock_c"],"fallen_timber":["log","stump"],"root_arch":["arch","roots"],"fungus":["fungus_a"]}

func asset(id: String) -> Dictionary:
	if not assets.has(id):
		var root: Node3D = MODELS[id].instantiate()
		var body: MeshInstance3D = root.find_children("*","MeshInstance3D",true,false)[0]
		var mesh: Mesh = body.mesh
		assets[id] = {"mesh":mesh,"bounds":mesh.get_aabb(),"material":mesh.surface_get_material(0),"id":id}
		root.free()
	return assets[id]

func choose(prop:Dictionary, kind:String)->String:
	if not family_weights.has(kind):return ""
	var pool:Array=family_weights[kind]
	var family:int=int(prop.get("family",0))
	if kind=="tree":
		if env_key=="garden":pool=["tree_a","tree_b","tree_a","tree_c","tree_d"]
		elif family==1:pool=["tree_d","tree_d","tree_c","tree_b"]
		elif family==2:pool=["tree_c","tree_d","tree_c"]
	if kind=="shrub" and (family==2 or env_key=="garden_exterior"):pool=["thicket","thicket","shrub_d","shrub_c"]
	if kind=="rock" and family==2:pool=["rock_b","rock_b","rock_c","rock_a"]

	var key=str([prop.get("id",""),prop.center,prop.get("variant",0),kind])
	return pool[posmod(hash(key),pool.size())]

func skin(key:String, role:String, exterior:bool, wine:bool=false)->ShaderMaterial:
	var model:Dictionary=asset(key)
	var tag=str([key,role,exterior,wine,weights,env_key])
	if inks.has(tag):return inks[tag]
	var mat=ShaderMaterial.new();mat.shader=SURFACE
	var original:StandardMaterial3D=model.material
	mat.set_shader_parameter("pigment",original.albedo_texture)
	mat.set_shader_parameter("normal_map",original.normal_texture)
	mat.set_shader_parameter("packed_surface",original.roughness_texture)
	var bark:Vector3
	var leaf:Vector3
	if env_key.begins_with("garden"):
		bark=Vector3(.56,.43,.36) if exterior else Vector3(.76,.56,.46)
		leaf=Vector3(.27,.35,.23) if exterior else Vector3(.44,.55,.34)
	else:
		bark=Vector3(.63,.53,.43)*weights.x+Vector3(.43,.53,.51)*weights.y+Vector3(.54,.57,.70)*weights.z
		leaf=Vector3(.39,.49,.34)*weights.x+Vector3(.29,.48,.44)*weights.y+Vector3(.48,.33,.49)*weights.z
	if wine:leaf=Vector3(.67,.19,.34)
	if role=="rock":
		bark=Vector3(.9,.86,.83) if env_key.begins_with("garden") else Vector3(.75,.73,.70)*weights.x+Vector3(.61,.70,.71)*weights.y+Vector3(.76,.80,1.05)*weights.z
	if role in ["fungus","shelf"]:bark=bark.lerp(Vector3(.78,.76,.89),.6);leaf=bark
	mat.set_shader_parameter("bark_color",bark)
	mat.set_shader_parameter("leaf_color",leaf)
	mat.set_shader_parameter("leaf_bias",1. if role in ["fern","wine_fern"] else 0.)
	mat.set_shader_parameter("crown",role=="tree" or role=="sapling")
	mat.set_shader_parameter("stone",role=="rock")
	mat.set_shader_parameter("veil",.83 if role in ["tree","sapling"] else 0.)
	mat.set_shader_parameter("climate",weights)
	mat.set_shader_parameter("woody",role in ["root_arch","fallen_timber"])
	inks[tag]=mat
	return mat

func entry(id:String,role:String,exterior:bool) -> Dictionary:
	var model:Dictionary=asset(id).duplicate()
	model.key="scenery_%s_%s_%s"%[role,id,exterior]
	model.material=skin(id,role,exterior,role=="wine_fern")
	model.authored=true
	model.exterior=exterior
	model.shadow=not exterior and role in ["tree","sapling","rock","fallen_timber","root_arch"]
	return model

func prop_entry(prop:Dictionary, exterior:bool=false) -> Dictionary:
	var id:=choose(prop,prop.kind)
	return {} if id.is_empty() else entry(id,prop.kind,exterior)

func find_attachment(asset:Dictionary)->Vector3:
	var box:AABB=asset.bounds
	var origin=Vector3(box.get_center().x,box.position.y+box.size.y*.57,box.end.z+1.)
	var points:PackedVector3Array=asset.mesh.get_faces()
	var nearest=Vector3.INF
	for i in range(0,points.size(),3):
		var p=Geometry3D.ray_intersects_triangle(origin,Vector3.FORWARD,points[i],points[i+1],points[i+2])
		if p!=null and origin.distance_squared_to(p)<origin.distance_squared_to(nearest):
			nearest=p
	return nearest
## Index only presentation triangles. Queries are used during floor assembly,
## never by actor motion or navigation.
func surface_index(mesh:Mesh)->Dictionary:
	var triangles:=mesh.get_faces()
	var cells:Dictionary={}
	for i in range(0,triangles.size(),3):
		var a:=triangles[i]
		var b:=triangles[i+1]
		var c:=triangles[i+2]
		var lo:=Vector2i(floori(minf(a.x,minf(b.x,c.x))/2.),floori(minf(a.z,minf(b.z,c.z))/2.))
		var hi:=Vector2i(floori(maxf(a.x,maxf(b.x,c.x))/2.),floori(maxf(a.z,maxf(b.z,c.z))/2.))
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var cell:=Vector2i(x,z)
				if not cells.has(cell):cells[cell]=[]
				cells[cell].append(i)
	return {"triangles":triangles,"cells":cells}

func surface_at(index:Dictionary, at:Vector2)->float:
	var origin=Vector3(at.x,20.,at.y)
	var height=-INF
	var tris:PackedVector3Array=index.triangles
	var cell:=Vector2i(floori(at.x/2.),floori(at.y/2.))
	for i in index.cells.get(cell,[]):
		var point=Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,tris[i],tris[i+1],tris[i+2])
		if point!=null:height=maxf(height,point.y)
	return height
