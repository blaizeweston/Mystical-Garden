extends SceneTree
const Case=preload("res://tests/support/orchard_case.gd")
const Rules=preload("res://orchard_moves.gd")
const Fight=preload("res://orchard_fight.gd")
const Hazards=preload("res://orchard_hazards.gd")
const Clock=preload("res://combat_clock.gd")
const Lair=preload("res://boss_lair_fights.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Conditions=preload("res://player_hit_conditions.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->bool:
	if not ok:failed=true;printerr("FAIL Orchard solo: ",detail)
	else:print("PASS ",detail)
	return ok

func run()->void:
	if not Case.isolated("orchard_live"):printerr("FAIL: disposable validation profile required");quit(1);return
	var game:Node=load("res://world.tscn").instantiate()
	var base:="user://release-fixtures/orchard-"+Crypto.new().generate_random_bytes(8).hex_encode()
	game.progress.path=base+".garden";game.local_character.path=base+".character";game.guest_character.path=base+".guest";game.settings_path=base+".settings"
	root.add_child(game);game.set_process(false);game.set_physics_process(false)
	Clock.begin_stepped(26000)
	exercise(game)
	Clock.end_stepped();game.free()
	if not failed:print("PASS: ordinary Orchard floor, uncommitted walking, circular spin and timed dodge, sequential waves and rocks, permanent cage, tendrils, actual weapon victory and rewards")
	quit(1 if failed else 0)

func pulse_visible(game:Node,number:int,seconds:float)->bool:
	var poses:=preload("res://enemy_attack.gd").poses(game.attack_hints_snapshot())
	var cue:Dictionary=poses.get(-1,{})
	return cue.get("mode")=="orchard_wave_small" and cue.get("pulse")==number and absf(cue.elapsed-seconds)<.02

func exercise(game:Node)->void:
	if not check(Case.start(game),"ordinary seeded boss selection admits the walking grove, not generic escorts"):return
	var actor:Dictionary=game.players[1]
	var origin:Vector3=game.tactics.position
	actor.pos=Case.at_range(game,origin,11.2,Vector3.FORWARD)
	var moves:int=game.tactics.boss_moves
	Case.advance(game,Clock.now()+1000)
	if not check(actor.pos.is_finite() and game.tactics.position.distance_to(origin)>.65 and game.tactics.boss_moves==moves and not game.tactics.winding_up and game.enemy_hazards.is_empty() and Case.hp(actor)==100,"continuous approach without a tell, damage, or attack count"):return
	var walked:Vector3=game.tactics.position
	game.tactics.rooted_until=Clock.now()+400
	if not check(not Fight.walk_toward(game,actor.pos,.1,Clock.now()) and game.tactics.position==walked,"rooted locomotion cannot advance"):return
	game.tactics.rooted_until=0;game.tactics.stagger_until=Clock.now()+400
	Case.advance(game,Clock.now()+200)
	if not check(game.tactics.position==walked,"stagger pauses ordinary locomotion"):return
	if not check(Case.lock(game,"orchard_spin"),"walking settles into a committed circular spin"):return
	var plan:Dictionary=game.tactics.memory.lair_plan
	var target:Vector3=plan.origin
	actor.pos=Case.at_range(game,target,3.6,Vector3.BACK)
	Case.advance(game,int(plan.began)+800)
	if not check(game.tactics.position.is_equal_approx(target) and plan.span==TAU and plan.radius==Rules.SPIN_RADIUS and plan.inner==0.0 and Lair.covered(plan,actor.pos),"body stops and circular warning covers actual reach"):return
	Case.advance(game,game.tactics.strike_at)
	if not check(game.tactics.position.is_equal_approx(target) and not Case.on_recovery(game) and Case.hp(actor)<100,"committed low spin hits before the brake opening"):return
	if not check(game.combat_events.any(func(e):return e.kind=="enemy_release" and e.shape=="orchard_spin" and is_equal_approx(float(e.reach),Rules.SPIN_RADIUS)),"one full-radius spin contact receipt, not an expanding damage wave"):return
	Case.advance(game,Clock.now()+Rules.SPIN_BRAKE_MS+20)
	if not check(Case.on_recovery(game),"brake and replant expose melee recovery"):return
	# Normal queued spear contact during the real punish window.
	actor.pos=Case.at_range(game,game.tactics.position,4.1,Vector3.FORWARD)
	if not check(Case.strike(game,1,-1),"legal Warden spear reaches the body edge and punishes recovery"):return
	actor.pos=Case.at_range(game,game.tactics.position,6.0,Vector3.FORWARD);Case.reset_hp(actor)
	if not check(Case.lock(game,"orchard_slam"),"opening single root slam selected by normal boss rotation"):return
	var cast:int=game.tactics.strike_at
	origin=game.tactics.memory.lair_plan.origin
	actor.pos=Case.at_range(game,origin,6.0,Vector3.FORWARD)
	var before:=Case.hp(actor)
	Case.advance(game,cast)
	var wave:=Case.wave(game,"heavy")
	if not check(not wave.is_empty() and wave.wave.front<3.0 and Case.hp(actor)==before,"slam releases the actual traveling front, not instant whole-disc damage"):return
	Case.advance(game,cast+300)
	if not check(Case.hp(actor)==before,"distant target has reaction time before crest"):return
	Case.advance(game,cast+650)
	var after:=Case.hp(actor)
	if not check(after<before and wave.wave.contacts.size()==1,"crest causes one accepted contact at the real travel time"):return
	Case.advance(game,cast+Rules.HEAVY_WAVE.duration+60)
	if not check(Case.hp(actor)==after and Case.on_recovery(game),"passed crest cannot hit the same life twice; real melee window follows"):return
	actor.pos=Case.at_range(game,game.tactics.position,4.8,Vector3.FORWARD);Case.reset_hp(actor)
	if not check(Case.lock(game,"orchard_spin"),"opening spin is selected near the grove"):return
	plan=game.tactics.memory.lair_plan
	if not check(is_equal_approx(float(plan.span),TAU) and Lair.covered(plan,actor.pos),"full circle matches actual threatened player"):return
	var route:=Lair.escape(game,plan,actor.pos,Clock.now())
	if not check(route.is_finite() and Case.walk(game,1,route,game.tactics.strike_at),"ordinary walking reaches an unmarked route during the tell"):return
	Case.advance(game,game.tactics.strike_at)
	Case.advance(game,Clock.now()+Rules.SPIN_BRAKE_MS+20)
	if not check(Case.hp(actor)==100 and Case.on_recovery(game),"leaving the circular warning avoids the actual strike"):return
	# A deliberately timed dodge crosses behind the second real traveling crest.
	actor.pos=Case.at_range(game,game.tactics.position,6.0,Vector3.FORWARD)
	if not check(Case.lock(game,"orchard_slam"),"second opening slam"):return
	origin=game.tactics.memory.lair_plan.origin;cast=game.tactics.strike_at
	actor.pos=Case.at_range(game,origin,6.0,Vector3.FORWARD);Case.reset_hp(actor)
	Case.advance(game,cast+350)
	wave=Case.wave(game,"heavy")
	if not check(not wave.is_empty() and float(wave.wave.front)<6.0 and float(wave.wave.front)>4.7,"crest approaches dodge point"):return
	if not check(Case.dodge(game,1,origin) and Vector3(actor.pos).distance_to(origin)<float(wave.wave.front),"actual dodge moves behind the crest before contact"):return
	var dodge_hp:=Case.hp(actor)
	Case.advance(game,cast+Rules.HEAVY_WAVE.duration+70)
	if not check(Case.hp(actor)==dodge_hp and dodge_hp==100,"timed ordinary dodge evades the wave without manufactured invulnerability (before=%s after=%s contacts=%s)"%[dodge_hp,Case.hp(actor),wave.wave.contacts]):return
	var max_hp:int=game.encounter_health()
	if not check(Case.hit_to(game,1,floori(float(max_hp)*.63)),"applied HP crosses existing 65% threshold"):return
	actor.pos=Case.at_range(game,game.tactics.position,4.9,Vector3.FORWARD)
	if not check(Case.lock(game,"orchard_spin") and game.tactics.boss_phase==1,"middle phase preserves the mobile spin"):return
	plan=game.tactics.memory.lair_plan
	if not check(float(plan.span)==TAU and float(plan.radius)==Rules.SPIN_RADIUS,"middle spin retains the measured circular footprint"):return
	actor.pos=Lair.escape(game,plan,actor.pos,Clock.now());Case.advance(game,game.tactics.strike_at);Case.reset_hp(actor)
	actor.pos=Case.at_range(game,game.tactics.position,10.0,Vector3.FORWARD)
	if not check(Case.lock(game,"orchard_slam"),"middle slam enters sequence naturally"):return
	cast=game.tactics.strike_at;origin=game.tactics.memory.lair_plan.origin
	if not check(game.attack_hints_snapshot().any(func(h):return h.get("pose","")=="orchard_slam_small" and h.pulse==1),"first root pulse selects its presentation pair in the tell"):return
	Case.advance(game,cast)
	if not check(game.attack_hints_snapshot().any(func(h):return h.get("pose","")=="orchard_wave_small" and h.pulse==1),"first small contact retains the warned root pair"):return
	var waves:Array=game.enemy_hazards.filter(func(entry):return entry.get("kind")==Hazards.WAVE_KIND)
	if not check(waves.size()==4 and waves[0].profile=="small" and waves[1].activate-waves[0].activate==Rules.SMALL_DELAYS_MS[1] and waves[2].activate-waves[0].activate==Rules.SMALL_DELAYS_MS[2] and waves[3].profile=="finisher" and waves[3].activate-waves[0].activate==Rules.FINISHER_DELAY_MS and float(waves[3].radius)>float(waves[0].radius),"three independently timed smaller waves followed by a distinct heavy finisher"):return
	cast=int(waves[0].activate)
	actor.pos=Case.at_range(game,origin,7.6,Vector3.LEFT)
	Case.advance(game,cast+Rules.SMALL_DELAYS_MS[1]-350)
	if not check(pulse_visible(game,2,-.35),"second lift follows its own scheduled wave clock"):return
	Case.advance(game,cast+Rules.SMALL_DELAYS_MS[1]+30)
	if not check(pulse_visible(game,2,.03),"second strike follows the second release"):return
	var rocks:=Case.rockfall(game)
	if not check(rocks.size()==1 and rocks[0].point.is_equal_approx(actor.pos) and int(rocks[0].activate)>Clock.now(),"aftershock samples the actual retreat and commits its delayed landing"):return
	var rock:Dictionary=rocks[0]
	var mark:Vector3=rock.point
	if not check(game.attack_hints_snapshot().any(func(h):return h.role=="orchard_rockfall" and h.to==Fight.point(mark)),"rock in flight exposes a separate fixed landing warning"):return
	var pre_rock:=Case.hp(actor)
	Case.advance(game,int(rock.activate)-40)
	# The earlier traveling wave can cause damage; this isolates the actual
	# independently scheduled landing from its post-hit grace interval.
	actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace();pre_rock=Case.hp(actor)
	Case.advance(game,int(rock.activate)+20)
	if not check(Case.hp(actor)<pre_rock and not game.enemy_hazards.has(rock),"rock contacts once at touchdown, not on placement"):return
	Case.reset_hp(actor);actor.pos=Case.at_range(game,origin,5.9,Vector3.BACK)
	Case.advance(game,cast+Rules.SMALL_DELAYS_MS[2]-350)
	if not check(pulse_visible(game,3,-.35),"third lift survives the intervening rockfall"):return
	Case.advance(game,cast+Rules.SMALL_DELAYS_MS[2])
	if not check(pulse_visible(game,3,.0),"third strike follows the third release"):return
	Case.advance(game,cast+Rules.FINISHER_DELAY_MS-80)
	if not check(not Case.wave(game,"finisher").started,"large finisher remains delayed after the small sequence"):return
	Case.advance(game,cast+Rules.FINISHER_DELAY_MS+160)
	if not check(Case.wave(game,"finisher").started,"actual final crest starts at its committed time"):return
	Case.advance(game,cast+Rules.FINISHER_DELAY_MS+Rules.HEAVY_WAVE.duration+50)
	Case.reset_hp(actor)
	if not check(Case.hit_to(game,1,floori(float(max_hp)*.29)),"actual applied HP crosses final threshold"):return
	actor.pos=Vector3(0,0,-21.0)
	if not check(Case.lock(game,"orchard_cage_rise",8000),"grove drags toward the arena's central anchor before final transition"):return
	if not check(game.tactics.boss_phase==1 and game.battlefield.inside_floor(actor.pos,.34) and game.attack_hints_snapshot().any(func(h):return h.role=="orchard_cage_rise" and h.radius==Rules.CAGE_RADIUS),"old perimeter remains usable while future inner wall is warned"):return
	var old:Vector3=actor.pos
	Case.advance(game,int(game.tactics.memory.lair_plan.began)+roundi(float(game.tactics.memory.lair_plan.windup)*.75))
	if not check(Vector3(actor.pos).length()<old.length()-2.0 and game.tactics.boss_phase==1 and game.battlefield.orchard_cage_radius>Rules.CAGE_RADIUS and Case.hp(actor)==100,"actual closing wall carries an idle perimeter player inward before permanent closure"):return
	Case.advance(game,game.tactics.strike_at)
	if not check(game.tactics.boss_phase==Rules.CAGED_PHASE and game.tactics.position==Vector3.ZERO and not game.battlefield.inside_floor(old,.34) and not game.battlefield.occupied(actor.pos,.34) and Case.hp(actor)==100,"late player is safely brought inside, no transition damage; real arena shrinks"):return
	var slots:=Case.wall_slots(game)
	if not check(slots.size()==3 and game.battlefield.connected() and Fight.valid_saved(game),"three destructible tendril bodies and connected final play surface"):return
	var wall:Dictionary=game.encounter.scout(slots[0]);var wall_pos:Vector3=wall.pos
	actor.pos=wall_pos.normalized()*3.7
	if not check(Case.lock(game,"root_sweep"),"anchored phase still chooses tree sweep"):return
	plan=game.tactics.memory.lair_plan
	if not check(float(plan.span)==Rules.FINAL_SWEEP_SPAN and plan.radius==Rules.FINAL_SWEEP_RADIUS and plan.windup<2050,"shorter anchored directional sweep matches the new root reach"):return
	actor.pos=wall_pos.move_toward(Vector3.ZERO,4.5)
	Case.advance(game,game.tactics.strike_at)
	if not check(Case.wall_slots(game).any(func(slot):return int(game.encounter.scout(slot).windup)>0),"inward wall lash commits during the boss recovery"):return
	var active_slot:int=Case.wall_slots(game).filter(func(slot):return int(game.encounter.scout(slot).windup)>0)[0]
	var lash:Dictionary=game.encounter.scout(active_slot).attack
	var lash_due:int=game.encounter.scout(active_slot).windup
	if not check(game.attack_hints_snapshot().any(func(h):return h.get("actor",-1)==active_slot and h.get("pose","")=="orchard_wall" and h.span==Rules.WALL_SPAN),"wall warning exactly matches inward lash footprint"):return
	actor.pos=lash.from.move_toward(Vector3.ZERO,Rules.WALL_REACH-1.0);actor[Conditions.STATE]=actor[Conditions.STATE].clear_grace();before=Case.hp(actor)
	game._process(.016)
	var crown:MeshInstance3D=game.stage.scout_models[active_slot].model
	if not check(float(crown.material_override.get_shader_parameter("beat"))<0.,"wall winds up from the committed tell"):return
	Case.advance(game,lash_due)
	game._process(.016)
	if not check(absf(float(crown.material_override.get_shader_parameter("beat")))<.02 and crown.get_node("LoosenedEarth").visible,"full lash and dirt contact coincide with actual hit"):return
	if not check(Case.hp(actor)<before,"actual wall lash damages its marked target"):return
	Case.reset_hp(actor);actor.pos=wall_pos.move_toward(Vector3.ZERO,2.5)
	var reward_count:int=game.wild_item_drops.size();var kill_count:int=game.encounter_kill_records.size()
	# Fire an ordinary queued spear; the remaining damage is a focused
	# deterministic lethal contact through the same accepted owner.
	if not check(Case.strike(game,1,slots[0]),"tendril is independently targetable by normal spear contacts"):return
	game._process(.016)
	Outgoing.hit_world(game,1,slots[0],actor.pos,{"affinity_hp":game.encounter.hp(slots[0]),"damage":0.0,"knockback":3.0},Clock.now())
	if not check(not game.encounter.alive(slots[0]) and game.encounter.position(slots[0])==wall_pos and Case.wall_slots(game).size()==2 and game.wild_item_drops.size()==reward_count and game.encounter_kill_records.size()==kill_count,"destroyed wall remains gone, anchored and no collectible reward or familiarity"):return
	game._process(.016)
	if not check(game.stage.terrain.has_node("TornOrchard/WitheringWood") and game.stage.terrain.has_node("OrchardRootCage") and not game.stage.support_models[slots[0]].visible,"only the cut root wilts after a lethal hit"):return
	# Both native push and Bramble Rebound leave the central anchor intact.
	actor.pos=Vector3(0,0,-4.0);var locked:Vector3=game.tactics.position
	Outgoing.hit_world(game,1,-1,actor.pos,{"affinity_hp":1,"damage":0.0,"knockback":10.0},Clock.now())
	if not check(game.tactics.position==locked,"final root ball cannot be displaced by a player hit"):return
	if not check(Case.lock(game,"orchard_slam"),"anchored boss still starts a full slam sequence"):return
	cast=game.tactics.strike_at;Case.advance(game,cast)
	if not check(game.tactics.position==Vector3.ZERO and not Case.wave(game,"finisher").is_empty() and Case.wall_slots(game).size()==2,"anchored sequence retains destruction without reproducing tendril"):return
	Case.reset_hp(actor);actor.pos=Vector3(0,0,-7)
	Case.advance(game,cast+int(Rules.SMALL_DELAYS_MS[1])+20)
	var falling:=Case.rockfall(game)
	if not check(not falling.is_empty(),"final sequence commits delayed rockfall"):return
	var landing:int=falling[0].activate
	var retreat:=Fight.rock_escape(game,actor.pos,falling,landing-Rules.ROCK_DELAY_MS)
	if not check(retreat.is_finite() and Case.walk(game,1,retreat,landing-40),"actual movement can reach certified rockfall retreat before impact"):return
	Case.advance(game,landing-20);before=Case.hp(actor)
	Case.advance(game,landing+40)
	if not check(Case.hp(actor)==before,"safe retreat receives no rockfall contact"):return
	Case.advance(game,cast+Rules.FINISHER_DELAY_MS+Rules.HEAVY_WAVE.duration+60)
	Case.reset_hp(actor);actor.pos=Vector3(0,0,-4.0)
	# Keep outside the sweep after a slam. Wait for a real ranged decision.
	actor.pos=Vector3(5.65,0,-.75)
	if not check(Case.lock(game,Rules.FURROW,1140),"ranged fallback interrupts consecutive anchored slams"):return
	plan=game.tactics.memory.lair_plan
	var aim:Vector3=plan.to
	if not check(Fight.valid_saved(game) and Lair.covered(plan,actor.pos) and not Lair.covered(plan,aim.normalized()*(Rules.FURROW_RADIUS+.2)) and not Lair.covered(plan,aim.normalized()*(Rules.SWEEP_INNER-.3)),"committed fan has fixed inner and outer limits"):return
	plan.span=TAU
	if not check(not Fight.valid_saved(game),"invalid saved fan span rejected"):return
	plan.span=Rules.FURROW_SPAN
	var exit:Vector3=actor.pos.rotated(Vector3.UP,.71)
	if not check(Case.walk(game,1,exit,game.tactics.strike_at-40) and not Lair.covered(plan,actor.pos) and plan.to==aim,"lateral movement clears the committed fan without retargeting"):return
	Case.advance(game,game.tactics.strike_at+70)
	if not check(Case.hp(actor)==100 and Fight.valid_saved(game) and game.attack_hints_snapshot().any(func(h):return h.role==Rules.FURROW and h.has("elapsed") and h.to==Fight.point(aim)),"missed fan bursts in the warned direction during recovery"):return
	var flank:Dictionary=game.encounter.scout(Case.wall_slots(game)[0])
	actor.pos=flank.pos-Vector3(flank.pos).normalized().rotated(Vector3.UP,1.03)*3.71
	# Wait for this particular tendril’s previous cooldown to finish.
	Case.advance(game,maxi(Clock.now(),int(flank.ready))+17)
	if not check(int(flank.windup)>0 and Fight.valid_saved(game) and Lair.covered(flank.attack,actor.pos) and (-Vector3(flank.pos)).angle_to(flank.attack.to-flank.pos)>.9,"surviving tendril turns to cover a flank before committing"):return
	game._process(.016)
	var survivor:MeshInstance3D=game.stage.scout_models[Case.wall_slots(game)[0]].model
	if not check(not game.stage.terrain.has_node("TornOrchard/WitheringWood") and absf(float(survivor.material_override.get_shader_parameter("turn")))>.9,"cut root has cleared and the next fan aims at the flank"):return
	var locked_lash:Vector3=flank.attack.to
	actor.pos=Vector3(0,0,-4.0)
	Case.advance(game,int(flank.windup)-45)
	if not check(flank.attack.to==locked_lash and not Lair.covered(flank.attack,actor.pos),"lash warning cannot follow a retreating player"):return
	Case.advance(game,int(flank.windup)+30)
	if not check(Case.hp(actor)==100,"missed lash does not hit outside the warned sector"):return
	if not check(Case.hit_to(game,1,6),"final recovery remains reachable for normal melee"):return
	if not check(Case.strike(game,1,-1) and not game.encounter.alive(-1),"actual queued spear confirms boss defeat"):return
	if not check(game.encounter.cleared() and game.tactics.boss_phase==Rules.RELEASED_PHASE and game.battlefield.inside_floor(old,.34) and Case.wall_slots(game).is_empty(),"confirmed victory retires cage and harmlessly releases surviving wall tendrils"):return
	game._process(.016)
	if not check(not game.stage.terrain.has_node("OrchardRootCage") and game.stage.terrain.has_node("TornOrchard/WitheringWood"),"retreating roots carry no arena boundary"):return
	Case.advance(game,Clock.now()+1200)
	game._process(.016)
	if not check(not game.stage.terrain.has_node("TornOrchard/WitheringWood"),"wood sinks completely on victory"):return
	game.flush_kill_rewards()
	if not check(game.encounter_kill_records.any(func(kill):return int(kill.kind)==20) and game.wild_item_drops.any(func(drop):return drop.stack.item=="boss_mystery_seed"),"ordinary boss identity and seed reward still settle"):return
