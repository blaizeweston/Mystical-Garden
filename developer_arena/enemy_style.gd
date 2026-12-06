extends Resource
## Self-contained editor-authored descriptor. Add one .tres under your own
## enemy_styles/<author>/ directory; no registry mutation is necessary.
@export var author_namespace: String = ""
@export var stable_id: String = ""
@export var display_name: String = ""
@export_enum("shader", "particle") var layer: String = "shader"
@export var enemy_ids: PackedStringArray = []
@export var actions: PackedStringArray = []
@export var tint: Color = Color.WHITE
@export_range(0.,2.) var energy: float = 1.
@export_range(.25,2.) var width: float = 1.
@export var ribbon_shader: Shader
@export var halo_shader: Shader
@export_range(0.,2.) var density: float = 1.
@export_range(.25,3.) var size: float = 1.
@export_range(.1,3.) var speed: float = 1.
@export var mote_mesh: Mesh
@export var mote_material: Material

func key()->String:return author_namespace+":"+stable_id

func valid(folder_name:String)->bool:
	var allowed:=RegEx.create_from_string("^[a-z0-9][a-z0-9_-]{0,47}$")
	for channel in [tint.r,tint.g,tint.b,tint.a]:
		if not is_finite(float(channel)) or float(channel)<0. or float(channel)>1.:return false
	for shader in [ribbon_shader,halo_shader]:
		if shader!=null and shader.get_mode()!=Shader.MODE_SPATIAL:return false
	if mote_mesh!=null and mote_mesh.get_surface_count()==0:return false
	if mote_material!=null and not (mote_material is BaseMaterial3D or (mote_material is ShaderMaterial and mote_material.shader!=null and mote_material.shader.get_mode()==Shader.MODE_SPATIAL)):return false
	return author_namespace==folder_name and allowed.search(author_namespace)!=null and allowed.search(stable_id)!=null and not display_name.strip_edges().is_empty() and display_name.length()<=80 and layer in ["shader","particle"] and is_finite(energy) and energy>=0. and energy<=2. and is_finite(width) and width>=.25 and width<=2. and is_finite(density) and density>=0. and density<=2. and is_finite(size) and size>=.25 and size<=3. and is_finite(speed) and speed>=.1 and speed<=3.

func supports(enemy:String,action:String)->bool:
	return (enemy_ids.is_empty() or enemy in enemy_ids) and (actions.is_empty() or action in actions)

func values()->Dictionary:
	if layer=="shader":
		var data:={"tint":tint,"energy":energy,"width":width}
		if ribbon_shader!=null:data.ribbon_shader=ribbon_shader
		if halo_shader!=null:data.halo_shader=halo_shader
		return data
	var data:={"tint":tint,"density":density,"size":size,"speed":speed}
	if mote_mesh!=null:data.mesh=mote_mesh
	if mote_material!=null:data.material=mote_material
	return data
