extends RefCounted
## The fitted pocket follows the native sculpt lifecycle, including its fade.
const FITS=preload("res://assets/heart/scar/fits.json")
const CORE=preload("res://assets/heart/scar/heart_pocket.gdshader")
const CREST=preload("res://assets/heart/scar/heart_crest.gdshader")
const TRUNK=preload("res://assets/heart/scar/trunk.gdshader")
const Ambient=preload("res://assets/terrain_m02/garden_ambient.gd")
static var _rows := {}

static func install(index:int,key:String,trunk:MeshInstance3D,seam:MeshInstance3D) -> void:
	var fit:Dictionary=FITS.data[index]
	assert(fit.id==key)
	var path:="res://assets/heart/scar/"+key
	var scene:Node3D=load(path+"/pocket.glb").instantiate()
	var body:MeshInstance3D=scene if scene is MeshInstance3D else scene.find_children("*","MeshInstance3D",true,false)[0]
	seam.mesh=body.mesh
	scene.free()
	var skin:ShaderMaterial=trunk.material_override
	var pigment=skin.get_shader_parameter("pigment")
	var normal_map=skin.get_shader_parameter("normal_map")
	var roughness=skin.get_shader_parameter("roughness_map")
	skin.shader=TRUNK
	skin.set_shader_parameter("pigment",pigment)
	skin.set_shader_parameter("normal_map",normal_map)
	skin.set_shader_parameter("roughness_map",roughness)
	if not _rows.has(index):
		var image:=Image.create_empty(1,fit.rows.size(),false,Image.FORMAT_RGBAF)
		for i in fit.rows.size():
			var c:Array=fit.rows[i]
			image.set_pixel(0,i,Color(c[0],c[1],c[2],c[3]))
		_rows[index]=ImageTexture.create_from_image(image)
	skin.set_shader_parameter("scar_rows",_rows[index])
	skin.set_shader_parameter("scar_height",float(fit.height_m))
	skin.set_shader_parameter("scar_bottom",float(fit.centre_y_m)-float(fit.height_m)*.5)
	skin.set_shader_parameter("core_span",clampf(.69+.44*float(fit.height_m),.8,1.58))
	var core:=ShaderMaterial.new()
	core.shader=CORE
	core.set_shader_parameter("rim",load(path+"/rim.png"))
	core.set_shader_parameter("stage_tone",tone(index))
	core.set_shader_parameter("resting_energy",.145 if index==0 else lerpf(.215,.29,float(index-1)/6.))
	seam.material_override=core

static func tone(index:int)->Vector3:
	var color:=Color("#db3026") if index==0 else Color("#ff401e").lerp(Color("#ffae49"),float(index)/7.)
	return Vector3(color.r,color.g,color.b)

static func configure(index:int,holder:MeshInstance3D,crest:ShaderMaterial,values:Dictionary,moving:bool)->void:
	var strength:float=values.get("heart.intensity",Ambient.CONTROLS["heart.intensity"][0])
	Ambient.configure(crest,"heart",values)
	crest.set_shader_parameter("stage_tone",tone(index))
	crest.set_shader_parameter("intensity",strength*(.35 if index==0 else .64) if moving else 0.)
	var skin:ShaderMaterial=holder.material_override
	var core:ShaderMaterial=holder.get_node("Fissure").material_override
	var hz:float=Ambient.pulse_frequency(values)
	var breath:float=values.get("heart.duration",Ambient.CONTROLS["heart.duration"][0])
	skin.set_shader_parameter("frequency",hz)
	skin.set_shader_parameter("duration",breath)
	skin.set_shader_parameter("flow_speed",values.get("root.speed",Ambient.CONTROLS["root.speed"][0]))
	skin.set_shader_parameter("flow_width",values.get("root.width",Ambient.CONTROLS["root.width"][0]))
	skin.set_shader_parameter("flow_intensity",values.get("root.intensity",Ambient.CONTROLS["root.intensity"][0]) if moving and strength>0. else 0.)
	core.set_shader_parameter("tint",crest.get_shader_parameter("tint"))
