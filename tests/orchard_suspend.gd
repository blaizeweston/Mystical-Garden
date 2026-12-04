extends SceneTree
## Independent guarded processes exercising actual Save & Quit and window close.
const Case=preload("res://tests/support/orchard_case.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	if not Case.isolated("orchard_suspend") or not DirAccess.dir_exists_absolute("user://release-fixtures"):
		printerr("FAIL: isolated Orchard validation root required");quit(1);return
	for phase in ["write","closing","read","reopen"]:
		var output:Array=[]
		var args:=PackedStringArray(["--headless","--path",ProjectSettings.globalize_path("res://"),"--script","res://tests/support/orchard_suspend_process.gd","--quit-after","1800","--",phase])
		var code:=OS.execute(OS.get_executable_path(),args,output,true)
		var log_text:="\n".join(output)
		print(log_text)
		if code!=0 or not ("verified Orchard "+phase in log_text) or "ERROR:" in log_text or "FAIL:" in log_text:
			printerr("FAIL: guarded Orchard restart ",phase);quit(1);return
	print("PASS: moving Root Cage, destroyed tendril, exact committed wave geometry and contact receipts persist across verified rollback and three real guarded restarts")
	quit(0)
