extends SceneTree
## Same independent-process save, rollback, resume, and abandonment path,
## with an actual locked botanical cast on an ordinary generated floor.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="enemy_framework_suspend" or not DirAccess.dir_exists_absolute("user://release-fixtures") or not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		printerr("FAIL: isolated validation profile required")
		quit(1)
		return
	for phase in ["write","read","reopen"]:
		var output := []
		var args := PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/suspended_process.gd","--quit-after","1500","--",phase])
		var code := OS.execute(OS.get_executable_path(),args,output,true)
		var log_text := "\n".join(output)
		if code!=0 or not ("verified "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			printerr("FAIL: botanical restart ",phase," ",log_text)
			quit(1)
			return
	print("PASS: botanical cast and its pools saved and resumed across independent ordinary processes")
	quit()
