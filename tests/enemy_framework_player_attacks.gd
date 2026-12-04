extends SceneTree
## A solo player actually walks into weapon range and delivers the normal
## melee or ranged input against a normally generated marked enemy. The
## fixture controls the terrain and starting build, not enemy decisions,
## player damage, projectile travel, or rewards.
const Case=preload("res://tests/support/expedition_case.gd")
const Terrain=preload("res://tests/support/terrain_case.gd")
const Framework=preload("res://enemy_framework_encounter.gd")
const Composition=preload("res://wilds_composition.gd")
const Elite=preload("res://elite_enemy.gd")
const Clock=preload("res://combat_clock.gd")
const Actions=preload("res://player_weapon_actions.gd")
const Identity=preload("res://network_action_identity.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const THIEF:=16
const ORCHID:=6
const NIGHTBLOOM:=1
const BRAMBLE:=0
var failed:=false

func _initialize() -> void:call_deferred("run")

func check(ok:bool,why:String) -> bool:
	if not ok:
		failed=true
		printerr("FAIL botanical player combat: ",why)
	return ok

func run() -> void:
	var root_path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(root_path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="enemy_framework_player_attacks":
		printerr("FAIL: disposable validation profile required")
		quit(1)
		return
	if not check(Framework.available(),"native framework available"):quit(1);return
	for kind in [THIEF,ORCHID,NIGHTBLOOM,BRAMBLE]:
		var game:Node=load("res://world.tscn").instantiate()
		var base:="user://release-fixtures/botanical-player-"+Crypto.new().generate_random_bytes(8).hex_encode()
		game.progress.path=base+".garden"
		game.local_character.path=base+".character"
		game.guest_character.path=base+".guest"
		game.settings_path=base+".settings"
		root.add_child(game)
		game.set_process(false);game.set_physics_process(false)
		Clock.begin_stepped(10000)
		var actor:Dictionary=game.players[1]
		Case.set_membership(game,actor,true)
		var slot:=generate(game,int(kind))
		if check(slot>=0,"ordinary generator admits stable kit %d"%kind):
			configure(game,actor,slot,int(kind))
			if kind==THIEF or kind==BRAMBLE:melee(game,actor,slot,kind)
			else:ranged(game,actor,slot,kind)
		Clock.end_stepped()
		game.free()
		await process_frame
	if not failed:print("PASS: real solo spear and charged bow movement, input, contact, death and no duplicate damage against generated botanical kits")
	quit(1 if failed else 0)

func generate(game:Node,kind:int) -> int:
	var biome:=0 if kind in [THIEF,BRAMBLE] else 1
	Case.set_world(game,{"destination":biome,"encounter_number":7,"depth":1})
	for seed in range(1,300):
		Case.set_world(game,{"map_seed":seed})
		game.enemy_kind=Elite.choose(biome,7,seed)
		if kind not in Composition.roster(game,game.Director.scout_count(game)):continue
		game.reset_encounter(seed)
		for i in game.encounter.scout_count():
			var scout:Dictionary=game.encounter.scout(i)
			if int(scout.kind)==kind and Framework.marked(scout) and game.encounter.alive(i):return i
	return -1

func configure(game:Node,actor:Dictionary,slot:int,kind:int) -> void:
	game.encounter.despawn(-1)
	for i in game.encounter.scout_count():
		if i!=slot:game.encounter.despawn(i)
	Terrain.walls(game.battlefield,[])
	var scout:Dictionary=game.encounter.scout(slot)
	scout.pos=Vector3.ZERO;scout.engaged=true
	actor.frame=0 if kind in [THIEF,BRAMBLE] else 2
	actor.weapon_kind=1 if kind in [THIEF,BRAMBLE] else 0
	actor.weapon=0;actor.secondary=0;actor.catalyst=0
	actor[Actions.STATE]=Actions.State.new()
	actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace()
	actor.pos=Vector3(0,0,-4.5 if kind in [THIEF,BRAMBLE] else -7.0)
	actor.mouse_aim=true;actor.facing=Vector3.BACK;actor.aim_direction=Vector3.BACK

func tick(game:Node) -> void:
	Clock.step()
	game.tick_enemies(1.0/60.0,Clock.now())
	game.weapon_attacks.advance(game.weapon_attack_world,Clock.now())
	game.Bosses.tick_hazards(game,Clock.now())

func walk_toward(game:Node,actor:Dictionary,point:Vector3) -> void:
	var direction:Vector3=(point-Vector3(actor.pos)).normalized()
	var input:=direction.rotated(Vector3.UP,-atan2(3.3,14.0))
	game.move_player(1,Vector2(input.x,input.z),1.0/60.0)

func aim(actor:Dictionary,point:Vector3) -> Vector2:
	var facing:Vector3=(point-Vector3(actor.pos)).normalized()
	actor.aim_direction=facing;actor.facing=facing
	return Vector2(facing.x,facing.z)

func approach(game:Node,actor:Dictionary,slot:int,distance:float) -> bool:
	var start:Vector3=actor.pos
	for _i in 240:
		var scout:Dictionary=game.encounter.scout(slot)
		if Vector3(actor.pos).distance_to(scout.pos)<=distance:
			return not Vector3(actor.pos).is_equal_approx(start)
		walk_toward(game,actor,scout.pos)
		tick(game)
	return false

func advance_to(game:Node,due:int) -> void:
	while Clock.now()<due:tick(game)

func melee(game:Node,actor:Dictionary,slot:int,kind:int) -> void:
	if not check(approach(game,actor,slot,2.1),"Warden walks into spear reach"):return
	var first_hp:int=game.encounter.hp(slot)
	if not check(first_hp>0,"real initial botanical health"):return
	for strike in 12:
		if not game.encounter.alive(slot):break
		var due:int=actor[Actions.STATE].ready_at_ms()
		advance_to(game,due)
		if not check(game.Life.alive(actor),"Warden remains in the actual fight"):return
		var scout:Dictionary=game.encounter.scout(slot)
		if Vector3(actor.pos).distance_to(scout.pos)>1.7:
			if not check(approach(game,actor,slot,1.7),"keeps actual melee contact range"):return
		aim(actor,scout.pos)
		var before:int=game.encounter.hp(slot)
		if not check(game.weapon_attacks.try_start(game.weapon_attack_world,1,actor.pos,Clock.now()),"ordinary spear input admitted"):return
		if not check(game.weapon_attacks.pending_count()==1,"one accepted spear action"):return
		var shot:Dictionary=game.weapon_attacks.views()[0]
		if not check(shot.stats.has("damage") and shot.form=="spear","correct weapon attack captured"):return
		# Follow the moving enemy until the ordinary release; no direct hit call.
		while Clock.now()<int(shot.release):
			aim(actor,scout.pos)
			tick(game)
		if game.encounter.hp(slot)==before and kind==BRAMBLE:
			# A real committed roll may move outside the captured spear shape.
			# Verify the action did not leak, then approach again after the pass.
			if not check(game.weapon_attacks.is_empty(),"missed spear against moving Brambleknot terminates"):return
			continue
		if not check(game.encounter.hp(slot)<before,"real melee contact decreases marked enemy health"):return
		var after:int=game.encounter.hp(slot)
		game.weapon_attacks.advance(game.weapon_attack_world,Clock.now())
		if not check(game.encounter.hp(slot)==after,"same accepted action cannot hit twice"):return
	check(game.encounter.hp(slot)==0 and game.encounter_kill_records.any(func(row):return row.kind==kind),"melee defeat records original botanical reward identity %d"%kind)

func ranged(game:Node,actor:Dictionary,slot:int,kind:int) -> void:
	if not check(approach(game,actor,slot,4.0),"Ranger walks into bow reach"):return
	var key:=Identity.current_stamp(game,actor)
	for serial in range(1,13):
		if not game.encounter.alive(slot):break
		advance_to(game,actor[Actions.STATE].ready_at_ms())
		if not check(game.Life.alive(actor),"Ranger remains in the actual fight"):return
		var scout:Dictionary=game.encounter.scout(slot)
		if Vector3(actor.pos).distance_to(scout.pos)>4.0:
			if not check(approach(game,actor,slot,4.0),"tracks actual enemy to keep bow range"):return
		var direction:=aim(actor,scout.pos)
		var before:int=game.encounter.hp(slot)
		var start:=Clock.now()
		game.mouse_controls.receive_charge_edge(game,1,direction,"press",key,serial,start)
		if not check(game.weapon_attacks.has_charge(1) and game.weapon_attacks.is_empty(),"real bow draw without early contact"):return
		while Clock.now()<start+600:
			direction=aim(actor,scout.pos)
			game.mouse_controls.receive(game,1,direction,true,Clock.now(),serial)
			tick(game)
		if not check(game.encounter.hp(slot)==before,"draw cannot cause damage before release"):return
		direction=aim(actor,scout.pos)
		game.mouse_controls.receive_charge_edge(game,1,direction,"release",key,serial,Clock.now())
		if not check(game.weapon_attacks.pending_count()==1 and not game.weapon_attacks.has_charge(1),"ordinary charged bow release admitted"):return
		game.mouse_controls.receive_charge_edge(game,1,direction,"release",key,serial,Clock.now())
		if not check(game.weapon_attacks.pending_count()==1,"duplicate reliable release rejected"):return
		var shot:Dictionary=game.weapon_attacks.views()[0]
		if not check(shot.form=="bow" and bool(shot.stats.timed_release),"timed draw resolves the actual bow attack"):return
		advance_to(game,int(shot.release))
		if not check(game.encounter.hp(slot)==before and not game.weapon_attacks.is_empty(),"arrow has actual flight before damage"):return
		advance_to(game,int(shot.release)+1000)
		if not check(game.encounter.hp(slot)<before and game.weapon_attacks.is_empty(),"real ranged projectile hits the marked enemy and terminates"):return
		var after:int=game.encounter.hp(slot)
		game.weapon_attacks.advance(game.weapon_attack_world,Clock.now())
		if not check(game.encounter.hp(slot)==after,"terminated projectile cannot hit twice"):return
	check(game.encounter.hp(slot)==0 and game.encounter_kill_records.any(func(row):return row.kind==kind),"ranged defeat records original botanical reward identity %d"%kind)
