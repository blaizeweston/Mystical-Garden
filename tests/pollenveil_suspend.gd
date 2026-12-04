extends "res://tests/enemy_framework_suspend.gd"
## Active field and then its removal through real guarded suspension.
func run()->void:
	var error:=verify_processes("pollenveil_suspend")
	if not error.is_empty():
		printerr(error);quit(1);return
	print("PASS: Pollenveil strain, token and derived field membership survive guarded rollback and two independent restarts without timers or repeated rewards")
	quit()
