extends SceneTree
## Same independent-process save, rollback, resume, and abandonment path,
## with an actual locked botanical cast on an ordinary generated floor.
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var error:=verify_processes("enemy_framework_suspend")
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	print("PASS: botanical cast and its pools saved and resumed across independent ordinary processes")
	quit()

func verify_processes(expected_fixture:String) -> String:
	var fixture:=OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")
	if fixture!=expected_fixture or not DirAccess.dir_exists_absolute("user://release-fixtures") or not OS.get_user_data_dir().replace("\\","/").contains("/.godot/vd/"):
		return "FAIL: isolated validation profile required"
	for phase in ["write","read","reopen"]:
		var output := []
		var args := PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/suspended_process.gd","--quit-after","1500","--",phase])
		var code := OS.execute(OS.get_executable_path(),args,output,true)
		var log_text := "\n".join(output)
		if code!=0 or not ("verified "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			return "FAIL: botanical restart "+phase+" "+log_text
	return ""
