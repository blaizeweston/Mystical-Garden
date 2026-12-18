extends SceneTree
const Case=preload("res://tests/support/drowned_case.gd")
const Common=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://drowned_moves.gd")
const Fight=preload("res://drowned_fight.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Hurtbox=preload("res://enemy_hurtbox.gd")
var failed:=false
func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Drowned solo: ",detail)
	else:print("PASS ",detail)
	return ok
func run()->void:
	if not Common.isolated("drowned_live"):printerr("FAIL: disposable root required");quit(1);return
	run_case(exercise)
	if not failed:run_case(bank_pressure)
	if not failed:print("PASS: ordinary Drowned shared-health lobes, ranged pressure, route closure, final escape, crest, melee and rewards")
	quit(1 if failed else 0)

func run_case(scenario:Callable)->void:
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/basin-"+Crypto.new().generate_random_bytes(6).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(30000);scenario.call(game);Clock.end_stepped();game.free()

func exercise(game:Node)->void:
	if not check(Case.start(game) and Fight.valid_saved(game),"ordinary floor selects modern Drowned, not historical escorts"):return
	var actor:Dictionary=game.players[1];actor.pos=game.battlefield.entry
	if not check(game.battlefield.connected() and game.battlefield.generated.layout.crossings.size()==2 and game.battlefield.occupied(Vector3.ZERO,.34),"entry already contains actual water and causeways"):return
	actor.pos=Case.melee(game)
	if not check(actor.pos.is_finite() and Case.lock(game,Hazards.SWEEP,Rules.OPENING),"ordinary bank sweep against solo melee"):return
	var sweep:=Case.entry(game,Hazards.SWEEP)
	Common.advance(game,int(sweep.activate)-25)
	if not check(Hazards.covers(sweep,actor.pos) and not sweep.started and Common.hp(actor)==100,"real danger precedes contact"):return
	Common.advance(game,sweep.activate)
	if not check(Common.hp(actor)<100 and sweep.wave.contacts.size()==1,"resolved sweep contacts once"):return
	Common.reset_hp(actor)
	if not check(Common.strike(game,1,-1) and game.tactics.position==Rules.lobe(0),"ordinary queued melee hits visible lobe at the bank without displacing it"):return
	Case.recover(game);actor.pos=Vector3(7.3,0,-2.2);Common.reset_hp(actor)
	var former:Vector3=game.tactics.position;var remaining:int=game.enemy_health()
	if not check(Case.cast(game,Hazards.BREACH),"moving swell and next breach are committed"):return
	var breach:=Case.entry(game,Hazards.BREACH)
	if not check(breach.point!=former and breach.origin==former and game.tactics.position==former,"next lobe is announced before old surface relocates"):return
	actor.pos=Common.at_range(game,breach.point,2.75,Vector3.RIGHT)
	Common.advance(game,breach.activate)
	if not check(game.tactics.position==breach.point and game.enemy_health()==remaining and Common.hp(actor)<100 and breach.wave.contacts.size()==1,"new surface shares health and damaging breach resolves at warned location"):return
	Common.reset_hp(actor);actor.pos=Case.melee(game,Vector3.RIGHT)
	if not check(Common.strike(game,1,-1),"second surface also accepts actual melee"):return
	Case.recover(game);actor.pos=Vector3(10.0,0,0);Common.reset_hp(actor)
	if not check(Case.cast(game,Fight.HATCH),"bank emergence warns before minions"):return
	Common.advance(game,game.tactics.strike_at)
	if not check(Fight.minion_count(game)==2 and Fight.sites(game).is_empty(),"solo cap of two actual no-reward minions"):return
	for slot in game.encounter.scout_count():
		if not check(game.encounter.scout(slot).summoned and game.encounter.scout(slot).has("drowned_minion"),"minion owns an independent encounter life, not trophy identity"):return
	var minion:Vector3=game.encounter.position(0)
	actor.pos=Common.at_range(game,minion,2.5,Vector3.LEFT if minion.x<0 else Vector3.RIGHT);Common.reset_hp(actor)
	if not check(actor.pos.is_finite(),"minion has a legal bank approach"):return
	game.tactics.ready_at=Clock.now()+3500;Common.advance(game,Clock.now()+2500)
	if not check(Common.hp(actor)<100,"ordinary short minion attack pressures stationary player between boss casts"):return
	game.tactics.ready_at=Clock.now()
	Case.clear_minions(game);Case.recover(game)
	actor.pos=Vector3(0,0,Rules.CROSSING_Z[0]);Common.reset_hp(actor)
	if not check(Case.cast(game,Hazards.SURGE),"causeway threatens before closure"):return
	var surge:=Case.entry(game,Hazards.SURGE);var escape:=Fight.escape(game,surge,actor.pos,Rules.SURGE_WINDUP)
	if not check(escape.is_finite() and not Hazards.covers(surge,escape,.40) and game.battlefield.dash(actor.pos,escape).is_equal_approx(escape),"actual escape is possible from center of threatened causeway"):return
	Common.advance(game,int(surge.activate)-20)
	if not check(not game.battlefield.occupied(actor.pos,.34) and Common.hp(actor)==100,"old deck remains usable up to warned release"):return
	Common.advance(game,int(surge.activate)+500)
	if not check(actor.pos.x>1.0 and surge.shoved.size()==1 and surge.wave.contacts.size()==1 and game.battlefield.boss_phase==Rules.OPENING,"swept front pushes the one accepted life along the still-open deck"):return
	Common.advance(game,int(surge.until)+20)
	if not check(game.tactics.boss_phase==Rules.FLOODED and game.battlefield.occupied(Vector3(0,0,Rules.CROSSING_Z[0]),.34) and not game.battlefield.occupied(actor.pos,.40) and Common.hp(actor)<100 and surge.wave.contacts.size()==1,"surge crosses once; deck floods and caught player reaches legal bank"):return
	var north_a:=Vector3(-Rules.BANK_X,0,Rules.CROSSING_Z[1]);var north_b:=Vector3(Rules.BANK_X,0,Rules.CROSSING_Z[1])
	actor.pos=north_a;Common.reset_hp(actor)
	game.tactics.ready_at=Clock.now()+60000
	if not check(Common.walk(game,1,north_b,Clock.now()+10000),"ordinary player input walks the alternate actual causeway"):return
	game.tactics.ready_at=Clock.now();actor.pos=Vector3(0,0,Rules.CROSSING_Z[1]);Common.reset_hp(actor)
	if not check(Case.cast(game,Hazards.BREACH),"breach before holding surviving causeway"):return
	if not check(Case.lock(game,Hazards.SURGE,Rules.FLOODED,400),"camping the surviving causeway draws a counter-surge"):return
	var counter:=Case.entry(game,Hazards.SURGE)
	if not check(counter.slot==1 and Hazards.valid_saved(game) and Fight.valid_saved(game),"committed to the surviving route"):return
	Common.advance(game,int(counter.until)+25)
	if not check(counter.wave.contacts.size()==1 and counter.shoved.size()==1 and game.battlefield.boss_phase==Rules.FLOODED and game.battlefield.dash(north_a,north_b).is_equal_approx(north_b),"second surge pushes once and leaves the crossing open"):return
	actor.pos=Vector3(0,0,Rules.CROSSING_Z[1]);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,floori(game.encounter_health()*.29)) and Case.lock(game,Fight.COLLAPSE,Rules.FLOODED),"actual health threshold starts collapse warning"):return
	var retreat:=Fight.escape(game,{},actor.pos,Rules.COLLAPSE_WINDUP,true)
	if not check(retreat.is_finite() and Common.walk(game,1,retreat,game.tactics.strike_at-80),"solo melee walks out before ground collapse"):return
	var before:=Common.hp(actor);Common.advance(game,game.tactics.strike_at)
	if not check(game.tactics.boss_phase==Rules.WHIRLPOOL and game.battlefield.connected() and game.battlefield.generated.layout.crossings.is_empty() and not game.battlefield.occupied(actor.pos,.40) and Common.hp(actor)==before,"actual lake opens, vortex transition retains safe bank without bogus damage"):return
	Common.advance(game,game.tactics.strike_at)
	if not check(game.tactics.boss_phase==Rules.FINAL and game.tactics.position==Vector3.ZERO and is_equal_approx(Hurtbox.radius(game,-1),Rules.BODY_RADIUS) and Fight.valid_saved(game),"main body emerges, vortex ends, giant real footprint"):return
	actor.pos=Case.melee(game);Common.reset_hp(actor)
	if not check(actor.pos.is_finite() and Common.strike(game,1,-1),"continuous inner bank admits a real melee attack against final body edge"):return
	Case.recover(game);actor.pos=Vector3(-12.0,0,0);Common.reset_hp(actor)
	if not check(Case.cast(game,Hazards.SLAM),"large section warns the actual point of slam"):return
	var crest:=Case.entry(game,Hazards.SLAM)
	actor.pos=crest.point.normalized()*12.0
	Common.advance(game,crest.activate)
	if not check(Common.hp(actor)==100 and crest.wave.contacts.is_empty(),"outer bank is not hit before traveling crest arrives"):return
	Common.advance(game,int(crest.activate)+1100)
	if not check(Common.hp(actor)<100 and crest.wave.contacts.size()==1,"wide outward crest arrives once at real bank position"):return
	before=Common.hp(actor);Common.advance(game,int(crest.until)+25)
	if not check(Common.hp(actor)==before and crest.wave.contacts.size()==1,"crest decay cannot replay a hit"):return
	actor.pos=Vector3.LEFT*8.7;Common.reset_hp(actor)
	if not check(Case.lock(game,Hazards.EBB,Rules.FINAL,120),"normal final rotation answers the slam with undertow"):return
	var ebb:=Case.entry(game,Hazards.EBB)
	var gap:Vector3=actor.pos.rotated(Vector3.UP,deg_to_rad(24.))
	var invalid:=ebb.duplicate(true);invalid.face=Vector3.ZERO
	if not check(not Hazards.valid(invalid) and Hazards.valid_saved(game) and Fight.valid_saved(game),"undertow requires a fixed validated heading"):return
	for angle:float in Rules.EBB_ANGLES:
		var lane:Vector3=actor.pos.rotated(Vector3.UP,angle)
		if not check(Hazards.covers(ebb,lane) and Fight.escape(game,ebb,lane.normalized()*15.9,Rules.EBB_WINDUP).is_finite(),"each undertow arm covers its axis and leaves an outer escape"):return
	if not check(not Hazards.covers(ebb,gap,.45) and Common.walk(game,1,gap,ebb.activate-50),"walk between the two nearest arms at melee range"):return
	Common.advance(game,int(ebb.until)+25)
	if not check(Common.hp(actor)==100 and ebb.wave.contacts.is_empty() and Common.strike(game,1,-1),"gap stays safe for a real melee counterattack"):return
	Case.recover(game);actor.pos=Vector3(-11.7,0,0);Common.reset_hp(actor)
	if not check(Case.cast(game,Hazards.SLAM),"second final stretch and crest commitment"):return
	var avoid:=Case.entry(game,Hazards.SLAM);actor.pos=avoid.point.normalized()*11.7
	Common.advance(game,int(avoid.activate)+100)
	if not check(Common.dodge(game,1,avoid.point) and actor.pos.distance_to(avoid.point)<float(avoid.wave.front),"actual ordinary dodge crosses behind the already released crest"):return
	Common.advance(game,int(avoid.until)+35)
	if not check(Common.hp(actor)==100 and avoid.wave.contacts.is_empty(),"timed dodge avoids the actual traveling crest without changing its receipt rules"):return
	actor.pos=Case.melee(game);Common.reset_hp(actor)
	if not check(Common.hit_to(game,1,4),"near victory via ordinary outcome owner"):return
	var catalog:Dictionary=game.Enemies.get_kind(Rules.KIND);var chance:float=catalog.trophy_chance;catalog.trophy_chance=1.0
	var won:=Common.strike(game,1,-1);catalog.trophy_chance=chance
	if not check(won and game.encounter.cleared() and game.enemy_hazards.is_empty() and Fight.minion_count(game)==0,"boss defeat retires temporary hazards and surviving minions"):return
	game.flush_kill_rewards()
	var drops:Array=game.inventory_floor_snapshot(actor)
	if not check(drops.any(func(drop):return drop.item=="boss_mystery_seed") and drops.any(func(drop):return drop.item==game.Items.part_id(game.Parts.monster_part(Rules.KIND))) and game.wild_item_drops.all(func(drop):return not game.battlefield.occupied(Vector3(drop.position[0],0,drop.position[2]),.34)),"original private trophy and boss seed placed on accessible bank"):return

# Real Director choices from a bank beyond sweep range, with no forced cast.
func bank_pressure(game:Node)->void:
	if not check(Case.start(game),"ordinary bank rotation"):return
	var actor:Dictionary=game.players[1]
	var bank:=Vector3(-11.5,0,-2.2)
	actor.pos=bank
	if not check(Case.lock(game,Hazards.RAIN,Rules.OPENING,180),"stationary ranged player draws rain instead of an empty breach"):return
	var rain:=Case.entry(game,Hazards.RAIN)
	var bad:=rain.duplicate(true);bad.marks.append(Vector3.INF)
	if not check(not Hazards.valid(bad) and rain.marks==[bank] and Fight.valid_saved(game) and Hazards.valid_saved(game),"validated committed rain center"):return
	if not check(Common.walk(game,1,bank+Vector3.BACK*2.6,rain.activate-50),"walk out of the snapshot"):return
	Common.advance(game,rain.activate)
	if not check(Common.hp(actor)==100 and rain.wave.contacts.is_empty() and rain.point==bank,"rain cannot retarget a moving player"):return
	actor.pos=bank
	if not check(Case.lock(game,Hazards.LASH,Rules.OPENING,140),"long range invites a lash"):return
	var lash:=Case.entry(game,Hazards.LASH)
	var across:=Vector3.BACK*Rules.LASH_HALF
	var invalid:=lash.duplicate(true);invalid.point+=Vector3.BACK
	if not check(not Hazards.valid(invalid) and Hazards.covers(lash,bank+across*.99) and not Hazards.covers(lash,bank+across*1.01) and not Hazards.covers(lash,lash.point+Vector3.LEFT*.1),"lash sides and tip match a finite lane"):return
	var body:=preload("res://drowned_model.gd").make()
	game.add_child(body)
	var lane:Vector3=lash.point-lash.origin
	Common.advance(game,lash.launch+1000)
	var raised:=lash_sample(game,body,lash)
	if not check(raised.y>.99 and raised.z==0. and body.basis.z.is_equal_approx(lane.normalized()),"whole lobe rises before tipping toward the locked lane"):return
	Common.advance(game,lash.activate-32)
	if not check(Common.hp(actor)==100 and lash.wave.contacts.is_empty(),"no damage on the downswing"):return
	Common.advance(game,lash.activate)
	var landed:=lash_sample(game,body,lash)
	if not check(landed.z==1. and landed.y>.99 and is_equal_approx(landed.w,lane.length()),"settle keeps the exact reach on the contact frame"):return
	Common.advance(game,lash.activate+400)
	var recoil:=lash_sample(game,body,lash)
	if not check(recoil.z==1. and recoil.y<.75 and recoil.y>.05,"withdraw along the ground"):return
	Common.advance(game,lash.until+15)
	if not check(lash_sample(game,body,{})==Vector4.ZERO,"no residual deformation on the next pose"):return
	body.free()
	if not check(Common.hp(actor)<100 and lash.wave.contacts.size()==1,"lash hits a stationary outer-bank life once"):return
	Common.reset_hp(actor)
	if not check(Case.lock(game,Fight.HATCH,Rules.OPENING,130),"brood turn survives distant targeting"):return
	Common.advance(game,game.tactics.strike_at)
	if not check(Fight.minion_count(game)==2 and game.encounter.position(0).x<0 and game.encounter.position(1).x<0,"brood pressure arises on the held bank"):return
	Case.clear_minions(game)
	if not check(Case.lock(game,Hazards.SURGE,Rules.OPENING,150),"first crossing still breaks after three other casts"):return
	var surge:=Case.entry(game,Hazards.SURGE)
	Common.advance(game,surge.until+20)
	if not check(Case.lock(game,Hazards.SEEP,Rules.FLOODED,130),"flooded bank eruption follows the surge"):return
	var pool:=Case.entry(game,Hazards.SEEP)
	var exit:=Fight.escape(game,pool,bank,Rules.SEEP_WINDUP)
	if not check(pool.marks.size()==2 and exit.is_finite() and Common.walk(game,1,exit,pool.activate-20),"both seep patches allow an ordinary walk out"):return
	Common.advance(game,pool.activate+100)
	if not check(pool.wave.contacts.is_empty() and Common.hp(actor)==100,"outside both marks at eruption"):return
	if not check(Common.walk(game,1,bank,pool.until-300) and Common.hp(actor)<100,"reentering a live patch damages a late entrant"):return
	var hp:=Common.hp(actor)
	actor.pos=pool.marks[1];Common.advance(game,pool.until+15)
	if not check(pool.wave.contacts.size()==1 and Common.hp(actor)==hp and Case.entry(game,Hazards.SEEP).is_empty(),"other patch never doubles damage and both retire"):return
	actor.pos=Vector3(6.5,0,-2.2)
	if not check(Case.lock(game,Hazards.BREACH,Rules.FLOODED,90),"crossing to another lobe draws a purposeful breach"):return
	var breach:=Case.entry(game,Hazards.BREACH)
	if not check(breach.slot==1 and Hazards.covers(breach,actor.pos),"chosen right-bank lobe can actually catch the player"):return

# Use the real pose and hazard warnings together, also across the recovery handoff.
func lash_sample(game:Node,body:Node3D,entry:Dictionary)->Vector4:
	var warnings:=Fight.hints(game,Clock.now())
	if not entry.is_empty():warnings.append(Hazards.hint(entry,Clock.now()))
	var cues:=preload("res://enemy_attack.gd").poses(warnings)
	preload("res://drowned_model.gd").pose(body,cues[-1],0.,0.,Rules.OPENING)
	return body.get_meta("skin").get_shader_parameter("lash")
