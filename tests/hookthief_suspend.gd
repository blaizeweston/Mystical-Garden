extends "res://tests/enemy_framework_suspend.gd"
## Same real guarded save/rollback/process-restart fixture; the child selects
## the carrying Hookthief commitment instead of Blightbell's delayed pools.

func run() -> void:
	var error:=verify_processes("hookthief_suspend")
	if not error.is_empty():
		printerr(error)
		quit(1)
		return
	print("PASS: carrying Hookthief rake, custody and recovery saved and resumed across ordinary processes")
	quit()
