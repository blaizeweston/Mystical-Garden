extends SceneTree

const ExpeditionCase = preload("res://tests/support/expedition_case.gd")

const PlayerVitals = preload("res://player_vitals.gd")
var failed=false
func check(ok: bool,message: String) -> void:
 if not ok: failed=true;printerr("FAIL enemy depth: ",message)
func _initialize() -> void: call_deferred("run")
func run() -> void:
 var game=load("res://world.tscn").instantiate();game.progress.path="res://.godot/enemy-depth-"+str(Time.get_ticks_usec())+".cfg";game.local_character.path=game.progress.path+".character"
 root.add_child(game);game.set_process(false);game.set_physics_process(false)
 var p: Dictionary=game.players[1];ExpeditionCase.set_membership(game, p, true);p.pos=Vector3.ZERO;p[PlayerVitals.STATE] = PlayerVitals.Health.new(10, 10)
 game.battlefield.configure(0,1);preload("res://tests/support/terrain_case.gd").walls(game.battlefield,[]);game.encounter.set_hp(-1, 100);game.tactics.position=Vector3(0,0,1)
 for kind in game.Enemies.combat_all().size():
  var part: int = game.Parts.monster_part(kind)
  var enemy: Dictionary = game.Enemies.get_kind(kind)
  if kind == 10:
   check(part == game.Parts.EMPTY and game.roll_monster_item(kind).is_empty(), "retired Shepherd cannot create a trophy")
   continue
  var item_id: String = game.Items.part_id(part)
  var item: Dictionary = game.Items.get_item(item_id)
  check(game.Parts.DEFINITIONS[part].monster == kind and item_id == ("monster_10" if kind == 24 else "monster_%d" % kind)
   and item.monster_tags == [enemy.id], "stable trophy mapping for " + str(enemy.name))
  check(item.source_name == enemy.name and str(enemy.name) in game.Items.describe(item), "trophy copy names its current enemy")
  check(game.roll_monster_item(kind) == item_id and game.roll_monster_item(kind,game.Enemies.BARK) == item_id,
   "normal and adapted loot roll the real species material: " + str(enemy.name))
 for invalid in [-1,game.Enemies.combat_all().size(),999]:
  check(game.Parts.monster_part(invalid) == game.Parts.EMPTY and game.roll_monster_item(invalid).is_empty()
   and game.roll_kill_trophy(invalid).is_empty(), "invalid source has no fallback trophy")
 var sprout:Dictionary=game.Items.get_item("monster_10")
 check(sprout.name == "Stalkling Sprout" and sprout.source_name == "Stalkling" and sprout.legacy_part == 41
  and game.Parts.index_of("monster:root_shepherd") == sprout.legacy_part and game.Items.clean_counts({"monster_10":3}) == {"monster_10":3},
  "stored trophy stack and component index resolve to today's sprout without losing stock")
 var manifest:Dictionary=game.Character.ContentIDs.manifest()
 var old_profile:Dictionary=game.Character.blank()
 old_profile.monsters[10]=7
 old_profile.monsters[23]=2
 var restored:Dictionary=game.Character.normalize(game.Character.ContentIDs.profile(old_profile,manifest))
 check(manifest.enemies.size()==24 and manifest.enemies[10]=="root_shepherd" and not manifest.enemies.has("stalkling")
  and restored.monsters==old_profile.monsters and restored.monsters.size()==manifest.enemies.size(),
  "historical Shepherd and boss familiarity survive independently of the sprout's trophy slot")
 check(game.Items.get_item("monster_2").name == "Mouldmass Cyst"
  and game.Items.get_item("monster_16").name == "Hookthief Rootlet"
  and game.Items.get_item("monster_17").name == "Cinderbole Emberwood",
  "redesigned enemies display botanical trophies under their existing IDs")
 # New actor mechanics exercise shared combat and drop ownership.
 var web=game.make_scout(14,Vector3(0,0,4),1);web.mode="snare";web.blast=Vector3.ZERO
 preload("res://scout_behavior.gd").release(game, web,game.Enemies.get_kind(14),1000);check(game.enemy_hazards.size()==4,"Widow weaves a line of delayed webs")
 var thief=game.make_scout(16,Vector3.ZERO,1)
 game.wild_item_drops=[{"id":"stolen","owner":1,"stack":{"item":"monster_0","quantity":1},"position":[0,0,0]}]
 game.EnemyBehaviors.tick(game,thief,.1,1000)
 check(thief.windup>1000 and game.wild_item_drops.size()==1,"Thief warns before grabbing the loose trophy")
 preload("res://scout_behavior.gd").release(game, thief,game.Enemies.get_kind(16),int(thief.windup))
 check(game.wild_item_drops.is_empty() and thief.get("stolen",[]).size()==1,"Thief takes the marked trophy after its warning")
 game.EnemyBehaviors.death(game,thief,Vector3(1,0,0))
 check(game.wild_item_drops.size()==1 and game.wild_item_drops[0].owner==1,"stolen trophy recovered with original owner")
 var pall=game.make_scout(15,Vector3.ZERO,1);var dead=game.make_scout(0,Vector3(0,0,1),2);dead.hp=0
 game.encounter.clear_scouts();game.encounter.register_scout(pall);game.encounter.register_scout(dead);pall.mode="chant";game.encounter.set_hp(0, game.encounter.hp(0)-2)
 var hp: int=game.encounter.hp(0);preload("res://scout_behavior.gd").release(game, pall,game.Enemies.get_kind(15),2000);check(game.encounter.hp(0)==hp+2,"Pallbearer consumes a corpse")
 hp=game.encounter.hp(0);preload("res://scout_behavior.gd").release(game, pall,game.Enemies.get_kind(15),3000);check(game.encounter.hp(0)==hp,"one corpse cannot be farmed repeatedly")
 check(load("res://content_validator.gd").validate().is_empty(),"all catalog contracts validate")
 game.queue_free();await process_frame
 if not failed:print("PASS: stable trophy identities, web hazards, corpse consumption and recoverable stolen loot")
 quit(1 if failed else 0)
