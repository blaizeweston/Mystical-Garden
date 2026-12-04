extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("huskwhorl_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Huskwhorl exact drop and grounded follow-up across guarded rollback and two process restarts")
	quit()
