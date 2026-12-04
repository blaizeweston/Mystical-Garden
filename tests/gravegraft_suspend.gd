extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("gravegraft_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: confirmed defeat and exact health-funded reanimation, fresh restored identity and no duplicated reward across verified rollback and two guarded restarts")
	quit()
