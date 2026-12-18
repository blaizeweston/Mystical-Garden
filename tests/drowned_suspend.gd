extends SceneTree
const Common=preload("res://tests/support/orchard_case.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	if not Common.isolated("drowned_suspend") or not DirAccess.dir_exists_absolute("user://release-fixtures"):printerr("FAIL: isolated basin validation root required");quit(1);return
	for phase in ["write_surge","resume_surge","resume_seep","resume_collapse","resume_ebb"]:
		var output:Array=[]
		var args:=PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/drowned_suspend_process.gd","--quit-after","1800","--",phase])
		var code:=OS.execute(OS.get_executable_path(),args,output,true)
		var log_text:="\n".join(output);print(log_text)
		if code!=0 or not ("verified Drowned "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			printerr("FAIL: guarded Drowned restart ",phase);quit(1);return
	print("PASS: Drowned guarded receipt rollback, active surge, Seeping Ground, pending collapse and active undertow across four actual restarts")
	quit(0)
