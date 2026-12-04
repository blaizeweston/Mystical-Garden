extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("seamroot_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Seamroot certified first mark, exact landing and success-gated separately warned follow-up across guarded restart")
	quit()
