extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("coilpod_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Coilpod separately captured second beat, conditional armor, recovery and genuine closure across independent guarded restarts")
	quit()
