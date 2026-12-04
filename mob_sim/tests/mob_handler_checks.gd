extends SceneTree
## Checks the ability handlers in the training simulation: the registry, corpse tethers, shepherd orders,
## anchored tolls, hatching, approach steps, learned landings, the choir's second beat and lantern anchors.

const Battlefield = preload("res://battlefield.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Contract = preload("res://mob_sim/mob_contract.gd")
const Events = preload("res://mob_sim/mob_events.gd")
const Loader = preload("res://mob_sim/definitions/definition_loader.gd")
const NavWorld = preload("res://mob_sim/mob_nav_world.gd")
const Pool = preload("res://mob_sim/mob_pool.gd")
const Registry = preload("res://mob_sim/abilities/handler_registry.gd")
const Sim = preload("res://mob_sim/mob_sim.gd")
const Species=preload("res://mob_sim/mob_species.gd")

const BASIC := 0
const SIGNATURE := 1
const COUNTER := 2
const SPECIAL := 3

var failures := 0
var checks := 0


func _initialize() -> void:
	if not NavWorld.ensure_loaded():
		print("FAIL native extension did not load")
		quit(2)
		return
	test_registry()
	test_corpse_tether()
	test_reanimation()
	test_shepherd()
	test_echo_toll()
	test_hatch()
	test_stalkling()
	test_side_approach()
	test_cover_first()
	test_side_sting()
	test_second_beat()
	test_lantern()
	test_lanternmaw_exposed()
	test_seamroot_emergence_arc()
	test_seamroot_followup_seek()
	test_coilpod_lashes()
	test_thornweft_runner_sections()
	test_chorusreed_direct_pulse()
	test_huskwhorl_drop_and_ring()
	test_elite_kit()
	test_trail_charge()
	test_nightbloom_lob()
	test_sequence_legality()
	test_bramble_roll()
	test_mouldmass()
	test_wicker_opening()
	test_mantlefern_screen()
	test_sustained_pollen()
	test_rootwrought_center()
	test_cinderbole_sweep()
	test_cinderbole_pressure()
	test_wiltshade_spell()
	print("PASSED: %d checks, %d failures" % [checks, failures] if failures == 0 else "FAILED: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func check(condition: bool, label: String) -> void:
	checks += 1
	if condition:
		print("PASS ", label)
	else:
		failures += 1
		print("FAIL ", label)


func make_sim(slots := 8) -> Sim:
	var field = Battlefield.new()
	field.configure(0, 1)
	preload("res://tests/support/terrain_case.gd").walls(field, [])
	var sim := Sim.new(slots)
	sim.configure(field)
	return sim


func add_mob(sim: Sim, label: String, at: Vector2, hp := 60.0, strain:=-2) -> int:
	var request := Pool.Spawn.new()
	request.species = sim.species.ids.find(label)
	request.at = at
	request.hp = hp
	request.damage = 2.0
	request.support_strain=strain
	return sim.spawn(request)


## Places player 0 and makes the given mobs know and see it.
func place_player(sim: Sim, at: Vector2, watchers: Array) -> void:
	sim.party.set_player(0, at, Vector2.ZERO, 100.0, 100.0)
	for slot in watchers:
		var row: int = int(slot) * sim.contract.players
		sim.perception.seen_tick[row] = sim.clock.tick
		sim.perception.visible[row] = 1
		sim.perception.seen_x[row] = at.x
		sim.perception.seen_z[row] = at.y
	sim.perception.refresh_allies(PackedInt32Array(watchers), sim.clock.tick)


## Advances only the clock and the abilities layer until the mob's wind-up releases.
func release(sim: Sim, slot: int) -> void:
	for step in 400:
		if sim.pool.windup_until[slot] <= 0:
			return
		sim.clock.advance()
		sim.abilities.tick_windups(sim.clock.tick)


func advance(sim: Sim, ticks: int) -> void:
	for step in ticks:
		sim.clock.advance()
		sim.abilities.tick_windups(sim.clock.tick)


func test_registry() -> void:
	var listed := PackedStringArray(Loader.HANDLERS)
	var registered := PackedStringArray(Registry.SCRIPTS.keys())
	listed.sort()
	registered.sort()
	check(listed == registered, "every handler the data names has a registered class, and no other")


func test_bramble_roll()->void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var bramble:=add_mob(sim,"rootbound",Vector2.ZERO)
	place_player(sim,Vector2(2,0),[bramble])
	var cursor:=sim.events.head
	if not sim.abilities.begin(bramble,BASIC,0,sim.clock.tick):check(false,"Brambleknot actual roll starts");return
	var captured=sim.abilities._pending[bramble]
	check(captured.landing.is_equal_approx(Vector2(3.6,0)),"wind-up locks travel beyond the initial target")
	place_player(sim,Vector2(2,1.5),[bramble])
	sim.party.set_player(1,Vector2(1.5,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,Vector2(3,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,Vector2(3.0,1.4),Vector2.ZERO,100.0,100.0)
	release(sim,bramble)
	check(sim.pool.motion_active[bramble]!=0 and sim.abilities._motion_position(bramble).is_zero_approx(),"release begins at origin with no instantaneous movement")
	check(sim.events.read_since(cursor).all(func(e):return e.kind!=Events.Kind.HIT),"wind-up and launch cause no whole-lane hit")
	advance(sim,10)
	var first:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(first.size()==1 and first[0].a==1 and sim.abilities._motion_position(bramble).is_equal_approx(Vector2(1,0)),"first swept segment hits only a real intersecting life")
	# The same already-hit player catches up to the roll, but is not hit twice.
	sim.party.set_player(1,Vector2(3.1,0),Vector2.ZERO,100.0,100.0)
	advance(sim,26)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits[0].a==1 and hits[1].a==2 and hits[1].tick>hits[0].tick,"two distinct intersecting lives hit exactly once, aimed and outside lives evade")
	check(sim.abilities._motion_position(bramble).is_equal_approx(Vector2(3.6,0)) and sim.abilities._motions[bramble].state.brake_left>0,"fixed heading overshoots into real braking")
	var point:=sim.abilities._motion_position(bramble)
	check(not sim.rules.attack_ready(bramble,BASIC,sim.clock.tick),"brake cannot start another cast")
	advance(sim,60)
	check(sim.abilities._motion_position(bramble)==point and sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==2,"braking is stationary with no lingering hit")
	advance(sim,60)
	check(sim.pool.motion_active[bramble]==0 and not sim.abilities._motions.has(bramble),"brake expires and retires the commitment")
	var field=Battlefield.new();field.configure(0,1)
	preload("res://tests/support/terrain_case.gd").walls(field,[Rect2(2,-1.5,.5,3)])
	var blocked:=Sim.new(2);blocked.configure(field);blocked.abilities.resolve_hits=true
	var stop:=add_mob(blocked,"rootbound",Vector2.ZERO)
	place_player(blocked,Vector2(1.1,0),[stop])
	if not blocked.abilities.begin(stop,BASIC,0,blocked.clock.tick):check(false,"native clipped roll starts");return
	var end:Vector2=blocked.abilities._pending[stop].landing
	check(end.x<2.0 and end.x>=.25,"wall clips the committed warning before the obstacle")
	blocked.party.set_player(1,Vector2(3,0),Vector2.ZERO,100.0,100.0)
	cursor=blocked.events.head
	release(blocked,stop);advance(blocked,40)
	check(blocked.abilities._motion_position(stop).distance_to(end)<.02 and blocked.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT and e.a==1).is_empty(),"native continuous movement stops at the wall and cannot hit through it")
	var interrupted:=make_sim();interrupted.abilities.resolve_hits=true
	var controlled:=add_mob(interrupted,"rootbound",Vector2.ZERO)
	place_player(interrupted,Vector2(2.5,0),[controlled])
	if not interrupted.abilities.begin(controlled,BASIC,0,interrupted.clock.tick):check(false,"root interruption setup starts");return
	release(interrupted,controlled);advance(interrupted,5)
	point=interrupted.abilities._motion_position(controlled)
	interrupted.apply_status(controlled,Sim.Status.ROOT,30)
	cursor=interrupted.events.head
	advance(interrupted,40)
	check(interrupted.abilities._motion_position(controlled)==point and interrupted.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"a real root stops the roll at its actual position without phantom contact")


func test_mouldmass()->void:
	const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var request:=Pool.Spawn.new()
	request.species=sim.species.ids.find("gallhorn")
	request.hp=60;request.damage=2;request.dormant=1
	var mould:=sim.spawn(request)
	var neighbour:=add_mob(sim,"rootbound",Vector2(.25,0))
	for _i in 12:sim.tick()
	check(sim.pool.dormancy[mould]==1 and sim.abilities._motion_position(mould).is_zero_approx() and not sim.rules.attack_ready(mould,BASIC,sim.clock.tick),"dormant Mouldmass holds even with crowd separation and without an attack or player")
	sim.damage_mob(neighbour,sim.pool.hp[neighbour])
	sim.damage_mob(mould,1.0)
	sim.clock.advance();sim.abilities.refresh_support(sim.clock.tick)
	var due:=sim.pool.wake_until[mould]
	check(sim.pool.dormancy[mould]==2 and due>sim.clock.tick,"an admitted real hit begins the actual bounded wake phase")
	while sim.clock.tick<due:
		sim.clock.advance();sim.abilities.refresh_support(sim.clock.tick)
		if sim.clock.tick<due:
			sim.executors.run(sim.clock.tick);sim.locomotion.step(sim.clock.tick)
	check(sim.pool.dormancy[mould]==0 and sim.abilities._motion_position(mould).is_zero_approx(),"waking finishes without movement and leaves the normal ability ready")
	place_player(sim,Vector2(2,0),[mould])
	var cursor:=sim.events.head
	if not sim.abilities.begin(mould,BASIC,0,sim.clock.tick):check(false,"Mouldmass actual rush starts");return
	var captured=sim.abilities._pending[mould]
	check(captured.landing.is_equal_approx(Vector2(4,0)),"Mouldmass commits a fixed four-metre path")
	check(captured.data.locked and captured.areas.size()==1 and captured.hits(Vector2(-.5,1.5),sim.locomotion.world) and not captured.hits(Vector2(-.52,0),sim.locomotion.world) and not captured.hits(Vector2(2,1.61),sim.locomotion.world),"locked preview uses one exact rectangular contact area, not a capsule or endpoint explosion")
	place_player(sim,Vector2(2,2.2),[mould])
	sim.party.set_player(1,Vector2(2.2,0),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(1,2.2),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(3,2.2),Vector2.ZERO,100,100)
	release(sim,mould)
	check(Motion.trail_geometry(sim.abilities._motions[mould].state).is_empty() and sim.events.read_since(cursor).all(func(e):return e.kind!=Events.Kind.HIT),"launch at origin does not claim the whole route or fabricate the trailing body")
	advance(sim,35)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==1 and hits[0].a==1 and sim.abilities._motion_position(mould).x>2.5,"only the real advancing edge reaches the standing recipient")
	sim.party.set_player(2,Vector2(1,0),Vector2.ZERO,100,100)
	sim.abilities.refresh_support(sim.clock.tick)
	check(is_equal_approx(sim.party.field_slow(2),.6) and sim.party.field_slow(0)==1.0,"a late entrant overlaps the stretched trailing body and is slowed without front contact")
	advance(sim,19)
	sim.abilities.refresh_support(sim.clock.tick)
	var motion:Dictionary=sim.abilities._motions[mould].state
	check(sim.abilities._motion_position(mould).is_equal_approx(Vector2(4,0)) and motion.brake_left>=0 and is_equal_approx(sim.party.field_slow(2),.6),"front settles first while the body remains behind")
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==1,"late entry into trailing region never replays damage")
	advance(sim,int(motion.brake_ticks/2.0))
	sim.abilities.refresh_support(sim.clock.tick)
	check(sim.party.field_slow(2)==1.0 and not Motion.trail_geometry(sim.abilities._motions[mould].state).is_empty(),"regrouping retracts the rear and releases a former overlapping participant")
	sim.locomotion.snap(mould,Vector2(4,2))
	sim.party.set_player(2,Vector2(3,0),Vector2.ZERO,100,100)
	sim.abilities.refresh_support(sim.clock.tick)
	check(sim.party.field_slow(2)==1.0,"external displacement cannot create or retain a false slow across the gap")
	advance(sim,1)
	check(sim.abilities._motions[mould].state.trail_cancelled and Motion.trail_geometry(sim.abilities._motions[mould].state).is_empty(),"displaced body cancels the trailing geometry during recovery")
	advance(sim,int(motion.brake_ticks))
	check(not sim.abilities._motions.has(mould) and sim.pool.motion_active[mould]==0,"regrouping retires exactly once")


func test_wicker_opening()->void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var request:=Pool.Spawn.new()
	request.species=sim.species.ids.find("thornmaw");request.hp=60;request.damage=2;request.opening=true
	var wicker:=sim.spawn(request)
	var neighbour:=add_mob(sim,"rootbound",Vector2(.3,0))
	for _i in 12:sim.tick()
	check(sim.pool.opening_pending[wicker]==1 and sim.abilities._motion_position(wicker).is_zero_approx() and not sim.rules.attack_ready(wicker,BASIC,sim.clock.tick),"stationary opener holds its actual anchor despite another actor and forbids ground attacks")
	sim.damage_mob(neighbour,sim.pool.hp[neighbour])
	place_player(sim,Vector2(2.5,0),[wicker])
	var special:=SPECIAL
	if not sim.abilities.begin(wicker,special,0,sim.clock.tick):check(false,"Wickerthorn real opening launch can start");return
	var captured=sim.abilities._pending[wicker]
	check(captured.landing.is_equal_approx(Vector2(2.5,0)) and sim.abilities._motion_position(wicker).is_zero_approx(),"opening locks the ground landing without early displacement")
	var cursor:=sim.events.head
	place_player(sim,Vector2(2.5,1.5),[wicker])
	sim.party.set_player(1,Vector2(2.5,.35),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(2.1,0),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(1,0),Vector2.ZERO,100,100)
	release(sim,wicker)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(sim.abilities._motion_position(wicker).is_equal_approx(Vector2(2.5,0)) and sim.pool.opening_pending[wicker]==0 and hits.size()==2 and hits.all(func(e):return e.a in [1,2]),"accepted opening lands once, hits only actual landing occupants and consumes its one-shot state")
	advance(sim,120)
	check(not sim.rules.attack_ready(wicker,special,sim.clock.tick) and sim.rules.attack_ready(wicker,BASIC,sim.clock.tick),"the detached body can never repeat the perch spring and now admits ground stabs")
	place_player(sim,Vector2(3.5,0),[wicker])
	check(sim.abilities.begin(wicker,BASIC,0,sim.clock.tick),"ground stab locks as an independent action")
	# An actual displacement before a committed launch cannot manufacture a
	# different origin or deal damage at its now-invalid distant mark.
	var second_request:=Pool.Spawn.new();second_request.species=request.species;second_request.at=Vector2(0,5);second_request.hp=60;second_request.damage=2;second_request.opening=true
	var other:=sim.spawn(second_request)
	place_player(sim,Vector2(2,5),[other])
	if not sim.abilities.begin(other,special,0,sim.clock.tick):check(false,"second opener starts");return
	sim.locomotion.snap(other,Vector2(0,6))
	cursor=sim.events.head
	release(sim,other)
	check(sim.pool.opening_pending[other]==0 and sim.abilities._motion_position(other).is_equal_approx(Vector2(0,6)) and sim.events.read_since(cursor).all(func(e):return e.kind!=Events.Kind.HIT or e.slot!=other),"displaced opener cancels without a new hit or snapping back to a tree")


func test_mantlefern_screen()->void:
	const Screen=preload("res://mob_sim/abilities/directional_screen.gd")
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var fern:=add_mob(sim,"willow",Vector2.ZERO)
	var special:=3
	place_player(sim,Vector2(3,0),[fern])
	var cursor:=sim.events.head
	check(not sim.rules.attack_ready(fern,special,sim.clock.tick) and sim.abilities.begin(fern,BASIC,0,sim.clock.tick),"native fern can plant, but cannot grasp before planting")
	release(sim,fern)
	var screen:Dictionary=sim.pool.screens[fern]
	check(not screen.is_empty() and Screen.valid(screen,sim.pool.max_hp[fern]) and sim.events.read_since(cursor).all(func(e):return e.kind!=Events.Kind.HIT),"native plant creates a directional curtain without a hit")
	var contacts:=sim.screen_contacts(Vector2(3,1),Vector2(-2,1),.05)
	check(contacts.size()==1 and contacts[0].slot==fern and contacts[0].generation==sim.pool.generation[fern] and sim.screen_contacts(Vector2(3,1.8),Vector2(-2,1.8),.05).is_empty(),"native actual curtain intercepts an off-body ray but not a flanking ray")
	var before:float=sim.pool.hp[fern]
	var applied:=sim.damage_mob(fern,1.0,-1,false)
	check(applied==1.0 and is_equal_approx(sim.pool.hp[fern],before-1.0) and is_equal_approx(float(sim.pool.screens[fern].remaining),float(screen.remaining)-1.0),"intercept HP is fully applied and only accepted loss consumes the fronds")
	place_player(sim,Vector2(1,0),[fern]);sim.clock.tick=sim.pool.ready_at[fern]
	cursor=sim.events.head
	check(not sim.rules.attack_ready(fern,BASIC,sim.clock.tick) and sim.abilities.begin(fern,special,0,sim.clock.tick),"planted native fern admits only the independent grasp")
	release(sim,fern)
	var hits:Array=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	if not (hits.size()==1 and hits[0].b>0 and float(hits[0].value)==0.0):print("Native grasp detail ",hits," party ",sim.party.present," source ",sim.abilities._motion_position(fern))
	check(hits.size()==1 and hits[0].b>0 and float(hits[0].value)==0.0,"native grasp event carries only a root duration, with zero damage")
	sim.damage_mob(fern,float(sim.pool.screens[fern].remaining),-1,false)
	check(sim.pool.screens[fern].is_empty() and sim.screen_contacts(Vector2(3,1),Vector2(-2,1),.05).is_empty() and sim.pool.ready_at[fern]>sim.clock.tick,"native accepted damage breaks the actual screen and enforces recovery")
	place_player(sim,Vector2(0,3),[fern]);sim.clock.tick=sim.pool.ready_at[fern]
	check(sim.abilities.begin(fern,BASIC,0,sim.clock.tick),"native recovered fern chooses a new planting commitment")
	sim.locomotion.snap(fern,Vector2(.6,0));release(sim,fern)
	check(sim.pool.screens[fern].is_empty(),"displaced native planting is canceled rather than silently rotating or sliding its warning")


func test_nightbloom_lob() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var flower:=add_mob(sim,"nightbloom",Vector2.ZERO)
	var landing:=Vector2(0,4)
	place_player(sim,landing,[flower])
	var cursor:=sim.events.head
	if not sim.abilities.begin(flower,BASIC,0,sim.clock.tick):
		check(false,"Nightbloom's shared basic lob starts")
		return
	place_player(sim,Vector2(3,4),[flower])
	release(sim,flower)
	check(sim.abilities.hazards.size()==1,"one captured landing becomes a delayed impact")
	if sim.abilities.hazards.size()!=1:return
	var hazard=sim.abilities.hazards[0]
	check(hazard.point.is_equal_approx(landing) and is_equal_approx(hazard.radius,1.45),"moving the target after warning does not retarget the lob")
	check(hazard.activate-sim.clock.tick==30 and hazard.until-hazard.activate==1,"500 ms flight and exactly one arrival sample use the actual shared clock")
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"no immediate damage on launch")
	place_player(sim,landing,[flower])
	sim.party.set_player(1,landing+Vector2(.7,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,landing+Vector2(2,0),Vector2.ZERO,100.0,100.0)
	advance(sim,29)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"native flight does not hit even a player standing at the destination")
	advance(sim,1)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.tick==hazard.activate and e.slot==flower and e.a in [0,1]),"both intersecting lives hit once at arrival; outside player evades")
	# Player 2 was outside at arrival, then enters on the very next
	# native tick. An explosive impact is not a lingering damage pool.
	sim.party.set_player(2,landing,Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==2 and sim.abilities.hazards.is_empty(),"one-tick impact cannot hit a late entrant or repeat")
	advance(sim,maxi(0,int(sim.pool.ready_at[flower])-sim.clock.tick))
	check(not sim.rules.attack_ready(flower,BASIC,sim.clock.tick) and sim.rules.attack_ready(flower,SPECIAL,sim.clock.tick),"real recovery and first cooldown leave the separate second slot legal")
	var alternate:=Vector2(4,0)
	place_player(sim,alternate,[flower])
	cursor=sim.events.head
	if not sim.abilities.begin(flower,SPECIAL,0,sim.clock.tick):
		check(false,"Nightbloom's independently legal second warning starts")
		return
	place_player(sim,landing,[flower])
	sim.party.set_player(1,alternate,Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,landing,Vector2.ZERO,100.0,100.0)
	release(sim,flower)
	check(sim.abilities.hazards.size()==1 and sim.abilities.hazards[0].point.is_equal_approx(alternate),"second release locks its own changed aim, not an old repeat")
	if sim.abilities.hazards.size()!=1:return
	hazard=sim.abilities.hazards[0]
	advance(sim,30)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==1 and hits[0].tick==hazard.activate and hits[0].a==1,"second arrival hits the new marked occupant only")
	check(sim.pool.sequence_step[flower]==0 and not sim.rules.attack_ready(flower,SPECIAL,sim.clock.tick),"second actual release closes the pair")
	advance(sim,1)
	check(sim.abilities.hazards.is_empty() and sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==1,"second impact expires without residual contact")


func sequence_masks(sim:Sim,slot:int,second:bool) -> void:
	var batch=sim._awake_batch
	batch.prepare(PackedInt32Array([slot]))
	sim.rules.build_masks_reference(batch,sim.clock.tick)
	var reference:PackedByteArray=batch.masks.duplicate()
	sim.rules.build_masks(batch,sim.clock.tick)
	check(batch.masks==reference,"native and reference expose the same sequence mask")
	check(batch.allowed(0,Contract.Head.BEHAVIOUR,sim.contract.id("ability_3"))==second
		and batch.allowed(0,Contract.Head.BEHAVIOUR,sim.contract.id("ranged_attack"))!=second,
		"only the expected pair slot passes its legal decision mask")


func test_sequence_legality() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var flower:=add_mob(sim,"nightbloom",Vector2.ZERO)
	place_player(sim,Vector2(0,4),[flower])
	sequence_masks(sim,flower,false)
	check(not sim.abilities.begin(flower,SPECIAL,0,sim.clock.tick) and sim.pool.mana[flower]==100.0,"second lob cannot start or spend before its predecessor")
	if not sim.abilities.begin(flower,BASIC,0,sim.clock.tick):check(false,"first interrupted commitment");return
	var before:=sim.events.head
	sim.abilities.interrupt(flower,10,sim.clock.tick)
	advance(sim,70)
	check(sim.pool.sequence_step[flower]==0 and sim.abilities.hazards.is_empty() and not sim.abilities.begin(flower,SPECIAL,0,sim.clock.tick),"interrupted first beat never unlocks second")
	check(sim.events.read_since(before).all(func(e):return e.kind!=Events.Kind.RELEASE and e.kind!=Events.Kind.HIT),"canceled first cast cannot later release")
	place_player(sim,Vector2(0,4),[flower])
	if not sim.abilities.begin(flower,BASIC,0,sim.clock.tick):check(false,"fresh actual first cast after interruption");return
	release(sim,flower)
	check(sim.pool.sequence_step[flower]==1,"only accepted first release advances the sequence")
	# Loss of target or passage of the first cooldown cannot reopen the first beat.
	sim.party.clear_player(0)
	advance(sim,maxi(0,sim.pool.cooldown_until[flower*sim.pool.attacks+BASIC]-sim.clock.tick)+1)
	place_player(sim,Vector2(4,0),[flower])
	sequence_masks(sim,flower,true)
	check(not sim.abilities.begin(flower,BASIC,0,sim.clock.tick),"even after cooldown, the first lob cannot replay before the second")
	if not sim.abilities.begin(flower,SPECIAL,0,sim.clock.tick):check(false,"second permitted after reacquiring different aim");return
	before=sim.events.head
	sim.abilities.interrupt(flower,10,sim.clock.tick)
	advance(sim,70)
	check(sim.pool.sequence_step[flower]==0 and sim.abilities.hazards.is_empty(),"interrupted second beat returns to the first after recovery, with no impact")
	check(sim.events.read_since(before).all(func(e):return e.kind!=Events.Kind.RELEASE and e.kind!=Events.Kind.HIT),"canceled second beat cannot replay or emit damage")
	check(not sim.abilities.begin(flower,SPECIAL,0,sim.clock.tick),"second cannot restart as an unpaired move")


func test_rootwrought_center() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var brute:=add_mob(sim,"colossus",Vector2.ZERO)
	var mark:=Vector2(0,1.3)
	place_player(sim,mark,[brute])
	if not sim.abilities.begin(brute,BASIC,0,sim.clock.tick):
		check(false,"Rootwrought's real sweep starts")
		return
	release(sim,brute)
	advance(sim,maxi(0,sim.pool.ready_at[brute]-sim.clock.tick))
	check(not sim.rules.attack_ready(brute,BASIC,sim.clock.tick) and sim.rules.attack_ready(brute,SPECIAL,sim.clock.tick),"actual recovery and sweep cooldown leave independent center slam legal")
	place_player(sim,mark,[brute])
	var cursor:=sim.events.head
	if not sim.abilities.begin(brute,SPECIAL,0,sim.clock.tick):
		check(false,"Rootwrought's separately legal center slam starts")
		return
	place_player(sim,Vector2(0,-1.3),[brute])
	sim.party.set_player(1,mark,Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,mark+Vector2(1.6,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,mark+Vector2(3.0,0),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"no center damage during wind-up")
	release(sim,brute)
	check(sim.abilities.releases.size()==1 and sim.abilities.releases[0].ability=="colossus_boulder_slam" and sim.abilities.releases[0].areas[0].center.is_equal_approx(mark) and is_equal_approx(sim.abilities.releases[0].areas[0].radius,1.65),"actual mark and radius retain the initial target despite evasion")
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.slot==brute and e.tick==sim.clock.tick and e.a in [1,2] and is_equal_approx(float(e.value),3.1)),"heavy center hits every intersecting life once at authored scale; outside and aiming player evade")
	check(sim.pool.xz[brute*2]==0 and sim.pool.xz[brute*2+1]==0 and sim.abilities.hazards.size()==1,"grounded impact admits exactly one outer band")
	sim.party.set_player(0,mark,Vector2.ZERO,100.0,100.0)
	sim.party.set_player(1,mark+Vector2(-2.5,0),Vector2.ZERO,100.0,100.0)
	advance(sim,15)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==2,"no premature outer contact or late center hit")
	advance(sim,12)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==3 and hits[2].a==3 and is_equal_approx(float(hits[2].value),1.2),"swept outer band gives only the unclaimed life one lesser hit")
	advance(sim,20)
	check(sim.abilities.hazards.is_empty() and sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==3,"wave expires without replaying center or outer contact")
	advance(sim,maxi(0,sim.pool.cooldown_until[brute*sim.pool.attacks+SPECIAL]-sim.clock.tick))
	place_player(sim,mark,[brute])
	cursor=sim.events.head
	if not sim.abilities.begin(brute,SPECIAL,0,sim.clock.tick):
		check(false,"a later legal center slam starts")
		return
	var due:int=sim.pool.windup_until[brute]
	sim.abilities.interrupt(brute,60,sim.clock.tick)
	advance(sim,due-sim.clock.tick+1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT or e.kind==Events.Kind.RELEASE).is_empty(),"native interrupt cancels the actual committed center")


func test_cinderbole_sweep() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var bole:=add_mob(sim,"ashen_hart",Vector2.ZERO)
	place_player(sim,Vector2(0,1.8),[bole])
	var cursor:=sim.events.head
	if not sim.abilities.begin(bole,BASIC,0,sim.clock.tick):
		check(false,"Cinderbole's shared rooted sweep starts")
		return
	place_player(sim,Vector2(.75,1.8),[bole])
	sim.party.set_player(1,Vector2(-1.05,1.8),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,Vector2(0,-1),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,Vector2(0,2.85),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"Cinderbole warns before contact")
	release(sim,bole)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.tick==sim.clock.tick and e.slot==bole and e.a in [0,1]),"one heavy sweep hits all intersecting players, not behind or out of reach")
	check(sim.pool.xz[bole*2]==0 and sim.pool.xz[bole*2+1]==0 and sim.abilities.hazards.is_empty(),"the grounded basic sweep neither moves the trunk nor creates a fake passive ember trail")
	advance(sim,30)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==2,"Cinderbole sweep does not repeat")


func test_cinderbole_pressure()->void:
	const Pressure=preload("res://mob_sim/abilities/health_pressure.gd")
	var distance:=0.0;var points:=PackedVector2Array()
	for i in 160:
		var step:=Pressure.advance(Vector2(0,float(i)*.05),Vector2(0,float(i+1)*.05),distance,2.5)
		distance=step.distance;points.append_array(step.points)
	check(points.size()==3 and absf(points[0].y-2.5)<.005 and points[1].distance_to(points[0])>1.3 and points[2].distance_to(points[1])>1.3,"real traveled cadence leaves gaps between 0.65 m radius patches")
	check(Pressure.advance(Vector2.ZERO,Vector2(8,0),distance,2.5).points.is_empty(),"discontinuous reposition never emits a trail")
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var bole:=add_mob(sim,"ashen_hart",Vector2.ZERO,100.0)
	sim.pool.mutations[bole]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	place_player(sim,Vector2(0,1.8),[bole])
	check(not sim.rules.attack_ready(bole,SPECIAL,sim.clock.tick),"threshold special is not a random ordinary attack")
	if not sim.abilities.begin(bole,BASIC,0,sim.clock.tick):check(false,"ordinary sweep starts above thresholds");return
	var due:int=sim.pool.windup_until[bole]
	sim.damage_mob(bole,75.0,0,false)
	check(sim.pool.pressure[bole].reached==2 and sim.pool.pressure[bole].spent==0 and sim.pool.windup_until[bole]==due,"both crossed thresholds queue without replacing the accepted sweep")
	release(sim,bole)
	var ready:int=sim.pool.ready_at[bole]
	place_player(sim,Vector2(0,7),[bole])
	while sim.clock.tick<ready:sim.tick()
	check(sim.pool.pressure[bole].spent==1 and sim.pool.windup_attack[bole]==SPECIAL and sim.pool.windup_until[bole]>sim.clock.tick and Vector2(sim.pool.xz[bole*2],sim.pool.xz[bole*2+1])==Vector2.ZERO,"first radial warning begins only after the actual recovery; no chase")
	var cursor:=sim.events.head
	place_player(sim,Vector2(2,0),[bole])
	sim.party.set_player(1,Vector2(-2,0),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(3.4,0),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"separate full threshold tell, no early damage")
	release(sim,bole)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.a in [0,1]) and sim.pool.pressure[bole].spent==1,"exact radial blast hits each intersecting participant once")
	var next:int=maxi(sim.pool.ready_at[bole],sim.pool.cooldown_until[bole*sim.pool.attacks+SPECIAL])
	place_player(sim,Vector2(0,7),[bole])
	while sim.clock.tick<next:sim.tick()
	check(sim.pool.pressure[bole].spent==2 and sim.pool.windup_attack[bole]==SPECIAL and sim.pool.windup_until[bole]>sim.clock.tick,"second queued threshold has its own warning and cooldown")
	sim.abilities.interrupt(bole,30,sim.clock.tick)
	sim.pool.hp[bole]=100
	sim.damage_mob(bole,75.0,0,false)
	check(sim.pool.pressure[bole].reached==2 and sim.pool.pressure[bole].spent==2 and not sim.rules.attack_ready(bole,SPECIAL,sim.clock.tick),"interruption or healing cannot replay a committed threshold")
	sim=make_sim();sim.abilities.resolve_hits=true
	bole=add_mob(sim,"ashen_hart",Vector2.ZERO,100.0)
	sim.pool.mutations[bole]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	place_player(sim,Vector2(0,10),[bole])
	for i in 240:
		sim.tick()
		if not sim.abilities.hazards.is_empty():break
	check(not sim.abilities.hazards.is_empty(),"accepted native normal movement creates actual ember patch")
	if sim.abilities.hazards.is_empty():return
	var ember=sim.abilities.hazards[0]
	check(ember.travel and ember.point.distance_to(Vector2.ZERO)>=2.45 and is_equal_approx(ember.radius,.65) and ember.activate>sim.clock.tick,"patch originates at a traveled step and warns before activation")
	place_player(sim,ember.point,[bole])
	cursor=sim.events.head
	advance(sim,ember.activate-sim.clock.tick)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT and e.a==0).size()==1,"actual ember damage at its first global pulse")
	advance(sim,59)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT and e.a==0).size()==1,"no repeated or late-entry contact before the global one-second cadence")
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT and e.a==0).size()==2,"second global pulse is separate from movement or ordinary combat")


func test_wiltshade_spell() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var tree:=add_mob(sim,"glasscap",Vector2.ZERO)
	var mark:=Vector2(0,4)
	place_player(sim,mark,[tree])
	var cursor:=sim.events.head
	if not sim.abilities.begin(tree,BASIC,0,sim.clock.tick):
		check(false,"Wiltshade's shared ground spell starts")
		return
	var planned:PackedVector2Array=sim.abilities._pending[tree].data.manifest.sites
	check(planned.size()==2,"Wiltshade commits exactly two valid copy sites before release")
	place_player(sim,Vector2(3,4),[tree])
	sim.party.set_player(1,mark,Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,mark+Vector2(.75,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,mark+Vector2(1.5,0),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"Wiltshade warns before contact")
	release(sim,tree)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.tick==sim.clock.tick and e.slot==tree and e.a in [1,2]),"locked ground spell hits every remaining occupant, not the evading initial target")
	var nodes:Array=sim.abilities.port.manifest_nodes(tree)
	check(nodes.size()==3 and sim.pool.xz[tree*2]==0 and sim.pool.xz[tree*2+1]==0 and sim.abilities.hazards.is_empty(),"real basic spell creates exactly two independent copies, no phantom damage or hazard")
	if nodes.size()!=3:return
	check(nodes.slice(1).all(func(n):return sim.pool.copy_parent[n.slot]==tree and sim.pool.hp[n.slot]==sim.pool.max_hp[tree]*.25 and sim.pool.concealment[n.slot]!=0),"copies have actual reduced HP and no independent attack")
	advance(sim,30)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==2,"Wiltshade spell does not repeat")
	advance(sim,maxi(0,sim.pool.ready_at[tree]-sim.clock.tick))
	place_player(sim,Vector2(0,4),[tree])
	sim.abilities.refresh_manifest()
	check(sim.abilities.begin(tree,COUNTER,0,sim.clock.tick),"actual legal linked move with living copies")
	if not sim.abilities._pending.has(tree):return
	var links:Array=sim.abilities._pending[tree].data.manifest.links.duplicate(true)
	check(links.size()==2,"nearest neighbors produce exactly two locked link bands")
	if links.size()!=2:return
	var broken:int=-1
	for node in nodes.slice(1):
		var degree:=links.filter(func(edge):return edge.a.slot==node.slot or edge.b.slot==node.slot).size()
		if degree==1:broken=node.slot;break
	if broken<0:check(false,"one real copy is leaf of committed links");return
	var retained:Array=links.filter(func(edge):return edge.a.slot!=broken and edge.b.slot!=broken)
	var removed:Array=links.filter(func(edge):return edge.a.slot==broken or edge.b.slot==broken)
	check(retained.size()==1,"destroyed endpoint cancels its own leg only")
	sim.damage_mob(broken,1000)
	var at:Vector2=retained[0].a.point.lerp(retained[0].b.point,.5)
	var old:Vector2=removed[0].a.point if removed[0].a.slot==broken else removed[0].b.point
	sim.party.set_player(0,at,Vector2.ZERO,100,100);sim.party.set_player(1,old,Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(20,20),Vector2.ZERO,100,100);sim.party.set_player(3,Vector2(-20,-20),Vector2.ZERO,100,100)
	cursor=sim.events.head
	release(sim,tree)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==1 and hits[0].a==0,"only the surviving captured link hits at release, no phantom copy")
	advance(sim,sim.pool.ready_at[tree]-sim.clock.tick)
	place_player(sim,Vector2(0,4),[tree]);sim.abilities.refresh_manifest()
	var survivor:Array=sim.abilities.port.manifest_nodes(tree)
	if not sim.abilities.begin(tree,BASIC,0,sim.clock.tick):check(false,"fresh spell can lock one surviving swap");return
	release(sim,tree)
	check(sim.abilities.port.position(tree).distance_to(survivor[1].point)<.001 and sim.abilities.port.position(survivor[1].slot).is_zero_approx(),"original identity swaps with actual surviving copy after spell")
	sim.damage_mob(tree,1000)
	check(sim.pool.active.is_empty(),"original defeat removes every remaining copy")


func test_corpse_tether() -> void:
	var sim := make_sim()
	var bearer := add_mob(sim, "pallbearer", Vector2(0, 5))
	var escort := add_mob(sim, "rootbound", Vector2(1.5, 5))
	place_player(sim, Vector2(0, 8), [bearer])
	check(not sim.abilities.begin(bearer, SIGNATURE, 0, sim.clock.tick), "with no corpse in reach, the legacy learned tether is not cast")
	check(sim.pool.ready_at[bearer] > sim.clock.tick, "a refused tether waits before trying again")
	var fallen := add_mob(sim, "rootbound", Vector2(-2, 5))
	sim.damage_mob(fallen, 1000.0)
	sim.pool.hp[bearer] = 20.0
	sim.pool.ready_at[bearer] = 0
	place_player(sim, Vector2(0, 8), [bearer])
	check(sim.abilities.begin(bearer, SIGNATURE, 0, sim.clock.tick), "a corpse in reach lets the legacy learned tether start")
	release(sim, bearer)
	check(sim.pool.hp[bearer] > 20.0, "the tether heals the Pallbearer (%.1f)" % sim.pool.hp[bearer])
	check(sim.pool.haste_until[escort] > sim.clock.tick, "a successful tether hastes nearby fighters")
	sim.pool.ready_at[bearer] = 0
	sim.pool.cooldown_until[bearer * sim.pool.attacks+SIGNATURE] = 0
	check(not sim.abilities.begin(bearer, SIGNATURE, 0, sim.clock.tick), "a consumed corpse cannot be tethered again")

func test_reanimation()->void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var bearer:=add_mob(sim,"pallbearer",Vector2(0,5),60)
	var fallen:=add_mob(sim,"rootbound",Vector2(-2,5),60)
	var despawned:=add_mob(sim,"rootbound",Vector2(2,5),60)
	sim.pool.despawn(despawned)
	place_player(sim,Vector2(0,9),[bearer])
	sim.abilities.refresh_reanimation()
	check(not sim.rules.attack_ready(bearer,BASIC,sim.clock.tick),"despawn and living ally are not confirmed defeated")
	var token:int=sim.pool.generation[fallen]
	sim.damage_mob(fallen,1000.0)
	sim.pool.hp[bearer]=12.0;sim.abilities.refresh_reanimation()
	check(not sim.rules.attack_ready(bearer,BASIC,sim.clock.tick),"caster must survive exact health expenditure")
	sim.pool.hp[bearer]=30.0;sim.abilities.refresh_reanimation()
	if not sim.abilities.begin(bearer,BASIC,0,sim.clock.tick):check(false,"actual confirmed corpse enables the independent base rite even alone");return
	var record:Dictionary=sim.abilities._pending[bearer].data.revival
	check(record.slot==fallen and record.token==token and record.cost==12 and record.restored==21 and sim.pool.hp[bearer]==30,"exact corpse generation, restored HP and health cost are captured, not applied early")
	sim.abilities.interrupt(bearer,1,sim.clock.tick)
	advance(sim,120)
	check(sim.pool.alive[fallen]==0 and sim.pool.hp[bearer]==30,"interrupt leaves original defeated, no cost")
	sim.pool.ready_at[bearer]=0;sim.pool.cooldown_until[bearer*sim.pool.attacks+BASIC]=0
	sim.abilities.refresh_reanimation()
	if not sim.abilities.begin(bearer,BASIC,0,sim.clock.tick):check(false,"fresh warned rite after interruption");return
	place_player(sim,record.point,[bearer])
	release(sim,bearer)
	check(sim.pool.alive[fallen]==0 and sim.pool.hp[bearer]==30,"newly occupied true corpse site rejects with no health cost")
	sim.pool.ready_at[bearer]=0;sim.pool.cooldown_until[bearer*sim.pool.attacks+BASIC]=0
	place_player(sim,Vector2(0,9),[bearer]);sim.abilities.refresh_reanimation()
	if not sim.abilities.begin(bearer,BASIC,0,sim.clock.tick):check(false,"fresh admitted corpse rite");return
	release(sim,bearer)
	check(sim.pool.alive[fallen]!=0 and sim.pool.generation[fallen]>token and sim.pool.hp[fallen]==21 and sim.pool.max_hp[fallen]==60 and sim.pool.hp[bearer]==18 and sim.pool.flags[fallen]&Pool.FLAG_REVIVED!=0,"accepted rite spends 12 health and restores the actual same species as a fresh generation at 21/60")
	check(sim.pool.haste_until[fallen]<=sim.clock.tick,"base reanimation does not heal the caster or grant legacy haste")
	sim.damage_mob(fallen,1000.0)
	sim.abilities.refresh_reanimation()
	check(not sim.rules.manifest_allows(bearer,BASIC) and sim.abilities.port.corpses(bearer,10).all(func(c):return int(c.id)>>16!=fallen),"reanimated life cannot become a second eligible corpse")


func test_shepherd() -> void:
	var sim := make_sim()
	var shepherd := add_mob(sim, "root_shepherd", Vector2(0, 5))
	var escort := add_mob(sim, "rootbound", Vector2(2, 5))
	place_player(sim, Vector2(0, 9), [shepherd])
	check(sim.abilities.begin(shepherd, BASIC, 0, sim.clock.tick), "a shepherd with an escort starts its rally")
	release(sim, shepherd)
	check(sim.pool.command_player[escort] == 0 and sim.pool.command_until[escort] > sim.clock.tick, "the rally orders the escort onto the target")
	sim.party.set_player(1, Vector2(4, 9), Vector2.ZERO, 100.0, 100.0)
	sim.perception.seen_tick[escort * sim.contract.players + 1] = sim.clock.tick
	sim.perception.seen_tick[escort * sim.contract.players] = sim.clock.tick
	var batch = sim._awake_batch
	batch.prepare(PackedInt32Array([escort]))
	sim.rules.build_masks(batch, sim.clock.tick)
	var enemy: int = sim.contract.head_offsets[Contract.Head.ENEMY_TARGET]
	check(batch.masks[enemy + 1] == 1 and batch.masks[enemy + 2] == 0, "an ordered escort may only target the commanded player")
	var flanker_sim := make_sim()
	var flank_shepherd := add_mob(flanker_sim, "root_shepherd", Vector2(0, 5))
	var flanker := add_mob(flanker_sim, "rootbound", Vector2(2, 5))
	place_player(flanker_sim, Vector2(0, 10), [flank_shepherd])
	check(flanker_sim.abilities.begin(flank_shepherd, SIGNATURE, 0, flanker_sim.clock.tick), "a flank order starts")
	release(flanker_sim, flank_shepherd)
	check(flanker_sim.pool.command_via[flanker] == 1, "a flank order sends the escort along a bend route")


func test_echo_toll() -> void:
	var sim := make_sim()
	var bell := add_mob(sim, "bellcap", Vector2(0, 5),60.0,-1) # Legacy echo-toll handler.
	var near := add_mob(sim, "rootbound", Vector2(1.2, 5))
	var far := add_mob(sim, "thornmaw", Vector2(3.2, 5))
	place_player(sim, Vector2(0, 9), [bell])
	check(sim.abilities.begin(bell, COUNTER, 0, sim.clock.tick), "the echo toll anchors on a visible fighter")
	release(sim, bell)
	check(sim.pool.haste_until[far] > sim.clock.tick, "the toll hastes allies around its anchor")


func test_hatch() -> void:
	var sim := make_sim()
	var mother := add_mob(sim, "broodmother", Vector2(0, 5))
	place_player(sim, Vector2(0, 8), [mother])
	check(sim.abilities.begin(mother, SIGNATURE, 0, sim.clock.tick), "split nursery finds hatch sites")
	release(sim, mother)
	var hatched := 0
	for slot in sim.pool.active:
		hatched += int(sim.pool.flags[slot] & Pool.FLAG_SUMMONED != 0)
	check(hatched == 2, "split nursery hatches two juveniles (%d)" % hatched)
	sim.pool.ready_at[mother] = 0
	sim.pool.cooldown_until[mother * sim.pool.attacks + SIGNATURE] = 0
	check(not sim.abilities.begin(mother, SIGNATURE, 0, sim.clock.tick), "a Broodmother with two hatchlings out stops hatching")
	var juvenile := -1
	for slot in sim.pool.active:
		if sim.pool.flags[slot] & Pool.FLAG_SUMMONED != 0:
			juvenile = slot
	sim.damage_mob(juvenile, 1000.0)
	var corpses: Array = sim.abilities.port.corpses(mother, 20.0)
	check(corpses.is_empty(), "a hatchling leaves no corpse")

func test_stalkling()->void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var mother:=add_mob(sim,"broodmother",Vector2(0,5),60.0)
	place_player(sim,Vector2(0,10),[mother])
	check(add_mob(sim,"stalkling",Vector2(1,2))<0,"an encounter-only child cannot spawn as ordinary enemy")
	if not sim.abilities.begin(mother,BASIC,0,sim.clock.tick):check(false,"Sporemidden commits real hatch");return
	var hatch:Vector2=sim.abilities._pending[mother].data.sites[0]
	place_player(sim,hatch,[mother])
	release(sim,mother)
	check(sim.pool.active.size()==1 and int(sim.abilities.port.memory(mother).get("summons",0))==0,"newly occupied hatch site refuses with no birth/budget spend")
	sim.pool.ready_at[mother]=0;sim.pool.cooldown_until[mother*sim.pool.attacks+BASIC]=0
	place_player(sim,Vector2(0,10),[mother])
	if not sim.abilities.begin(mother,BASIC,0,sim.clock.tick):check(false,"real hatch retries later");return
	hatch=sim.abilities._pending[mother].data.sites[0]
	release(sim,mother)
	var child:=-1
	for slot in sim.pool.active:
		if sim.species.ids[sim.pool.species[slot]]=="stalkling":child=slot
	if child<0:check(false,"actual separate Stalkling appears at its captured site");return
	check(sim.abilities.port.position(child).is_equal_approx(hatch) and sim.pool.hp[child]==15 and sim.pool.flags[child]&Pool.FLAG_SUMMONED!=0,"Stalkling has independent reduced HP/token and summon identity")
	var landing:=hatch+Vector2(0,2)
	place_player(sim,landing,[child])
	var cursor:=sim.events.head
	if not sim.abilities.begin(child,BASIC,0,sim.clock.tick):check(false,"Stalkling uses real certified lunge");return
	release(sim,child)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(sim.abilities.port.position(child).is_equal_approx(landing) and hits.size()==1 and hits[0].slot==child,"actual committed child landing emits one real damage receipt")
	sim.damage_mob(child,1000)
	check(sim.abilities.port.corpses(mother,20).is_empty(),"Stalkling is not a legacy reanimation corpse")
	sim.pool.ready_at[mother]=0;sim.pool.cooldown_until[mother*sim.pool.attacks+BASIC]=0
	place_player(sim,Vector2(0,10),[mother])
	if not sim.abilities.begin(mother,BASIC,0,sim.clock.tick):check(false,"second lifetime hatch admission");return
	release(sim,mother)
	sim.abilities.refresh_hatches()
	check(int(sim.abilities.port.memory(mother).summons)==2 and not sim.rules.manifest_allows(mother,BASIC),"two accepted births exhaust the original source's lifetime budget")


func test_side_approach() -> void:
	var sim := make_sim()
	var stag := add_mob(sim, "gallhorn", Vector2(0, 5))
	place_player(sim, Vector2(0, 8.5), [stag])
	check(not sim.abilities.begin(stag, SIGNATURE, 0, sim.clock.tick), "an angled charge steps aside before winding up")
	check(sim.pool.approach_until[stag] > sim.clock.tick and absf(sim.pool.approach_x[stag]) > 1.0, "the approach step goes to the side")
	sim.pool.approach_until[stag] = 0
	check(sim.abilities.begin(stag, SIGNATURE, 0, sim.clock.tick), "after the step, the charge winds up")


func test_cover_first() -> void:
	var sim := make_sim()
	var bell := add_mob(sim, "bellcap", Vector2(0, 5),60.0,-1) # Legacy covered-bell handler.
	var guard := add_mob(sim, "rootbound", Vector2(0, 6.5))
	place_player(sim, Vector2(0, 10), [bell])
	check(not sim.abilities.begin(bell, SIGNATURE, 0, sim.clock.tick), "a covered bell first steps behind an ally")
	var goal := Vector2(sim.pool.approach_x[bell], sim.pool.approach_z[bell])
	check(goal.y < sim.pool.xz[guard * 2 + 1], "the cover step goes behind the ally, away from the target")
	sim.pool.approach_until[bell] = 0
	check(sim.abilities.begin(bell, SIGNATURE, 0, sim.clock.tick), "the cover step happens only once")


func test_side_sting() -> void:
	var sim := make_sim()
	var wasp := add_mob(sim, "wasp", Vector2(0, 5))
	place_player(sim, Vector2(0, 7.5), [wasp])
	check(sim.abilities.begin(wasp, COUNTER, 0, sim.clock.tick), "a side sting starts within its range band")
	check(absf(sim.pool.aim_x[wasp]) > 1.0, "the side sting lands beside the target, not on it")


func test_huskwhorl_drop_and_ring() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var husk:=add_mob(sim,"wasp",Vector2.ZERO)
	sim.pool.mutations[husk]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	var mark:=Vector2(0,3.0)
	place_player(sim,mark,[husk])
	check(not sim.rules.attack_ready(husk,SPECIAL,sim.clock.tick),"no shell ring before the first accepted drop")
	var cursor:=sim.events.head
	if not sim.abilities.begin(husk,BASIC,0,sim.clock.tick):
		check(false,"shared seed drop locks on open terrain")
		return
	sim.party.set_player(1,mark+Vector2(.7,0),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(0,1),Vector2.ZERO,100,100)
	sim.party.set_player(3,mark+Vector2(1.55,0),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty() and sim.pool.xz[husk*2+1]==0.0,"seed drop warns without prior body/lane contact")
	release(sim,husk)
	var landed:=Vector2(sim.pool.xz[husk*2],sim.pool.xz[husk*2+1])
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(landed.distance_to(mark)<.05 and hits.size()==2 and hits.all(func(e):return e.slot==husk and e.a in [0,1] and e.tick==sim.clock.tick),"real landing reaches the marked circle, not the approach lane")
	var recovery:int=sim.pool.ready_at[husk]
	var deadline:int=sim.pool.cooldown_until[husk*sim.pool.attacks+BASIC]
	check(deadline>recovery and not sim.rules.attack_ready(husk,SPECIAL,sim.clock.tick),"real separate recovery before shell action")
	place_player(sim,landed+Vector2(0,5.0),[husk])
	for i in recovery-sim.clock.tick-1:sim.tick()
	check(Vector2(sim.pool.xz[husk*2],sim.pool.xz[husk*2+1]).distance_to(landed)<.05 and not sim.actions.can_dodge(husk,sim.clock.tick),"grounded recovery holds even against a retreating target")
	var batch=sim._awake_batch
	batch.prepare(PackedInt32Array([husk]));sim.rules.build_masks(batch,sim.clock.tick);sim.brain.decide(batch)
	cursor=sim.events.head
	sim.tick()
	if sim.pool.windup_until[husk]<=0 or sim.pool.sequence_step[husk]!=1:
		check(false,"shared eight-lobe ring locks when grounded recovery ends, regardless of target distance")
		return
	sim.party.set_player(0,landed+Vector2(0,1.60),Vector2.ZERO,100,100)
	# An overlapping pair's midpoint belongs to both circles but the
	# shared release hits each intersecting participant life only once.
	sim.party.set_player(1,landed+Vector2(.5656854,1.3656854),Vector2.ZERO,100,100)
	sim.party.set_player(2,landed,Vector2.ZERO,100,100)
	sim.party.set_player(3,landed+Vector2(0,2.55),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"ring has its own full warning")
	release(sim,husk)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	var ring=sim.abilities.releases[0]
	var connected:bool=ring.points.size()==8 and ring.areas.size()==8
	for index in ring.points.size():
		connected=connected and is_equal_approx(ring.points[index].distance_to(landed),1.6) and ring.points[index].distance_to(ring.points[(index+1)%ring.points.size()])<1.5
	check(connected,"all eight real spots form the authored connected ring")
	check(hits.size()==2 and hits.all(func(e):return e.slot==husk and e.a in [0,1] and e.tick==sim.clock.tick and e.b==0) and sim.abilities.hazards.is_empty(),"overlap hits once, safe center and outside evade; no lingering hazard")
	check(sim.pool.cooldown_until[husk*sim.pool.attacks+BASIC]==deadline and Vector2(sim.pool.xz[husk*2],sim.pool.xz[husk*2+1])==landed,"ring does not retime or move the accepted drop")
	check(sim.pool.sequence_step[husk]==0 and not sim.actions.can_dodge(husk,sim.clock.tick),"accepted ring closes the pair and retains grounded recovery")
	advance(sim,maxi(int(sim.pool.cooldown_until[husk*sim.pool.attacks+BASIC]),int(sim.pool.cooldown_until[husk*sim.pool.attacks+SPECIAL]))-sim.clock.tick)
	place_player(sim,landed+Vector2(0,.3),[husk])
	batch.prepare(PackedInt32Array([husk]));sim.rules.build_masks(batch,sim.clock.tick);sim.brain.decide(batch)
	# Transparent capability probe, not an assertion requiring the defect
	# to survive a future shared decision/mask correction.
	print("HUSKWHORL_RANGE_BOUNDARY ",JSON.stringify({"choice":sim.contract.names[int(batch.intents[Contract.Head.BEHAVIOUR])],"basic_in_reach":sim.abilities.in_reach(husk,BASIC,0),"special_in_reach":sim.abilities.in_reach(husk,SPECIAL,0)}))


func test_chorusreed_direct_pulse() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var choir:=add_mob(sim,"root_choir",Vector2.ZERO)
	sim.pool.mutations[choir]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	place_player(sim,Vector2(0,3),[choir])
	check(sim.rules.attack_ready(choir,BASIC,sim.clock.tick),"a direct sonic pulse remains legal without a fighter")
	var escort:=add_mob(sim,"graft_thief",Vector2(0,3.1))
	place_player(sim,Vector2(0,3),[choir,escort])
	var cursor:=sim.events.head
	if not sim.abilities.begin(choir,BASIC,0,sim.clock.tick):
		check(false,"the legal pulse opens with a visible escort")
		return
	sim.party.set_player(1,Vector2(.7,2.0),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(3,0),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(0,4.6),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"direct pulse has a real warning before contact")
	release(sim,choir)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==3 and hits.all(func(e):return e.slot==choir and e.a in [0,1,3] and e.tick==sim.clock.tick and e.b==0 and e.value>0.0),"a real aligned ally extends the direct pulse with one hit per life across both sectors")
	var recovered:int=sim.pool.ready_at[choir]
	var deadline:int=sim.pool.cooldown_until[choir*sim.pool.attacks+BASIC]
	check(deadline>recovered and sim.abilities.hazards.is_empty(),"the direct pulse has actual recovery and no invented relay or lingering damage")
	advance(sim,deadline-sim.clock.tick)
	place_player(sim,Vector2(0,3),[choir,escort])
	cursor=sim.events.head
	if not sim.abilities.begin(choir,BASIC,0,sim.clock.tick):
		check(false,"fresh independently aimed pulse starts after recovery and cooldown")
		return
	sim.damage_mob(escort,100.0)
	release(sim,choir)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.a in [0,1]),"defeating the relay ally cancels the extra leg without removing direct contact")
	check(sim.abilities.hazards.is_empty(),"lost escort never creates a substitute persistent effect")


func test_second_beat() -> void:
	var sim := make_sim()
	sim.abilities.resolve_hits = true
	var choir := add_mob(sim, "root_choir", Vector2.ZERO)
	var ally:=add_mob(sim, "rootbound", Vector2(1,1))
	place_player(sim, Vector2(0,2.5), [choir,ally])
	var cursor := sim.events.head
	check(sim.abilities.begin(choir, SIGNATURE, 0, sim.clock.tick), "the base light chain starts, without a mutation unlock")
	release(sim, choir)
	check(sim.pool.chorus_remaining[choir]==2 and not sim.rules.attack_ready(choir,BASIC,sim.clock.tick),"two remaining independently warned shots, no competing basic")
	advance(sim,sim.pool.ready_at[choir]-sim.clock.tick)
	place_player(sim,Vector2(2,0),[choir,ally])
	check(sim.abilities.begin(choir,SIGNATURE,0,sim.clock.tick),"chain second shot takes fresh aim")
	var locked:Dictionary=sim.abilities._pending[choir].data
	check(locked.relay.get("mode","")=="bend" and sim.abilities._pending[choir].aim.is_equal_approx(Vector2(1,1)),"later burst can warn an actual bent relay leg")
	release(sim,choir)
	check(sim.pool.chorus_remaining[choir]==1,"one beat remains after second actual release")
	advance(sim,sim.pool.ready_at[choir]-sim.clock.tick)
	place_player(sim,Vector2(-2.5,0),[choir,ally])
	check(sim.abilities.begin(choir,SIGNATURE,0,sim.clock.tick),"third shot requires its own fresh warning")
	release(sim,choir)
	var releases := sim.events.read_since(cursor).filter(func(event: Dictionary) -> bool: return event.kind == Events.Kind.RELEASE)
	check(releases.size()==3 and sim.pool.chorus_remaining[choir]==0 and sim.pool.cooldown_until[choir*sim.pool.attacks+SIGNATURE]>sim.pool.ready_at[choir],"three actual releases and full final cooldown")
	advance(sim,sim.pool.ready_at[choir]-sim.clock.tick)
	place_player(sim,Vector2(0,-4.7),[choir,ally])
	check(sim.abilities.begin(choir,SPECIAL,0,sim.clock.tick),"charged pulse has independent longer reach")
	var charge=sim.abilities._pending[choir]
	check(is_equal_approx(charge.areas[0].radius,5.1) and is_equal_approx(charge.areas[0].span,1.8),"charged pulse wider than basic or lighter chain")
	release(sim,choir)


func test_lantern() -> void:
	var sim := make_sim()
	sim.abilities.resolve_hits = true
	var lure := add_mob(sim, "lantern_lure", Vector2(0, 5))
	place_player(sim, Vector2(0, 9), [lure])
	var cursor := sim.events.head
	check(sim.abilities.begin(lure, SIGNATURE, 0, sim.clock.tick), "a side lantern starts")
	release(sim, lure)
	var hits := sim.events.read_since(cursor).filter(func(event: Dictionary) -> bool: return event.kind == Events.Kind.HIT)
	check(hits.size() == 1 and absf(float(hits[0].from_x)) > 1.0, "the pull comes from the lantern set beside the Lure")


func test_lanternmaw_exposed() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var maw:=add_mob(sim,"lantern_lure",Vector2.ZERO)
	# Same base-only policy as the ordinary host preview: the old learned
	# variants remain separate and the fourth-slot bite is not a learned move.
	sim.pool.mutations[maw]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	var mark:=Vector2(0,4)
	place_player(sim,mark,[maw])
	sim.pool.concealment[maw]=1
	var hidden=sim._awake_batch
	hidden.prepare(PackedInt32Array([maw]))
	sim.rules.build_masks(hidden,sim.clock.tick)
	check(not sim.rules.attack_ready(maw,BASIC,sim.clock.tick) and not sim.abilities.begin(maw,BASIC,0,sim.clock.tick) and hidden.masks[sim.contract.id("ranged_attack")]==0 and hidden.masks[sim.contract.id("ability_3")]==0,"host concealment projects legal idle-only masks without widening intent")
	sim.pool.concealment[maw]=0
	var cursor:=sim.events.head
	if not sim.abilities.begin(maw,BASIC,0,sim.clock.tick):
		check(false,"Lanternmaw's basic pull starts")
		return
	place_player(sim,mark+Vector2(.25,0),[maw])
	sim.party.set_player(1,mark+Vector2(-.70,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,mark+Vector2(1.65,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,Vector2(0,2),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"Lanternmaw pull has a real separate warning")
	release(sim,maw)
	var pulls:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(pulls.size()==2 and pulls.all(func(e):return e.a in [0,1] and e.tick==sim.clock.tick and e.slot==maw and e.value==0.0 and is_equal_approx(float(e.radius),.9) and e.b==0 and e.from_x==0.0 and e.from_z==0.0),"target-local pull affects every intersecting life toward the body without damage or root")
	var recovered:int=sim.pool.ready_at[maw]
	var deadline:int=sim.pool.cooldown_until[maw*sim.pool.attacks+BASIC]
	check(deadline>recovered and not sim.rules.attack_ready(maw,SPECIAL,sim.clock.tick),"no bite is allowed during the pull's recovery")
	advance(sim,recovered-sim.clock.tick)
	place_player(sim,Vector2(0,1.1),[maw])
	check(not sim.rules.attack_ready(maw,BASIC,sim.clock.tick) and sim.rules.attack_ready(maw,SPECIAL,sim.clock.tick),"recovery ends before the independent pull cooldown")
	var batch=sim._awake_batch
	batch.prepare(PackedInt32Array([maw]))
	sim.rules.build_masks(batch,sim.clock.tick)
	sim.brain.decide(batch)
	check(int(batch.intents[Contract.Head.BEHAVIOUR])==sim.contract.id("ability_3"),"the real native scripted controller chooses the eligible fourth-slot bite")
	cursor=sim.events.head
	if not sim.abilities.begin(maw,SPECIAL,0,sim.clock.tick):
		check(false,"Lanternmaw's separately warned bite starts")
		return
	sim.party.set_player(1,Vector2(-.45,1.05),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,Vector2(0,-1),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,Vector2(0,1.9),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"no automatic bite on pull contact")
	release(sim,maw)
	var bites:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(bites.size()==2 and bites.all(func(e):return e.a in [0,1] and e.value>0.0 and e.radius==0.0 and e.tick==sim.clock.tick),"the bite independently hits all eligible frontal targets, with no additional pull")


func test_seamroot_emergence_arc() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var root:=add_mob(sim,"seamroot",Vector2.ZERO)
	sim.pool.mutations[root]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	var mark:=Vector2(0,4)
	place_player(sim,mark,[root])
	check(not sim.rules.attack_ready(root,SPECIAL,sim.clock.tick),"fresh Seamroot cannot lash before certified emergence")
	var cursor:=sim.events.head
	if not sim.abilities.begin(root,BASIC,0,sim.clock.tick):
		check(false,"Seamroot's shared emergence starts")
		return
	# A player along the seam is not inside the actual exit circle.
	sim.party.set_player(1,mark+Vector2(.65,0),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,Vector2(0,2),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,mark+Vector2(1.4,0),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty() and sim.pool.xz[root*2+1]==0.0,"no contact or movement before the marked emergence releases")
	release(sim,root)
	var landed:=Vector2(sim.pool.xz[root*2],sim.pool.xz[root*2+1])
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(landed.distance_to(mark)<.05 and hits.size()==2 and hits.all(func(e):return e.a in [0,1] and e.tick==sim.clock.tick and e.slot==root and e.value>0.0),"the shared grounded landing hits at the exit, never along the seam")
	var deadline:int=sim.pool.cooldown_until[root*sim.pool.attacks+BASIC]
	var recovered:int=sim.pool.ready_at[root]
	check(deadline>recovered and not sim.rules.attack_ready(root,SPECIAL,sim.clock.tick) and sim.pool.sequence_step[root]==1,"emergence recovery prevents an immediate unannounced root arc")
	advance(sim,recovered-sim.clock.tick)
	place_player(sim,landed+Vector2(0,1.8),[root])
	var batch=sim._awake_batch
	batch.prepare(PackedInt32Array([root]))
	sim.rules.build_masks(batch,sim.clock.tick);sim.brain.decide(batch)
	check(not sim.rules.attack_ready(root,BASIC,sim.clock.tick) and int(batch.intents[Contract.Head.BEHAVIOUR])==sim.contract.id("ability_3"),"the actual scripted brain can independently select the close root arc after recovery")
	cursor=sim.events.head
	if not sim.abilities.begin(root,SPECIAL,0,sim.clock.tick):
		check(false,"Seamroot's separately warned close arc starts")
		return
	sim.party.set_player(1,landed+Vector2(-1.2,1.2),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(2,landed-Vector2(0,1.5),Vector2.ZERO,100.0,100.0)
	sim.party.set_player(3,landed+Vector2(0,3.1),Vector2.ZERO,100.0,100.0)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"root arc has its own real pre-impact warning")
	release(sim,root)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.a in [0,1] and e.tick==sim.clock.tick and e.value>0.0)
		and Vector2(sim.pool.xz[root*2],sim.pool.xz[root*2+1])==landed and sim.pool.sequence_step[root]==0,"root arc uses separately aimed sector, hits every intersecting target, stays grounded and completes sequence")
	advance(sim,maxi(0,maxi(deadline,sim.pool.ready_at[root])-sim.clock.tick))
	place_player(sim,landed+Vector2(4,0),[root]);cursor=sim.events.head
	if not sim.abilities.begin(root,BASIC,0,sim.clock.tick):
		check(false,"a second separate emergence starts")
		return
	sim.pool.root_until[root]=sim.pool.windup_until[root]+30
	release(sim,root)
	check(Vector2(sim.pool.xz[root*2],sim.pool.xz[root*2+1])==landed and sim.pool.sequence_step[root]==0 and not sim.events.read_since(cursor).any(func(e):return e.kind in [Events.Kind.HIT,Events.Kind.RELEASE]),"native late root refuses landing without partial travel, remote impact or new lash")


func test_seamroot_followup_seek()->void:
	var sim:=make_sim()
	var body:=add_mob(sim,"seamroot",Vector2.ZERO)
	# add_mob uses the standalone training floor-zero all-unlocks fixture.
	# Match the ordinary base-only adapter, which explicitly returns 0.
	sim.pool.mutations[body]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	var at:=Vector2(0,7.2)
	place_player(sim,at,[body])
	var first:=false
	for _i in 420:
		sim.tick()
		if sim.pool.windup_until[body]>0:
			first=sim.pool.windup_attack[body]==BASIC;break
	if not first:
		var point:=Vector2(sim.pool.xz[body*2],sim.pool.xz[body*2+1])
		print("SEAM native first diagnostic ",{"body":point,"player":at,"distance":point.distance_to(at),"ready":sim.rules.attack_ready(body,BASIC,sim.clock.tick),"reach":sim.abilities.in_reach(body,BASIC,0),"sees":sim.perception.sees(body,0),"knows":sim.perception.knows(body,0),"engaged":sim.pool.engaged[body],"behaviour":sim.pool.behaviour[body],"manoeuvre":sim.pool.manoeuvre[body],"command":sim.locomotion.commands.slice(body*7,body*7+7),"route":sim.locomotion.world.line_clear(point.x,point.y,at.x,at.y,.34),"clearance":sim.locomotion.world.clearance(at.x,at.y),"windup":sim.pool.windup_until[body]})
	check(first and sim.abilities.in_reach(body,BASIC,0),"real native first approach enters a long legal emergence range")
	if not first:return
	release(sim,body)
	var mark:=Vector2(sim.pool.xz[body*2],sim.pool.xz[body*2+1])
	place_player(sim,mark+Vector2(4,0),[body])
	var ready:int=sim.pool.ready_at[body]
	while sim.clock.tick<ready-1:sim.tick()
	check(Vector2(sim.pool.xz[body*2],sim.pool.xz[body*2+1]).distance_to(mark)<.05,"native successful landing holds its full recovery even if the target moves")
	var locked:=false
	for _i in 420:
		sim.tick()
		if sim.pool.windup_until[body]>0:
			locked=sim.pool.windup_attack[body]==SPECIAL;break
	check(locked and sim.abilities.in_reach(body,SPECIAL,0),"real native decision/executor seek enters the legal close arc rather than stopping just outside reach")


func test_coilpod_lashes() -> void:
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var pod:=add_mob(sim,"hollowback",Vector2.ZERO)
	sim.pool.mutations[pod]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	var closed:=sim.damage_mob(pod,6.0)
	sim.pool.armour[pod]=1
	check(is_equal_approx(sim.status.scale_damage(pod,8.0,sim.clock.tick),8.0*sim.status.armour_ratio*sim.status.armour_ratio),"normal Bark and closed plates are independent defenses")
	sim.pool.armour[pod]=0
	place_player(sim,Vector2(0,1.8),[pod])
	check(not sim.rules.attack_ready(pod,SPECIAL,sim.clock.tick),"unreleased first beat cannot select the right lash")
	var cursor:=sim.events.head
	if not sim.abilities.begin(pod,BASIC,0,sim.clock.tick):
		check(false,"Coilpod first legal directed lash")
		return
	check(is_equal_approx(closed,6.0*sim.status.armour_ratio) and is_equal_approx(sim.damage_mob(pod,6.0),6.0)
		and sim.pool.armour[pod]==0,"closed shell protects but open wind-up does not use a permanent armor bit")
	sim.pool.armour[pod]=1
	check(is_equal_approx(sim.status.scale_damage(pod,8.0,sim.clock.tick),8.0*sim.status.armour_ratio),"opening shell preserves independent Bark armor")
	sim.pool.armour[pod]=0
	sim.party.set_player(1,Vector2(.4,1.6),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(0,-1.6),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(0,2.8),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"left lash has a real warning before contact")
	release(sim,pod)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==2 and hits.all(func(e):return e.a in [0,1] and e.slot==pod and e.tick==sim.clock.tick and e.value>0.0),"left lash affects both frontal lives and excludes the rear/outside lives")
	var recovered:int=sim.pool.ready_at[pod]
	var deadline:int=sim.pool.cooldown_until[pod*sim.pool.attacks+BASIC]
	check(deadline>recovered and not sim.rules.attack_ready(pod,SPECIAL,sim.clock.tick) and sim.pool.sequence_step[pod]==1 and is_equal_approx(sim.damage_mob(pod,6.0),6.0),"independent exposed recovery gates automatic immediate second strike")
	advance(sim,recovered-sim.clock.tick)
	check(is_equal_approx(sim.damage_mob(pod,6.0),closed),"closed shell returns on exact recovery deadline before next windup")
	place_player(sim,Vector2(-1.8,0),[pod])
	var batch=sim._awake_batch
	batch.prepare(PackedInt32Array([pod]))
	sim.rules.build_masks(batch,sim.clock.tick);sim.brain.decide(batch)
	check(not sim.rules.attack_ready(pod,BASIC,sim.clock.tick) and int(batch.intents[Contract.Head.BEHAVIOUR])==sim.contract.id("ability_3"),"native scripted controller selects the distinct right lash during left cooldown")
	cursor=sim.events.head
	if not sim.abilities.begin(pod,SPECIAL,0,sim.clock.tick):
		check(false,"fresh separately aimed right lash")
		return
	sim.party.set_player(1,Vector2(-1.6,.4),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(0,1.6),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(-2.8,0),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"right lash warns independently, not a delayed first sector")
	release(sim,pod)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	var other_deadline:int=sim.pool.cooldown_until[pod*sim.pool.attacks+SPECIAL]
	check(hits.size()==2 and hits.all(func(e):return e.a in [0,1] and e.slot==pod and e.tick==sim.clock.tick and e.value>0.0)
		and sim.pool.xz[pod*2]==0.0 and sim.pool.xz[pod*2+1]==0.0,"right lash resolves newly aimed geometry with no movement or rear contact")
	check(sim.pool.cooldown_until[pod*sim.pool.attacks+BASIC]==deadline and other_deadline>sim.pool.ready_at[pod] and sim.pool.sequence_step[pod]==0,"separate real slot deadlines persist and success returns to first beat")
	advance(sim,maxi(0,deadline-sim.clock.tick))
	advance(sim,maxi(0,sim.pool.ready_at[pod]-sim.clock.tick))
	place_player(sim,Vector2(0,1.8),[pod])
	var next_left:=sim.abilities.begin(pod,BASIC,0,sim.clock.tick)
	check(next_left,"fresh left after pair")
	if next_left:
		sim.abilities.interrupt(pod,60,sim.clock.tick)
		check(sim.pool.sequence_step[pod]==0 and not sim.rules.attack_ready(pod,SPECIAL,sim.clock.tick) and is_equal_approx(sim.damage_mob(pod,6.0),closed),"interrupt closes without fabricated recovery opening or second beat")


func test_thornweft_runner_sections() -> void:
	const Runner=preload("res://mob_sim/abilities/runner_path.gd")
	var sim:=make_sim()
	sim.abilities.resolve_hits=true
	var weft:=add_mob(sim,"spore_widow",Vector2.ZERO)
	sim.pool.mutations[weft]&=~(Species.UNLOCK_SIGNATURE|Species.UNLOCK_COUNTER)
	place_player(sim,Vector2(0,3.7),[weft])
	var cursor:=sim.events.head
	if not sim.abilities.begin(weft,BASIC,0,sim.clock.tick):
		check(false,"Thornweft legal continuous path locks")
		return
	place_player(sim,Vector2(0,.9),[weft])
	sim.party.set_player(1,Vector2(0,2.35),Vector2.ZERO,100,100)
	sim.party.set_player(2,Vector2(0,3.6),Vector2.ZERO,100,100)
	sim.party.set_player(3,Vector2(1.2,0),Vector2.ZERO,100,100)
	advance(sim,1)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"full warning has no early damage")
	release(sim,weft)
	var released:=sim.clock.tick
	check(sim.abilities.hazards.size()==1 and sim.pool.runner_phase[weft]==1 and sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).is_empty(),"one captured path begins spreading without an instant whole-path hit")
	if sim.abilities.hazards.size()!=1:return
	var field=sim.abilities.hazards[0]
	check(field.runner.path.size()==13 and field.runner.path[0]==Vector2.ZERO and field.runner.path[-1].distance_to(Vector2(0,3.7))<.01,"actual straight path and locked original aim")
	advance(sim,12)
	var hits:=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==1 and hits[0].a==0,"only the advancing front's first actual contact hits")
	advance(sim,17)
	sim.party.set_player(3,Vector2(0,.05),Vector2.ZERO,100,100)
	advance(sim,released+54-sim.clock.tick)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==3 and hits.all(func(e):return e.a in [0,1,2]) and field.runner.contacts.size()==3,"continuous advancing contact hits each living participant once, no retroactive hit behind front")
	advance(sim,released+54+59-sim.clock.tick)
	check(sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==3,"settled path waits for its shared global pulse")
	advance(sim,1)
	hits=sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT)
	check(hits.size()==7 and is_equal_approx(float(hits.back().value),1.0),"one settled pulse reaches every current occupant at the weaker authored damage")
	advance(sim,released+213-sim.clock.tick)
	check(sim.abilities.hazards.is_empty() and sim.events.read_since(cursor).filter(func(e):return e.kind==Events.Kind.HIT).size()==7,"retraction is non-damaging and expiry clears the full path")
	for pattern in [1,2]:
		advance(sim,maxi(int(sim.pool.ready_at[weft]),int(sim.pool.cooldown_until[weft*sim.pool.attacks+BASIC]))-sim.clock.tick)
		place_player(sim,Vector2(0,3.7),[weft])
		if not sim.abilities.begin(weft,BASIC,0,sim.clock.tick):
			check(false,"next real runner pattern admission");return
		release(sim,weft)
		var current=sim.abilities.hazards[0]
		var sample:=6 if pattern==1 else 3
		check(Runner.valid_path(current.runner.path,Vector2.ZERO,Vector2(0,3.7),pattern,3.7,weft%2==1) and absf(current.runner.path[sample].x)>0.1,"actual distinct %s runner pattern" % Runner.PATTERNS[pattern])
		advance(sim,int(current.until)-sim.clock.tick)
	check(sim.pool.runner_phase[weft]==0,"accepted patterns cycle without a new policy head")

## Elites use their species' kit with configured size bonuses. The regular
## Brambleknot roll has a fixed swept width; Wickerthorn retains a sector bonus.
func test_elite_kit() -> void:
	var sim := make_sim()
	var plain := add_mob(sim, "thornmaw", Vector2(0, 0))
	var request := Pool.Spawn.new()
	request.species = sim.species.ids.find("thornmaw")
	request.at = Vector2(4, 0)
	request.hp = 60.0
	request.damage = 2.0
	request.flags = Pool.FLAG_ELITE | Pool.FLAG_LEADER
	var elite := sim.spawn(request)
	place_player(sim, Vector2(0, 2), [plain, elite])
	var radii := []
	for slot in [plain, elite]:
		var release = sim.abilities.preview(slot, BASIC, 0)
		release.build(sim.species.tables, sim.locomotion.world, 0.0, sim.pool.flags[slot] & Pool.FLAG_ELITE != 0, false)
		radii.append(release.areas[0].radius)
	check(sim.pool.is_leader(elite) and radii[1] > radii[0], "Wickerthorn has an authored elite sector radius bonus (%.2f against %.2f)" % [radii[1], radii[0]])


func test_sustained_pollen()->void:
	const Pollen=preload("res://mob_sim/abilities/sustained_support.gd")
	const Party=preload("res://mob_sim/mob_party.gd")
	var sim:=make_sim(8)
	var flower:=add_mob(sim,"bellcap",Vector2.ZERO,60.0,Pollen.Strain.MOVEMENT)
	var second:=add_mob(sim,"bellcap",Vector2(-1.2,0),60.0,Pollen.Strain.MOVEMENT)
	var recovery:=add_mob(sim,"bellcap",Vector2(0,1.5),60.0,Pollen.Strain.RECOVERY)
	var slow:=add_mob(sim,"bellcap",Vector2(0,-1.5),60.0,Pollen.Strain.SLOW)
	var fighter:=add_mob(sim,"graft_thief",Vector2(1.0,0))
	place_player(sim,Vector2(2,0),[fighter,flower])
	sim.party.set_player(1,Vector2(6,0),Vector2.ZERO,100,100)
	sim.abilities.refresh_support()
	check(sim.abilities.support.fields.size()==4 and sim.pool.support_rooted[flower]!=0,"all four actual field sources plant only with a living fighter in range")
	check(is_equal_approx(sim.pool.support_move[fighter],Catalog.HASTE_SPEED_SCALE) and sim.pool.support_move[flower]==1.0 and sim.pool.haste_until[fighter]==0,"overlapping movement fields do not stack or manufacture legacy timers")
	var base_speed:=sim.pool.speed[fighter]
	var projected:=0.0
	for _i in 300:projected=sim.locomotion.effective_speeds(sim.clock.tick)[fighter]
	check(is_equal_approx(projected,base_speed*Catalog.HASTE_SPEED_SCALE) and sim.pool.speed[fighter]==base_speed,"300 consecutive speed projections never mutate authoritative base speed or compound the multiplier")
	check(is_equal_approx(sim.pool.support_recovery[fighter],Pollen.RECOVERY_SCALE),"independent recovery field coexists with movement field")
	check(is_equal_approx(sim.party.field_slow(0),.6) and sim.party.field_slow(1)==1.0 and is_equal_approx(sim.party.stats[Party.Stat.SPEED_SCALE],.6),"slow is player-local and published in the existing movement observation")
	check(not sim.rules.attack_ready(flower,BASIC,sim.clock.tick) and not sim.abilities.begin(flower,BASIC,0,sim.clock.tick),"passive Pollenveil cannot start the old timed chant")
	var at:=sim.pool.species[fighter]*Species.ATTACKS+BASIC
	var now:=sim.clock.tick
	check(sim.abilities.begin(fighter,BASIC,0,now) and sim.pool.windup_until[fighter]==now+sim.species.attack_windup[at],"recovery field never shortens actual wind-up")
	var due:=sim.pool.windup_until[fighter]
	while sim.clock.tick<due:
		sim.clock.advance();sim.abilities.refresh_support();sim.abilities.tick_windups(sim.clock.tick)
	check(sim.pool.ready_at[fighter]==due+roundi(sim.species.attack_recovery[at]*Pollen.RECOVERY_SCALE),"actual release uses shorter captured recovery")
	sim.damage_mob(flower,1000.0)
	sim.abilities.refresh_support()
	check(is_equal_approx(sim.pool.support_move[fighter],Catalog.HASTE_SPEED_SCALE) and sim.pool.support_rooted[second]!=0,"remaining overlapping living source retains its effect")
	sim.damage_mob(second,1000.0)
	sim.abilities.refresh_support()
	check(sim.pool.support_move[fighter]==1.0 and is_equal_approx(sim.pool.support_recovery[fighter],Pollen.RECOVERY_SCALE),"loss of last movement source stops only movement haste")
	sim.locomotion.snap(fighter,Vector2(8,0))
	sim.abilities.refresh_support()
	check(sim.pool.support_rooted[recovery]==0 and sim.pool.support_rooted[slow]==0 and sim.pool.support_recovery[fighter]==1.0 and sim.party.field_slow(0)==1.0,"last escort leaving immediately removes root, field and recipient bonuses")
	var from:=sim.abilities.support.point(recovery)
	for step in 15:
		sim.abilities.refresh_support();sim.executors.run(sim.clock.tick+step+1);sim.locomotion.step(sim.clock.tick+step+1)
		sim.abilities.constrain_support()
	check(sim.abilities.support.point(recovery).distance_to(Vector2(8,0))<from.distance_to(Vector2(8,0)),"unplanted flower seeks actual outside escort through locomotion")
	sim.damage_mob(fighter,1000.0)
	sim.abilities.refresh_support();sim.executors.run(sim.clock.tick)
	check(sim.abilities.support.fields.is_empty() and sim.locomotion.is_holding(recovery) and not sim.rules.attack_ready(recovery,3,sim.clock.tick),"no escort does not invent a damage attack or persistent field")


## A trail is a charge: the retained legacy signature hits along its lane and at its landing,
## and leaves its ember spots behind for the hazard.
func test_trail_charge() -> void:
	var sim := make_sim()
	var hart := add_mob(sim, "ashen_hart", Vector2(0, 0))
	place_player(sim, Vector2(0, 5), [hart])
	var release = sim.abilities.preview(hart, SIGNATURE, 0)
	release.landing = release.aim
	release.build(sim.species.tables, sim.locomotion.world, 0.0, false, false)
	check(release.hits(Vector2(0.3, 2.5), sim.locomotion.world), "the Ashen Hart's charge hits along its lane")
	check(not release.hits(Vector2(3.0, 2.5), sim.locomotion.world), "the charge misses well to the side")
	check(release.points.size() >= 2, "the charge still leaves its ember spots (%d)" % release.points.size())
