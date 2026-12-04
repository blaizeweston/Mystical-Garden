extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("wiltshade_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Wiltshade exact planned sites, real copy identities, canceled links and actual surviving swap across verified rollback and two guarded restarts")
	quit()
