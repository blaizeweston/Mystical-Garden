extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/sporemidden_world_case.gd")
const Practice=preload("res://tests/support/sporemidden_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="sporemidden_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/spore-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var player:Dictionary=game.players[1]
	Case.set_membership(game,player,true);player[Vitals.STATE]=player[Vitals.STATE].with_hp(100);player[Cond.STATE]=player[Cond.STATE].clear_all()
	var slot:=World.generate(game,player)
	var config:Dictionary=game.Director.config()
	var original:=config.duplicate(true)
	config.trophy_chance=1.0;config.trophy_cap=1.0
	var failure:="normal generated marked Sporemidden missing" if slot<0 else Practice.exercise(game,slot,true)
	config.merge(original,true)
	Clock.end_stepped();game.free()
	if not failure.is_empty():printerr("FAIL: ",failure);quit(1);return
	print("PASS: actual ordinary Sporemidden bounded hatch and independent certified Stalkling lunges, no duplicate reward")
	quit()
