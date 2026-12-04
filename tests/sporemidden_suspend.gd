extends "res://tests/enemy_framework_suspend.gd"
func run()->void:
	var error:=verify_processes("sporemidden_suspend")
	if not error.is_empty():printerr(error);quit(1);return
	print("PASS: real Stalkling hatch, bounded budget and independent certified child lunge across verified rollback and two guarded restarts")
	quit()
