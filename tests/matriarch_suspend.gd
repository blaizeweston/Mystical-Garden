extends SceneTree
const Common=preload("res://tests/support/orchard_case.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	if not Common.isolated("matriarch_suspend") or not DirAccess.dir_exists_absolute("user://release-fixtures"):printerr("FAIL: isolated nursery validation root required");quit(1);return
	for phase in ["write","read"]:
		var output:Array=[]
		var args:=PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/matriarch_suspend_process.gd","--quit-after","1800","--",phase])
		var code:=OS.execute(OS.get_executable_path(),args,output,true)
		var log_text:="\n".join(output);print(log_text)
		if code!=0 or not ("verified Matriarch "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			printerr("FAIL: guarded nursery restart ",phase);quit(1);return
	print("PASS: Matriarch guarded rollback, active and pending row durability across actual restart")
	quit(0)
