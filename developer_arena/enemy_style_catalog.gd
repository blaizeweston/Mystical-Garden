extends RefCounted
const Style=preload("res://developer_arena/enemy_style.gd")
const ROOT="res://developer_arena/enemy_styles/"
var entries:Dictionary={}
var issues:PackedStringArray=[]

func refresh(root_path:String=ROOT)->void:
	entries.clear();issues.clear()
	var duplicates:Dictionary={}
	var authors:=ResourceLoader.list_directory(root_path);authors.sort()
	for folder in authors:
		if not folder.ends_with("/"):continue
		var author:=folder.trim_suffix("/")
		var files:=ResourceLoader.list_directory(root_path+folder);files.sort()
		for file in files:
			if not file.ends_with(".tres"):continue
			var path:=root_path+folder+file
			var preset:=ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as Style
			if preset==null or not preset.valid(author):issues.append("Invalid preset: "+author+"/"+file);continue
			var key:=preset.key()
			if entries.has(key) or duplicates.has(key):
				entries.erase(key);duplicates[key]=true;issues.append("Duplicate stable ID: "+key);continue
			entries[key]=preset

func choices(layer:String,enemy:String,action:String)->Array:
	var result:Array=[{"id":"production","label":"Production"},{"id":"off","label":"Off"}]
	for id in entries:
		var preset:Style=entries[id]
		if preset.layer==layer and preset.supports(enemy,action):result.append({"id":id,"label":"%s · %s"%[preset.display_name,preset.author_namespace]})
	return result

func values(id:String)->Dictionary:
	if id=="off":return {"enabled":false}
	if entries.has(id):return entries[id].values()
	return {}
