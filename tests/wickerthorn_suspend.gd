extends "res://tests/enemy_framework_suspend.gd"
## A real generated tree, retained spring, guarded rollback and repeated
## independent resume before and after its single accepted landing.
func run()->void:
	var error:=verify_processes("wickerthorn_suspend")
	if not error.is_empty():
		printerr(error);quit(1);return
	print("PASS: Wickerthorn tree identity and locked spring survive guarded rollback and repeated process restart without repeating the opening")
	quit()
