extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("rootwrought_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Rootwrought lethal contact rollback, active shockwave receipts, and retirement across independent guarded restarts")
	quit()
