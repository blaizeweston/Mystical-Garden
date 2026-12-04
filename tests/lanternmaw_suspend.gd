extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("lanternmaw_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Lanternmaw concealed bait, shared reveal, independent genuine flora and contact receipt through verified rollback and two guarded restarts")
	quit()
