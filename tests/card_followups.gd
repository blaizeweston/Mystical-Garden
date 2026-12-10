extends SceneTree
const Case = preload("res://tests/support/affinity_card_case.gd")
const Checkpoint = preload("res://tests/support/checkpoint_card_acquisition.gd")
const Active = preload("res://card_active_actions.gd")
const Fire = preload("res://fire_combat.gd")
const Frost = preload("res://frost_combat.gd")
const Spirit = preload("res://spirit_affinity.gd")
const Wood = preload("res://wood_affinity.gd")
const Thorn = preload("res://thorn_affinity.gd")
const Vitals = preload("res://player_vitals.gd")
const Protection = preload("res://player_protection.gd")
var encounter := Case.new()
var game: Node
var now: int
var checks := 0
var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: ", message)


func learn(family: String, parent: String, child: String) -> void:
	encounter.reset()
	encounter.equip(1, family)
	check(not Checkpoint.take(game,1,child), child + " requires its parent")
	check(Checkpoint.take(game,1,parent) and Checkpoint.take(game,1,child), child + " purchased at a later checkpoint")


func cast(id: String) -> void:
	var player: Dictionary = game.players[1]
	Active.command(game,1,player,Active.request(game,player,id,Vector2.UP,100))


func frost() -> void:
	for crowd_size in [1,2]:
		learn("frost","avalanche","twin_hail")
		for i in crowd_size:
			encounter.scout(Vector3(i+1,0,-2))
		Frost.apply(game,encounter.action(1,"core"),-1,3,now)
		for target in crowd_size:
			var stacks: Array = Frost.clean(game,target,now).get("stacks",[])
			check(stacks.size() == (2 if crowd_size == 1 else 1), "Avalanche counts surviving neighbors before spreading")


func spirit() -> void:
	learn("spirit","mirrorstep","pouncing_shade")
	for landing in [Vector3(0,0,-1.8), Vector3(6,0,0)]:
		var start := Vector3.ZERO
		Spirit.voluntary(game,1,start,landing,now)
		var hints := Spirit.hints(game,now)
		var echoes := Spirit.take_prepared(game,game.players[1],Spirit.ECHOES,now)
		var expected: Vector3 = landing if landing.x == 0 else start
		check(echoes.size()==1 and echoes[0].point==expected, "Mirrorstep selects the release origin from combat sight")
		check(hints.size()==1 and hints[0].from==[expected.x,expected.y,expected.z], "visible echo matches attack origin")


func fire() -> void:
	learn("fire","wildfire","cinder_clutch")
	var fresh := encounter.scout(Vector3(1,0,-2))
	var lit := encounter.scout(Vector3(1.5,0,-2))
	Fire.ignite(game,encounter.action(1,"core"),-1,now)
	Fire.ignite(game,encounter.action(1,"form"),lit,now)
	cast("wildfire")
	check(game.encounter.scout(fresh).rooted_until > now and game.encounter.scout(lit).rooted_until == 0, "only the newly lit target is rooted")
	learn("fire","flashover","backdraft")
	var before := Vector3(0.8,0,-2)
	var side := encounter.scout(before)
	Fire.ignite(game,encounter.action(1,"core"),-1,now)
	cast("flashover")
	check(is_equal_approx(before.distance_to(game.enemy_position(side)),.35), "Common Backdraft pulls the survivor 0.35 m")


func party() -> void:
	learn("wood","splinterburst","coppice_shelter")
	game.players[2].pos = Vector3(1,0,0)
	game.players[3].pos = Vector3(4,0,0)
	Wood.grant(game,encounter.action(1,"core"),1,"core")
	cast("splinterburst")
	check(game.players[1][Protection.STATE].charge_count()==1 and game.players[2][Protection.STATE].charge_count()==1, "Coppice Shelter protects the spender and nearby ally")
	check(game.players[3][Protection.STATE].charge_count()==0 and Wood.capacity(Wood.live_grants(game.players[1],0))==0, "outlying ally excluded and Bark spent")
	learn("thorn","bloodletting","red_nectar")
	for peer in [1,2,3]:
		game.players[peer][Vitals.STATE] = Vitals.Health.new(55,80)
	game.players[2].pos = game.tactics.position
	game.players[3].pos = Vector3(5,0,0)
	Thorn.patch(game,encounter.action(1,"core"),game.tactics.position,1.0,now)
	cast("bloodletting")
	cast("bloodletting")
	check(Vitals.current_hp(game.players[1])==58 and Vitals.current_hp(game.players[2])==58, "Red Nectar heals once at the target on accepted input")
	check(Vitals.current_hp(game.players[3])==55, "Red Nectar excludes distant travelers")


func run() -> void:
	encounter.create(self)
	game = encounter.game
	now = preload("res://combat_clock.gd").now()
	frost()
	spirit()
	fire()
	party()
	game.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: ",checks," checkpoint and combat checks for six card follow-ups")
	quit(int(failures > 0))
