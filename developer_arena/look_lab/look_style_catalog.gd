extends RefCounted
## Discovers lighting and shader styles in developer_arena/look_styles/<author>/
## (*.tres; the resource's script decides which dropdown it joins) and supplies
## the built-in production lighting and "no shader" entries. Bad or duplicate
## files are listed in `issues` and skipped; everything else stays available.
const Lighting=preload("res://developer_arena/look_lab/lighting_style.gd")
const ShaderStyle=preload("res://developer_arena/look_lab/shader_style.gd")
const Stage=preload("res://stage.gd")
const ROOT="res://developer_arena/look_styles/"
const GARDEN:="production:garden"
const WILDS:="production:wilds"
const FROM_SHADER:="shader:bundled"
const NO_SHADER:="production:none"
var lighting:Dictionary={}
var shaders:Dictionary={}
var issues:PackedStringArray=[]
var _builtin:Array=[] # Production lighting, built once (each owns a sky).

func refresh(root_path:String=ROOT)->void:
	lighting.clear();shaders.clear();issues.clear()
	var duplicates:Dictionary={}
	var authors:=ResourceLoader.list_directory(root_path);authors.sort()
	for folder in authors:
		if not folder.ends_with("/"):continue
		var author:=folder.trim_suffix("/")
		var files:=ResourceLoader.list_directory(root_path+folder);files.sort()
		for file in files:
			if not file.ends_with(".tres"):continue
			var style:=ResourceLoader.load(root_path+folder+file,"",ResourceLoader.CACHE_MODE_IGNORE)
			var target:Dictionary=lighting if style is Lighting else shaders if style is ShaderStyle else {}
			var reason:String="not a lighting_style.gd or shader_style.gd resource" if style==null or not (style is Lighting or style is ShaderStyle) else style.issue(author)
			if not reason.is_empty():issues.append("Skipped %s/%s: %s"%[author,file,reason]);continue
			var key:String=style.key()
			var tagged:=("lighting " if style is Lighting else "shader ")+key
			if author=="production" or target.has(key) or duplicates.has(tagged):
				target.erase(key);duplicates[tagged]=true;issues.append("Duplicate %s ID: %s"%["lighting" if style is Lighting else "shader",key]);continue
			target[key]=style

static func _sorted(entries:Dictionary)->Array:
	var keys:=entries.keys();keys.sort()
	return keys.map(func(key):return {"id":key,"label":"%s · %s"%[entries[key].display_name,entries[key].author_namespace]})

## `bundled` is the selected shader's own lighting, offered as an extra entry.
func lighting_choices(bundled:Resource=null)->Array:
	var result:Array=[{"id":GARDEN,"label":"Production · Garden"},{"id":WILDS,"label":"Production · Wilds"}]
	if bundled!=null:result.append({"id":FROM_SHADER,"label":"Shader's lighting · "+bundled.display_name})
	return result+_sorted(lighting)

func shader_choices()->Array:
	return [{"id":NO_SHADER,"label":"None (game materials)"}]+_sorted(shaders)

func lighting_style(id:String,shader:Resource=null)->Lighting:
	if id==FROM_SHADER and shader!=null and shader.lighting!=null:return shader.lighting
	if lighting.has(id):return lighting[id]
	if _builtin.is_empty():_builtin=[production(false),production(true)]
	return _builtin[1 if id==WILDS else 0]

func shader_style(id:String)->ShaderStyle:
	return shaders.get(id,ShaderStyle.new())

## The game's own lighting, from stage.gd: Garden (focus wild=false) or Wilds
## without a climate tint (focus wild=true).
static func production(wild:bool)->Lighting:
	var result:=Lighting.new()
	result.author_namespace="production";result.stable_id="wilds" if wild else "garden"
	result.display_name="Production · Wilds" if wild else "Production · Garden"
	var environment:=Stage.make_environment()
	environment.adjustment_saturation=.88 if wild else .98
	environment.ambient_light_energy=.9 if wild else 1.05
	result.environment=environment
	if wild:
		result.sun_color=Color("#ffe9c6");result.sun_energy=1.35;result.sun_shadow_opacity=.6;result.fill_enabled=true
	return result
