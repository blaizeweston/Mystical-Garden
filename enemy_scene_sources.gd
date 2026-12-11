extends RefCounted
## The six approved imported bodies retain their PackedScene after first use.
## Every actor still receives its own nodes, animation player and mutable material.
static var _scenes: Dictionary[String, PackedScene] = {}
static var _loading: Dictionary[String, bool] = {}


static func prepare(path: String) -> void:
	if not _scenes.has(path) and not _loading.has(path):
		if ResourceLoader.load_threaded_request(path, "PackedScene") == OK:
			_loading[path] = true


static func scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		if _loading.erase(path):
			_scenes[path] = ResourceLoader.load_threaded_get(path) as PackedScene
		else:
			_scenes[path] = load(path) as PackedScene
	return _scenes[path]
