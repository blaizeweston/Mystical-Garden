extends "res://tests/enemy_framework_suspend.gd"
## Guarded resignation of an actual active swept attack, then its brake.
func run()->void:
	var error:=verify_processes("brambleknot_suspend")
	if not error.is_empty():
		printerr(error);quit(1);return
	print("PASS: Brambleknot actual swept roll and contact receipts survive guarded rollback and independent restarts during travel and braking")
	quit()
