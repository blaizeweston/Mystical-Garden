extends "res://tests/enemy_framework_suspend.gd"
## The existing guarded suspension process fixture exercises the same
## authoritative receipt boundary for a rectangular advancing front.
func run()->void:
	var error:=verify_processes("mouldmass_suspend")
	if not error.is_empty():
		printerr(error);quit(1);return
	print("PASS: Mouldmass front hit and derived slowing body survive guarded rollback and independent travel/brake restarts")
	quit()
