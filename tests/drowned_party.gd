extends "res://tests/drowned_coop.gd"
func run()->void:
	await execute(4,"drowned_party")
	if not failed:print("PASS: Drowned independent four-seat party ",role," plus fifth refusal")
	quit(1 if failed else 0)
