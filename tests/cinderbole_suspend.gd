extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("cinderbole_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Cinderbole queued HP thresholds and committed radial warning survive guarded rollback and process restart")
	quit()
