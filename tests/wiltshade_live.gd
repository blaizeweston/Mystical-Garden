extends SceneTree
const Case=preload("res://tests/support/expedition_case.gd")
const World=preload("res://tests/support/wiltshade_world_case.gd")
const Practice=preload("res://tests/support/wiltshade_case.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Wiltshade: ",detail)
	if not ok:failed=true
	return ok
func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="wiltshade_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/wilt-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(26000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100);actor[Cond.STATE]=actor[Cond.STATE].clear_all()
	var slot:=World.generate(game,actor)
	if require(slot>=0,"normal generated marked Wiltshade with clear sites and links"):
		var reason:=Practice.exercise(game,slot)
		require(reason.is_empty(),"actual ordinary spell, damageable copies, canceled links, actual swap, one original reward: "+reason)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Wiltshade complete real manifestation, link and swap kit")
	quit(1 if failed else 0)
