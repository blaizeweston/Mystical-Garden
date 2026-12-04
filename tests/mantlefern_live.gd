extends SceneTree
## Ordinary generated membership, real shared windups, and the actual weapon
## projectile and incoming condition owners. The lane is held open to isolate
## the directional curtain from pre-existing static terrain cover.
const Case=preload("res://tests/support/expedition_case.gd")
const Wicker=preload("res://tests/support/wickerthorn_world_case.gd")
const Roll=preload("res://tests/support/brambleknot_world_case.gd")
const Weapons=preload("res://tests/support/weapon_attack_case.gd")
const Mantle=preload("res://tests/support/mantlefern_case.gd")
const Screen=preload("res://mob_sim/abilities/directional_screen.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Vitals=preload("res://player_vitals.gd")
const Clock=preload("res://combat_clock.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Cooldowns=preload("res://player_cooldowns.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func require(ok:bool,detail:String)->bool:
	print("PASS " if ok else "FAIL Mantlefern: ",detail)
	if not ok:failed=true
	return ok

func run()->void:
	var path:=ProjectSettings.globalize_path("res://.godot/vd/").replace("\\","/").simplify_path().trim_suffix("/")+"/"
	if not OS.get_user_data_dir().replace("\\","/").simplify_path().begins_with(path) or OS.get_environment("MYSTICAL_VALIDATION_FIXTURE")!="mantlefern_live":
		printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/mantle-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_physics_process(false);game.set_process(false)
	Clock.begin_stepped(22000)
	var actor:Dictionary=game.players[1]
	Case.set_membership(game,actor,true);actor[Vitals.STATE]=actor[Vitals.STATE].with_hp(100)
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_all()
	var selected:=Mantle.generate(game)
	if require(selected.size()==2,"ordinary encounter contains marked Mantlefern and real ally"):
		exercise(game,actor,selected[0],selected[1])
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Mantlefern screen, full projectile contact, break, root-only status, codec and trophy")
	quit(1 if failed else 0)

func exercise(game:Node,actor:Dictionary,slot:int,ally:int)->void:
	Mantle.lane(game,slot,ally)
	var scout:Dictionary=game.encounter.scout(slot)
	var friend:Dictionary=game.encounter.scout(ally)
	actor.pos=Vector3(1.0,0,-3.0);Mantle.bow(actor)
	if not require(game.prepare_resumed_enemy_framework() and Wicker.lock(game,slot,"willow_snare"),"shared scripted brain locks the real frond planting"):return
	var plan:Dictionary=scout.attack.duplicate(true);var due:int=scout.windup;var hp:=Vitals.current_hp(actor)
	if not require(plan.mode=="mantle_plant" and scout.get("framework_screen",{}).is_empty(),"warning precedes the active curtain"):return
	Roll.advance(game,due)
	var screen:Dictionary=scout.get("framework_screen",{})
	if not require(not screen.is_empty() and Screen.valid(screen,scout.max_hp) and Vitals.current_hp(actor)==hp,"accepted plant captures an actual damage budget and direction, without damage"):return
	var original:Vector3=scout.pos;var direction:Vector2=screen.direction
	var encoded:=Codec.new().decode(Codec.new().encode(game.encounter.savepoint()))
	game.encounter.restore_savepoint(encoded);game.enemy_framework.invalidate();scout=game.encounter.scout(slot);friend=game.encounter.scout(ally)
	if not require(game.enemy_framework.prepare() and scout.framework_screen==screen,"active screen and damage capacity survive adapter and codec rebuild"):return
	actor.pos=original+Vector3(direction.x,0,direction.y)*1.05
	var locked:=Wicker.lock(game,slot,"mantlefern_grasp")
	if not locked:
		var sim=game.enemy_framework.sim
		print("MANTLE grasp diagnostic: ",{"scout":scout.pos,"player":actor.pos,"screen":scout.get("framework_screen",{}),"native_screen":sim.pool.screens[slot],"ready":scout.ready,"now":Clock.now(),"windup":scout.windup,"attack":scout.get("attack",{}),"native_ready":sim.pool.ready_at[slot],"tick":sim.clock.tick,"native_behavior":sim.pool.behaviour[slot],"native_sight":sim.perception.sees(slot,0),"in_reach":sim.abilities.in_reach(slot,3,0),"attack_ready":sim.rules.attack_ready(slot,3,sim.clock.tick),"host_clear":game.battlefield.clear_line(scout.pos,actor.pos),"native_clear":sim.locomotion.world.line_clear(scout.pos.x,scout.pos.z,actor.pos.x,actor.pos.z,0.0),"pending":sim.abilities._pending.has(slot)})
	if not require(locked,"the planted enemy uses its distinct close-range grasp"):return
	var before:Conditions.State=actor[Conditions.STATE]
	Roll.advance(game,int(scout.windup))
	if not require(Vitals.current_hp(actor)==hp and actor[Conditions.STATE].grace_until_ms()==before.grace_until_ms() and actor[Conditions.STATE].root_active(Clock.now()) and scout.pos==original,"root-only release immobilizes without HP loss, hit grace or uncontrolled motion"):return
	var move_start:Vector3=actor.pos;var timers:Variant=actor[Cooldowns.STATE]
	game.move_player(1,Vector2.RIGHT,.2);game.dodge_player(1,Vector2.RIGHT)
	if not require(actor.pos==move_start and is_same(actor[Cooldowns.STATE],timers),"ordinary walking and dodge are refused without spending a dodge"):return
	if not require(preload("res://spirit_affinity.gd").step(game,1,Vector3.RIGHT,2.0)==move_start,"shared voluntary Spirit/class displacement cannot bypass a real grasp"):return
	var saved_conditions:Conditions.State=Codec.new().decode(Codec.new().encode({"state":actor[Conditions.STATE]})).state
	if not require(saved_conditions.root_until_ms()==actor[Conditions.STATE].root_until_ms(),"root deadline survives the existing suspension codec"):return
	var old_packet:Dictionary=bytes_to_var(Codec.new().encode({"state":before}));old_packet.objects[0].fields.erase("_root_until_ms")
	if not require(Codec.new().decode(var_to_bytes(old_packet)).state.root_until_ms()==0,"older two-deadline conditions decode with no fabricated root"):return
	Roll.advance(game,actor[Conditions.STATE].root_until_ms())
	if not require(not actor[Conditions.STATE].root_active(Clock.now()),"root expires at its original deadline"):return
	# The ray is deliberately off the ordinary body axis. The screen alone
	# intercepts it; the same ally-directed ray is otherwise unobstructed.
	var side:=Vector3(-direction.y,0,direction.x);var forward:=Vector3(direction.x,0,direction.y)
	actor.pos=original+forward*3.0+side*1.0;friend.pos=original-forward*2.0+side*1.0
	actor.facing=-forward;actor.aim_direction=-forward
	var ally_hp:int=game.encounter.hp(ally);var fern_hp:int=game.encounter.hp(slot)
	if not require(Screen.obscures(game,actor.pos,friend.pos,ally) and not Screen.obscures(game,actor.pos,scout.pos,slot),"directional targeted sight is blocked only behind the cover, not to the fern"):return
	var hits:Array=game.weapon_attack_world.swept_contacts(actor.pos,friend.pos,.08,-3,"")
	if not require(not hits.is_empty() and hits[0].id==slot and hits[0].get("screen",false),"wide off-axis curtain enters actual ordered projectile contact before the ally"):return
	var lance_hits:=preload("res://core_lance.gd").ordered_hits(game,actor.pos,friend.pos,.08)
	if not require(not lance_hits.is_empty() and lance_hits[0].target==slot and lance_hits[0].get("screen",false),"the actual swept Storm Core consumer orders the screen before the protected body"):return
	var amount:=minf(.5,float(screen.remaining)/30.0)
	shoot(game,actor,amount)
	var applied:int=fern_hp-game.encounter.hp(slot)
	if not require(applied==preload("res://combat_balance_preview.gd").effect_hp(amount) and game.encounter.hp(ally)==ally_hp and not scout.get("framework_screen",{}).is_empty() and is_equal_approx(float(scout.framework_screen.remaining),float(screen.remaining)-applied),"ordinary projectile stops and applies its full ordinary hit to real fern HP and capacity exactly once"):return
	var current_screen:Dictionary=scout.framework_screen.duplicate(true)
	actor.pos=original+forward*3.0+side*2.0;friend.pos=original-forward*2.0+side*2.0
	shoot(game,actor,.5)
	if not require(game.encounter.hp(ally)<ally_hp and scout.framework_screen==current_screen,"a legitimate flanking projectile goes around the still-planted curtain and hits its ally"):return
	ally_hp=game.encounter.hp(ally)
	# A real Wood splinter aimed at an off-axis ally uses its ordinary
	# response path, with no independent damage receiver at the curtain.
	actor.pos=original+forward*1.2+side*1.3;friend.pos=original-forward*.55+side*1.3
	var wood_event:=preload("res://combat_action_events.gd").begin(game,1,"form",{}, {},["weapon_contact"],Clock.now()+1000)
	fern_hp=game.encounter.hp(slot)
	preload("res://wood_affinity.gd").volley(game,preload("res://affinity_status_source.gd").capture(wood_event),{"fragment_hp":2},actor.pos,-forward,1,Clock.now())
	if not require(game.encounter.hp(slot)==fern_hp-2 and game.encounter.hp(ally)==ally_hp,"a real Wood splinter redirects its normal full HP damage to the fern instead of its protected target"):return
	actor.pos=original+forward*3.0+side*1.0;friend.pos=original-forward*2.0+side*1.0
	var before_break:int=game.encounter.hp(slot)
	shoot(game,actor,float(scout.framework_screen.remaining)/10.0+1.0)
	if not require(game.encounter.hp(slot)<before_break and game.encounter.hp(ally)==ally_hp and scout.get("framework_screen",{}).is_empty() and int(scout.ready)>Clock.now(),"breaking shot stops once, folds the screen immediately and opens actual recovery"):return
	if not require(not Screen.obscures(game,actor.pos,friend.pos,ally),"sight clears when screen breaks"):return
	shoot(game,actor,.5)
	if not require(game.encounter.hp(ally)<ally_hp,"next ray travels through former screen to the ally"):return
	if not require(int(scout.ready)>Clock.now(),"broken fronds impose real recovery before replanting"):return
	actor.pos=scout.pos+side*2.5
	if not require(Wicker.lock(game,slot,"willow_snare"),"the recovered fern chooses a fresh planting direction"):return
	var next_direction:Vector2=scout.attack.framework_release.sector.facing
	if not require(next_direction.dot(direction)<.85,"new warning uses a different approach, not the obsolete curtain"):return
	# Simulate an already accepted displacement on the clear fixture lane.
	# It must not cause a screen to appear at a different point from its tell.
	scout.pos+=side*.55
	Roll.advance(game,int(scout.windup))
	if not require(scout.get("framework_screen",{}).is_empty(),"displaced planting cancels rather than drawing a new unwarned screen"):return
	var token:int=game.encounter.token(slot)
	preload("res://outgoing_hits.gd").hit_world(game,1,slot,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	game.record_enemy_death(slot,scout.pos,scout.pos,token)
	require(game.encounter.hp(slot)==0 and game.encounter_kill_records.filter(func(row):return row.kind==5).size()==1,"original Willow identity yields one retained trophy without duplicate reward")

func shoot(game:Node,actor:Dictionary,amount:float)->void:
	var stats:Dictionary={"damage":amount,"reach":7.0,"targets":4,"pattern":"pierce","knockback":-.35,"freeze_aim":true}
	var queue_id:=Weapons.schedule(game,1,actor.pos,stats,Clock.now(),"bow",300)
	var shot:Dictionary=game.weapon_attacks.inspect(queue_id)
	if not require(queue_id>0 and not shot.is_empty(),"real ordinary ray admitted"):return
	Weapons.advance(game,int(shot.release))
	shot=game.weapon_attacks.inspect(queue_id)
	if not shot.is_empty():Weapons.advance(game,int(shot.due)+1)
	require(game.weapon_attacks.is_empty(),"projectile completes and retires")
