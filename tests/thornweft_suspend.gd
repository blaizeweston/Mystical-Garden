extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("thornweft_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: Thornweft exact path, unspent contact rollback, spent front and settled receipts across independent guarded restarts")
	quit()
