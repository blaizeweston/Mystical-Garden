extends RefCounted
## Fix only the random draw. Eligibility, rank, ownership, and selection use the expedition ledger.
const Cards = preload("res://affinity_cards.gd")
const Catalog = preload("res://affinity_card_catalog.gd")


static func take(game: Node, peer: int, card_id: String, grade := 0) -> bool:
	var player: Dictionary = game.players[peer]
	var previous := Cards.ledger(player)
	if previous == null:
		previous = Cards.Ledger.new()
	var stats: Dictionary = game.weapon_stats(player)
	var dodge: int = game.DODGE_COOLDOWN_MS
	if card_id not in previous.eligible(stats, dodge):
		return false
	var rarity: String = "" if Catalog.DEFINITIONS[card_id].policy == "unique" else Catalog.RARITIES[grade]
	var option := previous.option_for_grade(card_id, rarity, stats, dodge)
	var floor_number := maxi(0, previous.completed_floor()) + 3
	var revision := previous.count() + 1
	var offer := {"floor":floor_number, "revision":revision, "cards":[option], "rerolls":0}
	var checkpoint := Cards.Ledger.new(previous.copies(), offer, previous.completed_floor())
	var choice := checkpoint.plan_choice(floor_number, revision, "0", revision + 1, 23, 0, stats, dodge)
	if not choice.has("copy"):
		return false
	player[Cards.STATE] = choice.ledger
	return true
