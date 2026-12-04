extends "res://tests/matriarch_coop.gd"
func run()->void:
	await execute(4,"matriarch_party")
	if not failed:print("PASS: Matriarch four-player ",role," scaled brood, collision, rejoin and fifth refusal")
	quit(1 if failed else 0)
