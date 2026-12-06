extends RefCounted
## Two independently aimed, sequence-gated lob slots with one authoritative arrival sample.
const Framework=preload("res://enemy_framework_encounter.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Conditions=preload("res://player_hit_conditions.gd")
const Feedback=preload("res://enemy_move_feedback.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Status=preload("res://combat_status.gd")
const NativeEvents=preload("res://mob_sim/mob_events.gd")

static func step(arena:Node) -> void:
	Clock.step()
	arena.tick_enemies(1.0/60.0,Clock.now())
	arena.Bosses.tick_hazards(arena,Clock.now())

static func advance_to(arena:Node,due:int) -> void:
	while Clock.now()<due:step(arena)

static func at_range(arena:Node,origin:Vector3,avoid:Vector3=Vector3.INF,distance:=4.0) -> Vector3:
	for i in 16:
		var at:=origin+Vector3(cos(i*TAU/16.0),0,sin(i*TAU/16.0))*distance
		if avoid.is_finite() and at.distance_to(avoid)<3.0:continue
		if not arena.battlefield.occupied(at,.4) and arena.battlefield.clear_line(origin,at):return at
	return Vector3.INF

static func lock_lob(arena:Node,scout:Dictionary,expected: String="") -> bool:
	for _i in 240:
		step(arena)
		if int(scout.windup)>0:
			var capture:Dictionary=scout.get("attack",{}).get("framework_release",{})
			return capture.get("points",PackedVector2Array()).size()==1 and (expected.is_empty() or capture.get("ability","")==expected)
	return false

static func flight_hint(arena:Node) -> Dictionary:
	for hint in arena.attack_hints_snapshot():
		if hint.get("hazard_kind","")=="nightbloom_lob":return hint
	return {}

static func world_point(value:Array) -> Vector3:
	return Vector3(float(value[0]),float(value[1]),float(value[2]))

static func impact_events(arena:Node,since:int,point:Vector3) -> Array:
	return arena.combat_events.filter(func(e):
		return e.id>since and e.kind=="enemy_release" and e.shape=="spore_impact" and world_point(e.to).is_equal_approx(point) and is_equal_approx(float(e.reach),1.45))

## Simulate a delayed authoritative host sample without fabricating another
## movement or attack. The first due sample must still claim the impact.
static func skip_to(due:int) -> void:
	while Clock.now()<due:Clock.step()

static func verify(arena:Node) -> String:
	var normal:={"kind":1,"variant":""}
	Framework.mark_new(normal)
	if not Framework.marked(normal) or normal.get("framework_sequence",-1)!=0:return "ordinary Nightbloom's complete paired base admission"
	if not arena.is_practice_world() or arena.persistence_session.can_write():return "Nightbloom practice authority"
	if not arena.PracticeEncounter.entries().any(func(row):return row.type=="Enemy" and row.kind==1 and row.name=="Nightbloom"):
		return "complete Nightbloom selector label"
	arena.restore_health()
	arena.players[1].pos=Vector3.ZERO
	arena.players[1].facing=Vector3.BACK
	var spawn_error:String=arena.spawn_selection("Enemy",1,1,"Single",false)
	if not spawn_error.is_empty():return "Nightbloom real practice selector: "+spawn_error
	arena.set_physics_process(false)
	arena.set_control("attacks",true);arena.set_control("movement",false);arena.set_control("invincible",false)
	Clock.begin_stepped(20000)
	var result:=exercise(arena)
	if result.is_empty():result=verify_mana_channel(arena)
	if result.is_empty():result=verify_sequence_cancel(arena)
	Clock.end_stepped()
	arena.set_control("movement",true)
	return result

static func exercise(arena:Node) -> String:
	var scout:Dictionary=arena.encounter.scout(0)
	if scout.get(Framework.MARKER,"")!=Framework.KIT or scout.framework_sequence!=0:return "Nightbloom base marker and initial sequence"
	var player:Dictionary=arena.players[1]
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	player.pos=at_range(arena,scout.pos)
	if not player.pos.is_finite():return "reachable ranged position"
	scout.engaged=true
	if not lock_lob(arena,scout,"nightbloom_volley"):return "real scripted first lob lock"
	if scout.framework_sequence!=0:return "wind-up alone must not advance the pair"
	var captured:Array=scout.attack.patches.duplicate()
	if captured.size()!=1:return "exact one captured landing"
	var point:Vector3=captured[0]
	if not is_equal_approx(float(scout.attack.radius),1.45) or scout.attack.cue!="Spore lob" or arena.Bosses.free_hazard_slots(arena)!=31:
		return "exact warning footprint and one reserved impact"
	var hint_rows:Array=arena.attack_hints_snapshot().filter(func(h):return h.role=="artillery" and h.get("cue","")=="Spore lob")
	if hint_rows.size()!=1 or not world_point(hint_rows[0].to).is_equal_approx(point):return "actual warning projects captured landing"
	var due:int=scout.windup
	var hp:float=Vitals.current_hp(player)
	var visual:Dictionary=arena.stage.scout_models[0]
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	if visual.model.get_meta("prototype_enemy_id","")!="nightbloom":return "actual Stage selects Nightbloom"
	var cues:Dictionary=preload("res://enemy_attack.gd").poses(arena.attack_hints_snapshot())
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,true,.2,cues[0])
	var rig:Node3D=visual.model.get_node("NightbloomPresentation")
	if rig.selected_side!=0 or rig.charge_progress<0.0:return "left vine gathers spore during real wind-up"
	# Move the player after the lock and rebuild the ephemeral executor. The
	# actual landing must not shift to this new position.
	player.pos=at_range(arena,scout.pos,point)
	if not player.pos.is_finite():return "independent alternate position"
	var spent_mana:float=arena.enemy_framework.sim.pool.mana[0]
	if not is_equal_approx(spent_mana,75.0):return "actual first warning charges its native 25 mana"
	var saved_mana:Dictionary=scout.framework_mana.duplicate(true)
	scout.erase("framework_mana")
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "active mana-spending commitment without resource history must not refill"
	scout.framework_mana=saved_mana
	if not arena.enemy_framework.prepare() or scout.attack.patches!=captured:return "same committed landing after adapter rebuild"
	step(arena)
	var rebuilt_mana:float=arena.enemy_framework.sim.pool.mana[0]
	print("NIGHTBLOOM_MANA_REBUILD ",spent_mana," -> ",rebuilt_mana)
	if not is_equal_approx(rebuilt_mana,spent_mana):return "committed wind-up must not refund native mana on rebuild"
	advance_to(arena,due-20)
	if not arena.enemy_hazards.is_empty() or Vitals.current_hp(player)!=hp:return "no damage or impact before launch"
	advance_to(arena,due)
	if arena.enemy_hazards.size()!=1 or Vitals.current_hp(player)!=hp:return "one delayed impact, no launch damage"
	if scout.framework_sequence!=1:return "accepted first launch unlocks second, before its eventual hit"
	var first:Dictionary=arena.enemy_hazards[0]
	if first.point!=point or first.activate-Clock.now()!=500 or first.until-first.activate!=16 or not first.get("impact_once",false) or int(first.source_commitment.token)!=arena.encounter.token(0):
		return "real captured point, flight deadline, one arrival sample and source token"
	var hint:=flight_hint(arena)
	if hint.is_empty() or hint.active or not is_equal_approx(float(hint.flight_phase),0.0) or not world_point(hint.to).is_equal_approx(point):
		return "actual hazard projection starts flight at release"
	var origin:=world_point(hint.from)
	rig.pose_at(0.,Vector3.ZERO,0.,0.,1.,0)
	if not origin.is_equal_approx(first.lob_flight.from) or int(first.lob_flight.side)!=0 or origin.distance_to(rig.tips[0].global_position-arena.stage.WILD_OFFSET)>.002:return "flight begins at actual authored left vine socket"
	arena.stage.ensure_enemy(arena.stage.support_models[0],visual,arena.encounter.scout_codes(Clock.now())[0])
	arena.stage.animate_enemy(arena.stage.support_models[0],visual,arena.stage.WILD_OFFSET+scout.pos,false,.2,preload("res://enemy_attack.gd").poses(arena.attack_hints_snapshot()).get(0,{}))
	if rig.orbs[0].visible or not rig.orbs[2].visible:return "the accepted left orb departs while the third keeps orbiting"
	# Real presentation hint disappears outside sight, and a visible airborne
	# spore alone must not leak a label at a hidden destination.
	var effects:Node=arena.stage.get_node("CombatEffects")
	var sight_origin:=Vector3(origin.x,0,origin.z)
	effects.sync([], [hint],"nightbloom-preview-check",point,6.8)
	var drawn:Dictionary=effects.hints.get(hint.id,{})
	if drawn.is_empty() or not drawn.root.visible or not drawn.has("label"):return "actual projected flight and landing warning drawn"
	effects.sync([], [hint],"nightbloom-preview-check",sight_origin,.6)
	if not drawn.root.visible or drawn.label.visible:return "visible spore does not reveal hidden landing label"
	effects.sync([], [hint],"nightbloom-preview-check",Vector3(22,0,22),.6)
	if drawn.root.visible:return "hidden spore and landing do not render"
	player.pos=point
	advance_to(arena,int(first.activate)-250)
	hint=flight_hint(arena)
	if hint.is_empty() or not is_equal_approx(float(hint.flight_phase),.5) or Vitals.current_hp(player)!=hp:return "mid-flight progress is host-clocked; no pre-impact damage"
	var midpoint:=Feedback.spore_position(origin,point,.5)
	if midpoint.y<=origin.y*.5:return "readable shallow arc above linear descent"
	effects.sync([], [hint],"nightbloom-preview-check",point,6.8)
	if not effects.hints[hint.id].root.visible:return "mid-flight actual hint renders"
	var since:int=arena.combat_event_serial
	advance_to(arena,int(first.activate))
	if Vitals.current_hp(player)>=hp or scout.get("framework_recovery",0)<=Clock.now():return "actual landing hit and recovery opening"
	hint=flight_hint(arena)
	if not hint.is_empty() or not arena.enemy_hazards.is_empty() or impact_events(arena,since,point).size()!=1:return "one consumed arrival creates the real non-damaging impact presentation"
	var after:float=Vitals.current_hp(player)
	arena.Bosses.tick_hazards(arena,Clock.now())
	if Vitals.current_hp(player)!=after or impact_events(arena,since,point).size()!=1:return "same tick cannot replay a consumed impact"
	# The existing scripted brain selects the separate legal second slot
	# while the first actually cools down. It must take its own current aim.
	var first_ready:int=scout.framework_cooldowns.nightbloom_volley
	player.pos=at_range(arena,scout.pos,point)
	if not player.pos.is_finite():return "next cast needs a reachable alternate position"
	advance_to(arena,int(scout.ready)-20)
	if int(scout.windup)>0 or Clock.now()>=first_ready:return "actual pause before the independently legal second warning"
	if not lock_lob(arena,scout,"nightbloom_second_lob"):return "scripted second slot, not an old repeated basic"
	if not is_equal_approx(float(scout.framework_mana.value),50.0):
		print("NIGHTBLOOM_SECOND_MANA ",scout.framework_mana)
		return "second native spend remains cumulative"
	var next_point:Vector3=scout.attack.patches[0]
	var second_capture:Dictionary=scout.attack.framework_release.duplicate(true)
	if next_point.distance_to(point)<2.0 or second_capture.attack!=3 or int(scout.framework_cooldowns.nightbloom_volley)!=first_ready or scout.attack.cue!="Spore lob II":return "independent next cast acquires changed aim and separate slot"
	var second_hints:Array=arena.attack_hints_snapshot().filter(func(h):return h.role=="artillery" and h.get("cue","")=="Spore lob II")
	if second_hints.size()!=1 or not world_point(second_hints[0].to).is_equal_approx(next_point):return "separate second ground warning"
	# Verify the second warning uses the actual value-only continuation
	# contract and refuses retargeted captured geometry on rebuild.
	var saved:=Codec.new().encode(arena.encounter.savepoint())
	if saved.is_empty():return "second locked lob serializes"
	scout.framework_sequence=0
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "second locked capture cannot be restored with first-beat authority"
	scout.framework_sequence=1
	scout.attack.framework_release.points[0]+=Vector2(.3,0)
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "corrupted second locked aim refuses restoration"
	arena.encounter.restore_savepoint(Codec.new().decode(saved))
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.attack.framework_release!=second_capture:return "exact captured second aim restored"
	step(arena)
	if not is_equal_approx(arena.enemy_framework.sim.pool.mana[0],50.0):return "value-only second capture retains the actual mana cost"
	player.pos=point
	advance_to(arena,int(scout.windup))
	if arena.enemy_hazards.size()!=1:return "one next admitted lob"
	if scout.framework_sequence!=0:return "second accepted launch closes the pair"
	var second:Dictionary=arena.enemy_hazards[0]
	if second.point!=next_point or not second.get("impact_once",false):return "real second flight uses its independent mark"
	if int(second.lob_flight.side)!=1 or not second.lob_flight.from.is_equal_approx(preload("res://nightbloom_presentation.gd").emitter(scout.pos,next_point,int(scout.get("growth",0)),1)):return "second flight uses the right vine socket and actual committed aim"
	var pending_bytes:=Codec.new().encode({"enemy_hazards":arena.enemy_hazards})
	var pending:=Codec.new().decode(pending_bytes)
	if pending.is_empty() or pending.enemy_hazards!=arena.enemy_hazards:return "pending one-shot impact survives the current value-only codec"
	arena.enemy_hazards=pending.enemy_hazards
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	since=arena.combat_event_serial
	# A delayed frame can be later than the authored one-tick window. It
	# still consumes the real arrival once, rather than applying expired
	# persistent hazards or silently dropping the attack.
	skip_to(int(second.until)+80)
	hint=flight_hint(arena)
	if hint.is_empty() or hint.active:return "late-but-unclaimed arrival remains a warning, not fake active damage"
	arena.Bosses.tick_hazards(arena,Clock.now())
	if Vitals.current_hp(player)!=after or not arena.enemy_hazards.is_empty() or impact_events(arena,since,next_point).size()!=1:return "evading an overdue real arrival avoids damage"
	player.pos=next_point
	arena.Bosses.tick_hazards(arena,Clock.now())
	step(arena)
	if Vitals.current_hp(player)!=after or impact_events(arena,since,next_point).size()!=1:return "late entrant into consumed host impact remains unharmed"
	# A launched hazard is source-token-owned, not a live caster's ongoing
	# wind-up. Defeating the caster does not replay or cancel its earlier hit.
	player.pos=at_range(arena,scout.pos)
	if not player.pos.is_finite():return "third cast needs reachable ranged position"
	advance_to(arena,maxi(int(scout.ready),int(scout.framework_cooldowns.nightbloom_volley))-20)
	if not lock_lob(arena,scout,"nightbloom_volley"):return "next genuine first slot after both cooldowns"
	if not is_equal_approx(float(scout.framework_mana.value),25.0):return "third cast leaves a low native mana pool"
	advance_to(arena,int(scout.windup))
	if arena.enemy_hazards.size()!=1:return "third delayed impact"
	var third:Dictionary=arena.enemy_hazards[0]
	player.pos=third.point
	var token:int=arena.encounter.token(0)
	preload("res://outgoing_hits.gd").hit_world(arena,1,0,scout.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
	if arena.encounter.hp(0)!=0 or arena.encounter.token(0)!=token:return "real defeated caster retains original source identity"
	player[Conditions.STATE]=player[Conditions.STATE].clear_grace()
	since=arena.combat_event_serial
	skip_to(int(third.until)+80)
	arena.Bosses.tick_hazards(arena,Clock.now())
	if Vitals.current_hp(player)>=after or not arena.enemy_hazards.is_empty() or impact_events(arena,since,third.point).size()!=1:return "already launched, overdue impact survives source defeat and still hits once"
	var third_hp:float=Vitals.current_hp(player)
	arena.Bosses.tick_hazards(arena,Clock.now())
	if Vitals.current_hp(player)!=third_hp or impact_events(arena,since,third.point).size()!=1:return "overdue arrival cannot replay"
	arena.clear_enemies()
	effects.sync([],arena.attack_hints_snapshot(),"nightbloom-preview-check",player.pos,6.8)
	if not arena.enemy_hazards.is_empty() or not flight_hint(arena).is_empty() or effects.hints.has(-1000-int(third.id)):return "practice clear removes stale flight state"
	return ""


## Exercise the actual practice attack toggle's canceled commitments. Native
## tests separately cover the generic combat interruption boundary.
static func verify_sequence_cancel(arena:Node) -> String:
	var player:Dictionary=arena.players[1]
	player.pos=Vector3.ZERO
	arena.restore_health()
	if not arena.spawn_selection("Enemy",1,1,"Single",false).is_empty():return "fresh sequence cancellation setup"
	var scout:Dictionary=arena.encounter.scout(0)
	player.pos=at_range(arena,scout.pos)
	if not player.pos.is_finite():return "sequence cancellation range"
	scout.engaged=true
	if not lock_lob(arena,scout,"nightbloom_volley"):return "first cancellation warning"
	var due:int=scout.windup
	arena.set_control("attacks",false)
	advance_to(arena,due+100)
	if scout.framework_sequence!=0 or arena.enemy_framework.sim.pool.sequence_step[0]!=0 or not arena.enemy_hazards.is_empty() or int(scout.windup)>0:return "canceled first lob cannot open phase or release"
	arena.set_control("attacks",true)
	if not lock_lob(arena,scout,"nightbloom_volley"):return "fresh first cast after cancellation"
	player.pos=at_range(arena,scout.pos,player.pos)
	advance_to(arena,int(scout.windup))
	if scout.framework_sequence!=1:return "real first release advances before canceled second"
	var between:=Codec.new().decode(Codec.new().encode(arena.encounter.savepoint()))
	var saved_mana:Dictionary=scout.framework_mana.duplicate(true)
	scout.erase("framework_sequence")
	arena.enemy_framework.invalidate()
	if arena.enemy_framework.prepare():return "missing between-beat sequence must not reopen the first lob"
	arena.encounter.restore_savepoint(between)
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	if not arena.enemy_framework.prepare() or scout.framework_mana!=saved_mana:return "the committed first release's next beat and mana restore exactly"
	step(arena)
	if scout.framework_sequence!=1 or arena.enemy_framework.sim.pool.sequence_step[0]!=1:return "host and native next-beat state restored together"
	if not lock_lob(arena,scout,"nightbloom_second_lob"):return "real second warning before cancellation"
	due=int(scout.windup)
	arena.set_control("attacks",false)
	advance_to(arena,due+100)
	if scout.framework_sequence!=0 or arena.enemy_framework.sim.pool.sequence_step[0]!=0 or int(scout.windup)>0 or not arena.enemy_hazards.is_empty():return "canceled second cannot skip or replay the pair"
	arena.set_control("attacks",true)
	arena.clear_enemies()
	return ""


## Real native decisions, not injected resource values: three casts exhaust
## most of the pool, the distant player permits a genuine channel, then the
## host roster is round-tripped and the ephemeral simulation rebuilt.
static func verify_mana_channel(arena:Node) -> String:
	var player:Dictionary=arena.players[1]
	player.pos=Vector3.ZERO
	arena.restore_health()
	arena.set_control("invincible",true)
	var error:String=arena.spawn_selection("Enemy",1,1,"Single",false)
	if not error.is_empty():return "Nightbloom mana channel setup: "+error
	var scout:Dictionary=arena.encounter.scout(0)
	var at:=at_range(arena,scout.pos)
	var far:=at_range(arena,scout.pos,Vector3.INF,8.5)
	if not at.is_finite() or not far.is_finite():return "safe genuine channel test positions"
	player.pos=at
	scout.engaged=true
	for cast in 3:
		if cast==2:advance_to(arena,maxi(int(scout.ready),int(scout.framework_cooldowns.nightbloom_volley))-20)
		if not lock_lob(arena,scout,"nightbloom_second_lob" if cast==1 else "nightbloom_volley"):
			return "native channel setup must spend three legal lob casts"
		if not is_equal_approx(float(scout.framework_mana.value),100.0-25.0*(cast+1)):
			return "native channel setup must not manufacture mana"
		if cast==2:player.pos=far
		advance_to(arena,int(scout.windup))
		if cast<2:advance_to(arena,int(scout.ready))
	var sample:Dictionary={}
	for _i in 360:
		step(arena)
		var mana:Dictionary=scout.framework_mana
		if mana.channel and mana.elapsed_ticks>0 and mana.decision_ticks>1 and mana.hold_ticks>mana.decision_ticks:
			sample=mana.duplicate(true)
			break
	if sample.is_empty():
		print("NIGHTBLOOM_CHANNEL_NO_SAMPLE ",scout.framework_mana," behaviour=",arena.enemy_framework.sim.contract.names[arena.enemy_framework.sim.pool.behaviour[0]]," player_range=",player.pos.distance_to(scout.pos))
		return "real scripted channel must start with unsettled native accrual and a remaining hold"
	var encoded:=Codec.new().encode(arena.encounter.savepoint())
	if encoded.is_empty():return "native channel roster is value-only encodable"
	var state:=Codec.new().decode(encoded)
	var rate:float=arena.enemy_framework.sim.species.mana_per_tick[1]
	for _i in 12:step(arena)
	# A rollback may replace the roster while the old native executor is
	# still on the call stack. Its discarded channel cannot write back.
	arena.encounter.restore_savepoint(state)
	arena.enemy_framework.invalidate()
	scout=arena.encounter.scout(0)
	arena.enemy_framework.capture_native_mana(arena.enemy_framework.sim.clock.tick)
	if scout.framework_mana!=sample:return "discarded executor must not overwrite restored mana"
	for bad in [-1.0,101.0,NAN]:
		scout.framework_mana.value=bad
		if arena.enemy_framework.prepare():return "invalid native mana must refuse rebuild"
		scout.framework_mana=sample.duplicate(true)
	scout.framework_mana.elapsed_ticks=10000
	if arena.enemy_framework.prepare():return "invalid native channel timing must refuse rebuild"
	scout.framework_mana=sample.duplicate(true)
	if not arena.enemy_framework.prepare():return "valid native channel record must rebuild"
	# No mana arrives for the abandoned twelve ticks or non-simulated time.
	step(arena)
	var resumed:Dictionary=scout.framework_mana
	if (not resumed.channel or not is_equal_approx(float(resumed.value),float(sample.value)) or resumed.elapsed_ticks!=sample.elapsed_ticks+1
		or resumed.decision_ticks!=sample.decision_ticks-1 or resumed.decision_age!=sample.decision_age+1
		or resumed.hold_ticks!=sample.hold_ticks-1 or resumed.channel_age!=sample.channel_age+1):
		return "resumed channel must preserve raw mana and relative native timing"
	for _i in range(1,int(sample.decision_ticks)):step(arena)
	var settled:Dictionary=scout.framework_mana
	var expected:=minf(100.0,float(sample.value)+rate*(int(sample.elapsed_ticks)+int(sample.decision_ticks)))
	if not settled.channel or not is_equal_approx(float(settled.value),expected) or settled.elapsed_ticks!=0:
		return "rebased channel settles through native resource owner exactly once"
	print("NIGHTBLOOM_CHANNEL_REBUILD ",sample," -> ",resumed," -> ",settled)
	# Approach while the original real channel is still held. Its existing
	# native multiplier, not a second armor or hit owner, determines damage.
	player.pos=at
	Status.sync(arena,Clock.now())
	var channel:=Status.snapshot(arena,Clock.now()).filter(func(event):return event.shape=="botanical_channel")
	if channel.size()!=1 or channel[0].combo!=0 or channel[0].target_token!=arena.encounter.token(0):return "actual host channel has a single token-bound presentation status"
	var cue:Dictionary=channel[0]
	var root:Node3D=arena.stage.support_models[0]
	root.position=arena.stage.WILD_OFFSET+scout.pos
	root.show()
	var effects:Node=arena.stage.get_node("CombatEffects")
	effects.sync([cue],[],"nightbloom-channel-check",player.pos,6.8)
	effects.statuses.step(.01)
	effects.statuses.step(1.60)
	var view:Dictionary=effects.statuses.active.get(cue.id,{})
	if view.is_empty() or not view.node.visible or not view.label.visible or view.label.text!="Channeling":return "channel indication remains visible after ordinary transient caption lifetime"
	# The same cue is never visible beyond the observing player's sight.
	effects.statuses.observer=far
	effects.statuses.step(.01)
	if view.node.visible:return "channel cue preserves sight with no remote status leak"
	effects.statuses.observer=player.pos
	effects.statuses.step(.01)
	if not view.node.visible:return "approaching again reveals the same active channel"
	# The native channel explicitly makes this species vulnerable. Its
	# canonical host contact must apply that multiplier before HP settlement.
	var before_hp:int=arena.encounter.hp(0)
	var before_stats:Dictionary=arena.round_stats()
	var cursor:int=arena.enemy_framework.sim.events.head
	var contact:=Outgoing.affinity_world(arena,1,0,4,Clock.now(),Color.WHITE,false,{"stat_affinity":"Brittle rupture"})
	print("NIGHTBLOOM_CHANNEL_CONTACT ",before_hp," -> ",arena.encounter.hp(0)," applied=",contact.get("applied_hp",-1))
	if contact.get("applied_hp",-1)!=6 or arena.encounter.hp(0)!=before_hp-6:return "active native channel must scale a canonical host affinity contact before HP settlement"
	var report:Dictionary=arena.round_stats()
	if report.party.damage!=before_stats.party.damage+6 or report.players[report.personal_index].damage!=before_stats.players[before_stats.personal_index].damage+6 or int(report.party.get("affinity",{}).get("Brittle rupture",0))!=int(before_stats.party.get("affinity",{}).get("Brittle rupture",0))+6:
		return "actual amplified HP, source and affinity count exactly once in ER01"
	step(arena)
	var receipts:Array=arena.enemy_framework.sim.events.read_since(cursor).filter(func(event):return event.kind==NativeEvents.Kind.DAMAGE_TAKEN and event.slot==0)
	if receipts.size()!=1 or not is_equal_approx(float(receipts[0].value),6.0) or arena.enemy_framework.peer_of(int(receipts[0].a))!=1 or not is_equal_approx(arena.enemy_framework.sim.pool.hp[0],float(arena.encounter.hp(0))):return "native mirror receives exactly the already settled amplified HP with its real source, no re-multiplication"
	Status.sync(arena,Clock.now())
	channel=Status.snapshot(arena,Clock.now()).filter(func(event):return event.shape=="botanical_channel")
	if channel.size()!=1 or channel[0].id!=cue.id:return "holding channel refreshes the same status, never repeated labels"
	var native_stats:={"damage":.2,"knockback":-.35,"preview_roll_delta":0,"trait_secondary":true,"core_hit":true}
	before_hp=arena.encounter.hp(0)
	contact=Outgoing.hit_world(arena,1,0,player.pos,native_stats,Clock.now())
	if contact.get("applied_hp",-1)!=3 or arena.encounter.hp(0)!=before_hp-3:return "the native damage path also reads the active channel trait"
	for _i in 180:
		step(arena)
		if not arena.encounter.framework_channeling(0):break
	if arena.encounter.framework_channeling(0):return "actual shared decision eventually leaves its channel"
	Status.sync(arena,Clock.now())
	if Status.snapshot(arena,Clock.now()).any(func(event):return event.shape=="botanical_channel") or not arena.combat_events.any(func(event):return event.kind=="status_end" and int(event.shape)==cue.id):return "ending the actual channel retires the existing token-bound status"
	effects.sync(arena.combat_events_snapshot(),[],"nightbloom-channel-check",player.pos,6.8)
	if effects.statuses.active.has(cue.id):return "actual status retirement clears the rendered cue"
	before_hp=arena.encounter.hp(0)
	contact=Outgoing.hit_world(arena,1,0,player.pos,native_stats,Clock.now())
	if contact.get("applied_hp",-1)!=2 or arena.encounter.hp(0)!=before_hp-2:return "non-channel contact restores the original exact damage"
	# Re-enter a second real channel by spending another independently legal
	# lob, not by injecting a state flag or a health value. The extra damage
	# must be allowed to kill through normal HP clamp and defeat settlement.
	if not lock_lob(arena,scout):return "next real cast after channel ends"
	player.pos=far
	advance_to(arena,int(scout.windup))
	for _i in 360:
		step(arena)
		if arena.encounter.framework_channeling(0):break
	if not arena.encounter.framework_channeling(0):return "a second actual low-mana channel starts"
	player.pos=at
	Status.sync(arena,Clock.now())
	before_hp=arena.encounter.hp(0)
	var base_lethal:=ceili(float(before_hp)/1.5)
	if base_lethal>=before_hp:return "fixture needs a hit that is lethal only during channel"
	before_stats=arena.round_stats()
	var pending_rewards:int=arena.monster_rewards.pending_count()
	var death_token:int=arena.encounter.token(0)
	contact=Outgoing.affinity_world(arena,1,0,base_lethal,Clock.now(),Color.WHITE)
	print("NIGHTBLOOM_CHANNEL_LETHAL base=",base_lethal," applied=",contact.get("applied_hp",-1)," before=",before_hp)
	if contact.get("applied_hp",-1)!=before_hp or arena.encounter.hp(0)!=0 or arena.encounter.framework_channeling(0) or arena.encounter.death_pending(0,death_token):return "a channel-amplified lethal contact is clamped and confirms actual defeat"
	if not Outgoing.affinity_world(arena,1,0,base_lethal,Clock.now(),Color.WHITE).is_empty():return "dead-channel duplicate cannot apply another contact"
	report=arena.round_stats()
	if report.party.damage!=before_stats.party.damage+before_hp or report.party.kills!=before_stats.party.kills+1 or report.players[report.personal_index].kills!=before_stats.players[before_stats.personal_index].kills+1 or arena.monster_rewards.pending_count()!=pending_rewards:return "actual amplified lethal HP and defeat count once without practice reward contamination"
	Status.sync(arena,Clock.now())
	if Status.snapshot(arena,Clock.now()).any(func(event):return event.shape=="botanical_channel"):return "dead caster retires its actual channel presentation"
	arena.clear_enemies()
	arena.set_control("invincible",false)
	return ""
