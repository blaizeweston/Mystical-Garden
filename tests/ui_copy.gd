extends "res://tests/garden_layout_persistence.gd"
const UIFixture = preload("res://tests/support/gameplay_ui_case.gd")

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")
func run() -> void:
 var upgrades = preload("res://affinity_card_catalog.gd")
 var classes = preload("res://class_catalog.gd")
 var heart = preload("res://heart_catalog.gd")
 for id: String in upgrades.DEFINITIONS:
  var entry: Dictionary=upgrades.DEFINITIONS[id]
  for phrase in ["weighted", "committed contact", "bounded echo", "a living technique shaped", "draw a stronger expression", "refine the living form"]:
   check(not str(entry.description).to_lower().contains(phrase), "upgrade copy avoids implementation wording " + id)
  check(not str(entry.description).to_lower().contains("provisional") and not str(entry.detail).to_lower().contains("provisional"),
   "upgrade descriptions and details exclude provisional tuning milestones "+id)
 check(classes.effect_text({"windup_damage": 1}).contains("during enemy wind-up"), "wind-up damage identifies the enemy's attack phase")
 var pollination: String=heart.get_node("pollination_bloom").description
 check(pollination.contains("Seed harvests within 3 m") and pollination.contains("3 seeds instead of 2"), "Pollination Bloom states its localized seed harvest benefit")
 var game := await world()
 if game==null: quit(1); return
 var player: Dictionary = game.players[1]
 player.pos = game.Stage.HEART
 check(game.heart_awakened() and game.stage.altar_position().is_finite(), "the fixture has an established Heart and Altar")
 game.progress.heart.unlock_direct("clearing_1")
 game._process(.5)
 var cue: Control = UIFixture.control(game,"interaction_cue")
 var main: HBoxContainer = cue._actions[0]
 var shortcut: HBoxContainer = cue._actions[1]
 var interact := preload("res://app_settings.gd").hint("interact")
 check(cue.visible and cue._title.text=="Heart" and main.get_child(0).text==interact and main.get_child(1).text=="Open"
  and shortcut.is_visible_in_tree() and shortcut.get_child(0).text=="B" and shortcut.get_child(1).text=="Develop",
  "the local Heart cue names the interaction and the available development shortcut")
 player.pos = game.stage.altar_position()
 game._process(.5)
 check(cue.visible and cue._title.text=="Altar" and main.get_child(0).text==interact and main.get_child(1).text=="Use"
  and not shortcut.is_visible_in_tree(), "the local Altar cue offers one short action without a service list")
 ExpeditionCase.set_world(game, {"encounter_number": 3})
 game.encounter.set_hp(-1, 0)
 game.encounter.clear_scouts()
 ExpeditionCase.set_membership(game, player, true)
 player.pos = Vector3(0,0,-9)
 var tree=game.Classes.connected_tree(0)
 player.character[tree.profile_key]=tree.state(["vanguard"])
 # The host-created envelope retains one earned choice and the exact card prose.
 var offers: Array = game.checkpoint_card_data(player)
 check(offers.size()==1 and offers[0].get("affinity_offer",false),"checkpoint displays the modern offer envelope")
 if not offers.is_empty():
  var cards: Array=offers[0].get("choices",[])
  check(cards.size()==3,"checkpoint displays three eligible card identities")
  for card: Dictionary in cards:
   check(not str(card.description).contains("weighted"), "card text excludes weighting terminology")
   check(not str(card.description).ends_with("\n\n"), "empty descriptions leave no trailing paragraph")
   check(not str(card.scope).is_empty() and int(card.cost)==0,"card scope and free choice are explicit")
 game.queue_free()
 await process_frame
 if not failed:
  print("PASS: concise interaction prompts, upgrade copy, wind-up labels and current Pollination Bloom description")
 quit(1 if failed else 0)
