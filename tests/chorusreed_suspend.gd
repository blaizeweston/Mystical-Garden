extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("chorusreed_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Chorusreed exact real relay and independent chain warning across verified rollback and two guarded restarts")
	quit()
