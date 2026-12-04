extends "res://tests/enemy_framework_suspend.gd"
## Three independent guarded processes: preserve an accepted first launch
## and next-beat authority, then preserve the second consumed sequence.
func run()->void:
	var error:=verify_processes("nightbloom_suspend")
	if not error.is_empty():
		printerr(error);quit(1);return
	print("PASS: Nightbloom pair phase, actual mana and both delayed impacts survive guarded rollback and independent restarts")
	quit()
