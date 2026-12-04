extends "res://tests/orchard_coop.gd"

func run()->void:
	await execute(4,"orchard_party")
	if not failed:print("PASS: Orchard four-player ",role," synchronized phases, parked rejoin, wall budget and fifth refusal")
	quit(1 if failed else 0)
