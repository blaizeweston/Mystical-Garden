extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("mantlefern_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Mantlefern screen, committed grasp and root deadline survive guarded rollback and two independent restarts without repeating damage or status")
	quit()
