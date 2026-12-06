extends "res://tests/botanical_elites_coop.gd"

func run()->void:
	await execute(4,"botanical_elites_party")
	if not failed:print("PASS: botanical elite four-player ",role," native commitment, model and scaled HP")
	quit(1 if failed else 0)
