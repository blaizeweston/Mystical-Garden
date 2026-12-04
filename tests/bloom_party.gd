extends "res://tests/bloom_coop.gd"

func run()->void:
	await execute(4,"bloom_party")
	if not failed:print("PASS: Bloom four-player ",role," ordinary phases, synchronized restoration, rejoin and fifth refusal")
	quit(1 if failed else 0)
