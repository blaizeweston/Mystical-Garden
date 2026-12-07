extends RefCounted
## Shader presets: the live shader settings, with the shader and lighting they
## were made under, as small JSON files or text, so settings can be tried,
## kept and passed between people. Files live in developer_arena/look_presets/
## and can be committed; the same text can be copied and pasted directly.
##
## A preset may list only some settings; the rest keep the style file's
## values. Values are checked against the shader's own uniforms when loaded:
## unknown names and wrong types are skipped and reported, never guessed.
## Presets are plain JSON, so pasting one never creates objects or runs code.
const Settings=preload("res://developer_arena/look_lab/shader_settings.gd")
const FORMAT:="mystical-garden-look-preset"
const VERSION:=1
const FOLDER:="res://developer_arena/look_presets/"
const EXTENSION:=".json"

## The settings panel's sections as a preset. `sections` come from
## shader_settings.gd; each one is saved under its key (surface, scene, post…).
static func capture(name:String,shader_id:String,lighting_id:String,sections:Array)->Dictionary:
	var settings:Dictionary={}
	for section in sections:
		var values:Dictionary={}
		for uniform in section.names:
			var value:Variant=section.values[uniform] if section.has("values") else Settings.value_of(section.material,uniform)
			var encoded:Variant=_to_json(value)
			if encoded!=null:values[uniform]=encoded
		settings[section.key]=values
	return {"format":FORMAT,"version":VERSION,"name":name,"shader":shader_id,"lighting":lighting_id,"settings":settings}

static func to_text(preset:Dictionary)->String:
	return JSON.stringify(preset,"\t",false)

## {"preset": Dictionary} for valid preset text, otherwise {"error": String}.
static func parse(text:String)->Dictionary:
	var json:=JSON.new()
	if json.parse(text)!=OK:return {"error":"Not a preset: %s (line %d)."%[json.get_error_message(),json.get_error_line()]}
	var data:Variant=json.data
	if not data is Dictionary or data.get("format")!=FORMAT:return {"error":"Not a Look Lab preset: it needs \"format\": \"%s\"."%FORMAT}
	var version:Variant=data.get("version")
	if not (version is float or version is int) or int(version)<1 or int(version)>VERSION:return {"error":"Unsupported preset version %s; this lab reads version %d."%[str(version),VERSION]}
	if not data.get("shader") is String:return {"error":"The preset does not name a shader."}
	if not data.get("settings",{}) is Dictionary:return {"error":"The preset's settings must be an object."}
	if not data.get("lighting","") is String:return {"error":"The preset's lighting must be text."}
	if not data.get("name","") is String:return {"error":"The preset's name must be text."}
	return {"preset":data}

## Sets each listed value on the matching section's material (or lab setting)
## and returns what was skipped and why.
static func apply(preset:Dictionary,sections:Array)->PackedStringArray:
	var skipped:PackedStringArray=[]
	var by_key:Dictionary={}
	for section in sections:by_key[section.key]=section
	var settings:Dictionary=preset.get("settings",{})
	for key in settings:
		var values:Variant=settings[key]
		if not by_key.has(key) or not values is Dictionary:
			skipped.append("%s (not part of this shader)"%key);continue
		var section:Dictionary=by_key[key]
		for uniform in values:
			if not section.names.has(uniform):
				skipped.append("%s/%s (unknown setting)"%[key,uniform]);continue
			var type:int=TYPE_INT if section.has("values") else uniform_type(section.material.shader,uniform)
			var value:Variant=_from_json(values[uniform],type)
			if value==null:
				skipped.append("%s/%s (expected %s)"%[key,uniform,type_string(type)]);continue
			if section.has("values"):
				section.values[uniform]=value;section.apply.call(value)
			else:
				section.material.set_shader_parameter(uniform,value)
	return skipped

static func uniform_type(shader:Shader,name:String)->int:
	for uniform in shader.get_shader_uniform_list():
		if uniform.name==name:return int(uniform.type)
	return TYPE_NIL

## A file name from a preset name: lower case, letters, digits and underscores.
static func file_name(name:String)->String:
	var cleaned:=RegEx.create_from_string("[^a-z0-9]+").sub(name.strip_edges().to_lower(),"_",true).trim_prefix("_").trim_suffix("_")
	return (cleaned if not cleaned.is_empty() else "preset")+EXTENSION

## Writes the preset into `folder`, replacing a preset of the same name.
## Returns the path, or "" with the reason in `error` ([String]).
static func save(folder:String,preset:Dictionary,error:Array)->String:
	var made:=DirAccess.make_dir_recursive_absolute(folder)
	if made!=OK:error.append("Could not create %s (%s)."%[folder,error_string(made)]);return ""
	var path:=folder.path_join(file_name(str(preset.get("name",""))))
	var file:=FileAccess.open(path,FileAccess.WRITE)
	if file==null:error.append("Could not write %s (%s)."%[path,error_string(FileAccess.get_open_error())]);return ""
	file.store_string(to_text(preset)+"\n");file.close()
	return path

static func read(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {"error":"No preset at "+path}
	var parsed:=parse(FileAccess.get_file_as_string(path))
	if parsed.has("error"):parsed.error=path.get_file()+": "+parsed.error
	return parsed

## Presets in `folder`, sorted by file name: [{path, name, shader}]. Files that
## are not valid presets are listed in `issues`.
static func list(folder:String,issues:PackedStringArray)->Array:
	var result:Array=[]
	if not DirAccess.dir_exists_absolute(folder):return result
	var files:=Array(DirAccess.get_files_at(folder));files.sort()
	for file in files:
		if not str(file).ends_with(EXTENSION):continue
		var path:=folder.path_join(file)
		var parsed:=read(path)
		if parsed.has("error"):issues.append(parsed.error);continue
		var preset:Dictionary=parsed.preset
		result.append({"path":path,"name":str(preset.get("name","")) if not str(preset.get("name","")).is_empty() else str(file).get_basename(),"shader":preset.shader})
	return result

static func _to_json(value:Variant)->Variant:
	match typeof(value):
		TYPE_BOOL,TYPE_INT:return value
		TYPE_FLOAT:return snappedf(value,.00001)
		TYPE_COLOR:return [snappedf(value.r,.00001),snappedf(value.g,.00001),snappedf(value.b,.00001),snappedf(value.a,.00001)]
		TYPE_VECTOR2,TYPE_VECTOR3,TYPE_VECTOR4:
			var parts:Array=[]
			for i in {TYPE_VECTOR2:2,TYPE_VECTOR3:3,TYPE_VECTOR4:4}[typeof(value)]:parts.append(snappedf(value[i],.00001))
			return parts
	return null # Textures and matrices stay in the style file.

static func _numbers(value:Variant,sizes:Array)->Array:
	if not value is Array or value.size() not in sizes:return []
	for part in value:
		if not (part is float or part is int):return []
	return value

static func _from_json(value:Variant,type:int)->Variant:
	match type:
		TYPE_BOOL:return value if value is bool else null
		TYPE_INT:return int(value) if (value is float or value is int) and is_equal_approx(float(value),roundf(float(value))) else null
		TYPE_FLOAT:return float(value) if value is float or value is int else null
		TYPE_COLOR:
			var parts:=_numbers(value,[3,4])
			return null if parts.is_empty() else Color(parts[0],parts[1],parts[2],parts[3] if parts.size()==4 else 1.)
		TYPE_VECTOR2:
			var parts:=_numbers(value,[2])
			return null if parts.is_empty() else Vector2(parts[0],parts[1])
		TYPE_VECTOR3:
			var parts:=_numbers(value,[3])
			return null if parts.is_empty() else Vector3(parts[0],parts[1],parts[2])
		TYPE_VECTOR4:
			var parts:=_numbers(value,[4])
			return null if parts.is_empty() else Vector4(parts[0],parts[1],parts[2],parts[3])
	return null
