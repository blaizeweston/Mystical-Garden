extends RefCounted
## One scripted leader and one health/life; all surfacing locations are poses
## of that same colony. No replacement encounter identity or reward authority.
const Rules=preload("res://drowned_moves.gd")
const Hazards=preload("res://drowned_hazards.gd")
const Support=preload("res://enemy_support.gd")
const Omens=preload("res://oracle_omens.gd")
const Audio=preload("res://event_audio.gd")
const Participation=preload("res://expedition_participation.gd")
const HATCH:="drowned_minions"
const COLLAPSE:="drowned_collapse"
const VORTEX:="drowned_whirlpool"
const HINT_BASE:=-550000

static func prepare(game:Node)->void:
	game.tactics.boss_phase=Rules.OPENING
	game.tactics.memory.drowned_version=Rules.VERSION
	game.tactics.memory.drowned_lobe=0
	game.tactics.memory.drowned_cursor=0
	game.tactics.memory.drowned_hatch_cursor=0

static func minion_count(game:Node)->int:
	var result:=0
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("drowned_minion"):result+=1
	return result

static func hatch_safe(game:Node,at:Vector3)->bool:
	return at.distance_to(game.tactics.position)>Rules.body_radius(game.tactics.boss_phase)+.52 and Support.hatch_safe(game,at) and game.battlefield.can_spawn(at)

static func sites(game:Node,victim:=Vector3.INF)->Array[Dictionary]:
	var count:=mini(2,Rules.minion_limit(game.encounter_party_size)-minion_count(game));var result:Array[Dictionary]=[]
	if count<=0:return result
	for offset in 8:
		var index:=posmod(int(game.tactics.memory.drowned_hatch_cursor)+offset,8)
		var at:=Rules.hatch(index,game.tactics.boss_phase)
		if hatch_safe(game,at):result.append({"slot":index,"point":at,"phase":game.tactics.boss_phase})
	# Keep the rotating site order for ties. Before the merge, surface near
	# the hunted player on their bank, never directly underneath them.
	if victim.is_finite() and not Rules.final_basin(game.tactics.boss_phase):
		var near:Array[Dictionary]=[]
		while near.size()<count and not result.is_empty():
			var best:=0
			for i in range(1,result.size()):
				if result[i].point.distance_squared_to(victim)<result[best].point.distance_squared_to(victim):best=i
			near.append(result.pop_at(best))
		return near
	result.resize(mini(result.size(),count))
	return result

static func spawn_minions(game:Node,hatches:Array,now:int)->void:
	var spawned:=0
	for site in hatches:
		if minion_count(game)>=Rules.minion_limit(game.encounter_party_size) or not hatch_safe(game,site.point):continue
		var slot:int=game.encounter.first_open_scout_slot()
		if slot>=game.EncounterConfig.MAX_SCOUTS:break
		var old_token:int=game.encounter.token(slot)
		var body:Dictionary=game.make_scout(Rules.MINION_KIND,site.point,130+slot,0,0)
		body.summoned=true;body.engaged=true;body.ranged=false;body.variant=""
		body.drowned_minion={"site":site.slot};body.ready=now+600
		if game.encounter.register_scout(body,slot)!=slot:continue
		for event in game.enemy_death_events:
			if old_token>0 and int(event.get("source_token",-1))==old_token:event.retired=true
		spawned+=1
		game.emit_combat_event("swing","pulse",site.point,site.point,.72,Color("#80b6b0"),.6,0)
	game.tactics.memory.drowned_hatch_cursor+=maxi(1,spawned)
	game.Journal.event("combat","drowned_minions",{"floor":game.participation.floor(),"spawned":spawned,"active":minion_count(game),"limit":Rules.minion_limit(game.encounter_party_size)})

static func legal_point(field:RefCounted,at:Vector3,clearance:float)->Vector3:
	if not field.occupied(at,clearance):return at
	for distance in [.35,.70,1.1,1.5,2.0,2.6,3.2,4.0,4.9,5.8,7.0,8.5]:
		for index in 24:
			var candidate:=at+Vector3(cos(TAU*index/24.0),0,sin(TAU*index/24.0))*float(distance)
			if not field.occupied(candidate,clearance):return candidate
	return field.entry

static func change_basin(game:Node,phase:int,nudge:bool)->void:
	if game.battlefield.boss_phase==phase:
		game.tactics.boss_phase=phase;return
	# Only the water topology changes; replace the field rather than corrupt
	# the old reference held by a guarded transaction savepoint.
	var began:=Time.get_ticks_usec()
	var field:RefCounted=game.Battlefield.new(false)
	field.configure(game.participation.route(),game.participation.depth(),game.participation.seed(),Rules.KIND,phase)
	assert(field.connected(),"The basin must preserve alternate routes")
	if nudge:
		for actor in game.players.values():
			if Participation.is_wild(actor) and field.occupied(actor.pos,.40):
				actor.pos=legal_point(field,actor.pos,.40);actor.velocity=Vector3.ZERO
		for slot in game.encounter.scout_count():
			if not game.encounter.alive(slot):continue
			var body:Dictionary=game.encounter.scout(slot)
			if field.occupied(body.pos,.64):
				body.pos=legal_point(field,body.pos,.64);body.windup=0;body.erase("attack")
	game.battlefield=field;game.tactics.boss_phase=phase
	game.Journal.event("combat","drowned_basin_phase",{"floor":game.participation.floor(),"phase":phase,"open_crossings":field.generated.layout.crossings.size(),"build_ms":(Time.get_ticks_usec()-began)/1000.0})

static func reward_point(game:Node,at:Vector3,origin:Vector3)->Vector3:
	# The boss and its hitbox belong in water, but its individually allocated
	# drops must not. A one-metre margin also admits the existing seed offset.
	if Rules.final_basin(game.tactics.boss_phase):
		var direction:=origin.normalized() if origin.length_squared()>.01 and origin.is_finite() else Vector3.LEFT
		direction.y=0
		return legal_point(game.battlefield,direction.normalized()*(Rules.INNER_WATER_RADIUS+1.85),1.15)
	return legal_point(game.battlefield,at,1.15)

static func escape(game:Node,entry:Dictionary,at:Vector3,windup:int,collapse:=false)->Vector3:
	var danger:=at.length()<Rules.INNER_WATER_RADIUS+.45 if collapse else Hazards.covers(entry,at,.40)
	if not danger:return at
	var budget:float=game.WALK_SPEED*float(windup)*.001-.40
	for distance in [1.30,2.20,3.05,4.20,5.30,6.5,8.0]:
		if float(distance)>budget:continue
		for index in 24:
			var candidate:=at+Vector3(cos(TAU*index/24.0),0,sin(TAU*index/24.0))*float(distance)
			if (candidate.length()<Rules.INNER_WATER_RADIUS+.52 if collapse else Hazards.covers(entry,candidate,.45)):continue
			if game.battlefield.occupied(candidate,.42) or not game.battlefield.dash(at,candidate).is_equal_approx(candidate):continue
			return candidate
	return Vector3.INF

static func safe_for_party(game:Node,entry:Dictionary,windup:int,collapse:=false)->bool:
	for actor in game.players.values():
		if game.Life.alive(actor) and not escape(game,entry,actor.pos,windup,collapse).is_finite():return false
	return true

static func choose_lobe(game:Node,victim:Vector3)->int:
	var current:int=game.tactics.memory.drowned_lobe
	if game.is_practice_world() and not game.session.settings.movement:return current
	var choice:=-1;var nearest:=INF
	for index in Rules.LOBES.size():
		if index==current:continue
		var distance:=Rules.lobe(index).distance_squared_to(victim)
		if distance<nearest:nearest=distance;choice=index
	return choice

# A rain salvo snapshots each living participant once. Closely stacked
# players share a marker. Overlaps still cost at most one hit per life.
static func bank_marks(game:Node,mode:String,victim:Vector3)->Array:
	var marks:=[victim]
	if mode==Hazards.RAIN:
		for peer in game.Life.living_ids(game):
			var at:Vector3=game.players[peer].pos
			if not marks.any(func(p):return p.distance_to(at)<.55):marks.append(at)
	else:
		var tangent:=Vector3.BACK if game.tactics.memory.drowned_cursor%2==0 else Vector3.FORWARD
		for turn:float in [0.,PI,PI*.5,-PI*.5,PI*.25,-PI*.25]:
			var at:=victim+tangent.rotated(Vector3.UP,turn)*3.85
			if not game.battlefield.occupied(at,.55) and game.battlefield.dash(victim,at).is_equal_approx(at):
				marks.append(at)
				break
	return marks

static func commit(game:Node,mode:String,target:int,now:int)->bool:
	if not game.multiplayer.is_server() or not game.persistence_session.can_simulate() or not game.participation.active() or game.tactics.winding_up or game.encounter.hp(-1)<=0:return false
	if not game.players.has(target) or not game.Life.alive(game.players[target]):return false
	var phase:int=game.tactics.boss_phase
	var memory:Dictionary=game.tactics.memory;var origin:Vector3=game.tactics.position;var victim:Vector3=game.players[target].pos
	var face:=victim if victim.distance_squared_to(origin)>.01 else origin+Vector3.FORWARD
	var plan:Dictionary={"mode":mode,"from":origin,"to":face,"face":face,"began":now,"windup":0,"recovery":0,"areas":[],"hatches":[],"hazard":0}
	var entry:Dictionary={}
	var damage:float=game.Director.Balance.boss_hit(game,game.Enemies.get_kind(Rules.KIND),mode)
	match mode:
		Hazards.BREACH:
			if Rules.final_basin(phase):return false
			var slot:=choose_lobe(game,victim);var destination:=Rules.lobe(slot)
			entry=Hazards.make(game,mode,origin,destination,destination,slot,now,damage)
			plan.to=destination;plan.face=destination;plan.recovery=2350
		Hazards.SWEEP:
			if Rules.final_basin(phase):return false
			entry=Hazards.make(game,mode,origin,origin,face,-1,now,damage*.92);plan.recovery=2100
		Hazards.RAIN,Hazards.SEEP:
			if Rules.final_basin(phase):return false
			entry=Hazards.make(game,mode,origin,victim,victim,-1,now,damage*(.84 if mode==Hazards.RAIN else .74))
			entry.marks=bank_marks(game,mode,victim)
			plan.to=victim;plan.face=victim
			plan.recovery=1600 if mode==Hazards.RAIN else Rules.SEEP_LIFE+250
		Hazards.LASH:
			if Rules.final_basin(phase) or origin.distance_to(victim)<=.1:return false
			var end:=Rules.lash_end(origin,victim)
			entry=Hazards.make(game,mode,origin,end,victim,-1,now,damage)
			plan.to=end;plan.face=victim;plan.recovery=1950
		Hazards.SURGE:
			if phase not in [Rules.OPENING,Rules.FLOODED]:return false
			var slot:=0 if phase==Rules.OPENING else 1
			var point:=Vector3(0,0,Rules.CROSSING_Z[slot])
			entry=Hazards.make(game,mode,origin,point,point+Vector3.RIGHT,slot,now,damage*.82)
			plan.to=point;plan.face=point;plan.recovery=2200
		Hazards.EBB:
			if phase!=Rules.FINAL:return false
			var bearing:=face.normalized()*Rules.BODY_RADIUS
			entry=Hazards.make(game,mode,origin,Vector3.ZERO,bearing,-1,now,damage*.80)
			plan.face=bearing;plan.to=bearing;plan.recovery=2800
		Hazards.SLAM:
			if phase!=Rules.FINAL:return false
			var point:=face.normalized()*Rules.BODY_RADIUS;point.y=0
			var life:int=preload("res://player_lifecycle.gd").generation(game.players[target])
			var turn:float=memory.get("bank_turns",{}).get(life,0.)
			if not memory.get("last_intercept",false) and absf(turn)>=.55:
				var velocity:Vector3=game.combat_velocity.get(target,Vector3.ZERO)
				var angular:float=Vector3.UP.cross(face.normalized()).dot(velocity)/maxf(Rules.BODY_RADIUS,face.length())
				var lead:=point.rotated(Vector3.UP,clampf(angular*Rules.SLAM_WINDUP*.001,-1.5,1.5))
				var ahead:=Hazards.make(game,mode,origin,lead,lead,-1,now,damage*1.18)
				if safe_for_party(game,ahead,Rules.SLAM_WINDUP):
					point=lead;entry=ahead
					plan.intercept=true
			if entry.is_empty():entry=Hazards.make(game,mode,origin,point,point,-1,now,damage*1.18)
			plan.to=point;plan.face=point;plan.recovery=2950
		HATCH:
			if phase==Rules.WHIRLPOOL:return false
			plan.hatches=sites(game,victim)
			if plan.hatches.is_empty():return false
			plan.windup=Rules.HATCH_WINDUP;plan.recovery=1800
		COLLAPSE:
			if phase!=Rules.FLOODED or not safe_for_party(game,{},Rules.COLLAPSE_WINDUP,true):return false
			plan.windup=Rules.COLLAPSE_WINDUP;plan.recovery=0;plan.to=Vector3.ZERO;plan.face=Vector3.ZERO
		_:return false
	if not entry.is_empty():
		plan.windup=Hazards.spec(mode).windup
		if not safe_for_party(game,entry,plan.windup) or not Hazards.append(game,entry):return false
		plan.hazard=entry.id
	install(game,plan,now)
	if mode==Hazards.SLAM:memory.last_intercept=plan.get("intercept",false)
	memory.drowned_cursor+=1
	if mode==HATCH and not Rules.final_basin(phase):memory.drowned_brood_due=memory.drowned_cursor+3
	game.tactics.boss_moves+=1
	game.Journal.event("combat","drowned_cast",{"floor":game.participation.floor(),"phase":phase,"mode":mode,"due":game.tactics.strike_at,"slot":entry.get("slot",-1)})
	return true

static func install(game:Node,plan:Dictionary,now:int)->void:
	game.tactics.memory.phase_plan=plan
	game.tactics.attack_mode=plan.mode;game.tactics.active_radius=0.0;game.tactics.landing=plan.to
	game.tactics.strike_at=now+int(plan.windup);game.tactics.winding_up=true
	Omens.begin_attack(game,game.tactics.memory,plan,now);Audio.enemy(game,plan,false)

static func finish(game:Node,now:int)->void:
	var memory:Dictionary=game.tactics.memory;var plan:Dictionary=memory.get("phase_plan",{})
	if plan.is_empty():game.tactics.stop_attack();return
	# A failed guarded incoming contact must finish through its existing
	# pending receipt before the leader changes surface or recovery.
	for entry in game.enemy_hazards:
		if entry.id==plan.hazard and (not entry.started or not entry.wave.pending.is_empty()):return
	game.tactics.winding_up=false;memory.erase("phase_plan")
	game.tactics.ready_at=now+int(plan.recovery)+game.tactics.recovery_bonus;game.tactics.recovery_bonus=0
	game.tactics.ready_at=Omens.release_attack(memory,plan,game.tactics.ready_at)
	match plan.mode:
		Hazards.BREACH:
			game.tactics.position=plan.to;memory.drowned_lobe=Rules.LOBES.find(plan.to)
		HATCH:spawn_minions(game,plan.hatches,now)
		COLLAPSE:
			change_basin(game,Rules.WHIRLPOOL,true);game.tactics.position=Vector3.ZERO
			install(game,{"mode":VORTEX,"from":Vector3.ZERO,"to":Vector3.ZERO,"face":Vector3.ZERO,"began":now,"windup":Rules.VORTEX_DURATION,"recovery":2350,"areas":[],"hatches":[],"hazard":0},now)
		VORTEX:
			# No second terrain rebuild on body emergence; the lake already opened.
			game.tactics.boss_phase=Rules.FINAL;game.battlefield.boss_phase=Rules.FINAL
			memory.drowned_cursor=0
	if plan.mode in [Hazards.BREACH,Hazards.SWEEP,Hazards.SLAM,Hazards.EBB,Hazards.RAIN,Hazards.LASH,Hazards.SEEP,VORTEX]:memory.lair_open={"kind":"drowned_settle","until":game.tactics.ready_at}
	Audio.enemy(game,plan,true)

# Measure only normal host travel on the bank. A dodge, stop or reversal
# clears the prediction. A committed strike never consults these samples.
static func sample_bank(game:Node,delta:float)->void:
	var memory:Dictionary=game.tactics.memory
	var previous:Dictionary=memory.get("bank_turns",{})
	var turns:Dictionary={}
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		if not game.Life.alive(actor):continue
		var velocity:Vector3=game.combat_velocity.get(peer,Vector3.ZERO)
		var tangent:float=Vector3.UP.cross(actor.pos.normalized()).dot(velocity)
		if absf(tangent)<2.5:continue
		var life:int=preload("res://player_lifecycle.gd").generation(actor)
		var duration:float=previous.get(life,0.)
		if signf(tangent)!=signf(duration):duration=0.
		turns[life]=signf(tangent)*minf(.7,absf(duration)+delta)
	memory.bank_turns=turns

static func bank_move(game:Node,victim:Vector3,cursor:int)->String:
	var origin:Vector3=game.tactics.position
	var distance:=origin.distance_to(victim)
	var last:String=game.tactics.attack_mode
	# Spend a move on a breach only to threaten a bank or materially close
	# distance. A player holding the nearest bank should never bait a loop.
	var next:=Rules.lobe(choose_lobe(game,victim))
	var nearer:=next.distance_to(victim)
	if last!=Hazards.BREACH and next!=origin and (nearer<=Rules.BREACH_RADIUS or nearer+1.25<distance):
		return Hazards.BREACH
	match cursor%5:
		0:return Hazards.SWEEP if distance<=Rules.SWEEP_RADIUS-.30 else Hazards.RAIN
		1:return Hazards.LASH
		2:return Hazards.RAIN
		3:return Hazards.SWEEP if distance<=Rules.SWEEP_RADIUS-.30 else Hazards.LASH
		_:return Hazards.SEEP

static func tick(game:Node,delta:float,now:int)->void:
	if game.encounter.hp(-1)<=0:return
	var memory:Dictionary=game.tactics.memory
	if game.is_practice_world() and not game.session.settings.attacks:return
	if game.tactics.boss_phase==Rules.FINAL:sample_bank(game,delta)
	if game.tactics.winding_up:
		if now>=game.tactics.strike_at:game.tactics.resolve_attack_from(-1,finish.bind(game,now))
		return
	if now<maxi(game.tactics.ready_at,game.tactics.stagger_until):return
	var target:int=game.Director.target(game,game.tactics.position,memory,now)
	if target==0:return
	var victim:Vector3=game.players[target].pos
	if not game.tactics.engaged and victim.distance_to(game.tactics.position)>9.0:return
	game.tactics.engaged=true
	var phase:int=game.tactics.boss_phase;var cursor:int=memory.drowned_cursor
	var mode:String
	if phase==Rules.OPENING and (game.Bosses.phase(game)>=1 or cursor>=3):mode=Hazards.SURGE
	elif phase==Rules.FLOODED and game.Bosses.phase(game)>=2:mode=COLLAPSE
	elif phase==Rules.FLOODED and game.tactics.attack_mode!=Hazards.SURGE and Rules.crossing(1).has_point(Vector2(victim.x,victim.z)):
		# Punish camping the remaining deck without severing the last route.
		mode=Hazards.SURGE
	elif phase==Rules.FINAL:mode=[Hazards.SLAM,Hazards.EBB,HATCH][posmod(cursor,3)]
	elif cursor>=int(memory.get("drowned_brood_due",2)) and not sites(game).is_empty():mode=HATCH
	else:mode=bank_move(game,victim,cursor)
	if commit(game,mode,target,now):return
	if mode!=COLLAPSE and (mode!=Hazards.SURGE or phase==Rules.FLOODED):
		if phase==Rules.FINAL:
			memory.drowned_cursor+=1
			if commit(game,Hazards.SLAM,target,now):return
		else:
			# If a committed area would leave someone no walkable exit, try
			# another shape without consuming a move or changing the target.
			for fallback in [Hazards.RAIN,Hazards.LASH,Hazards.SEEP]:
				if fallback!=mode and commit(game,fallback,target,now):return
	game.tactics.ready_at=now+240

static func defeated(game:Node)->void:
	if not Rules.modern(game):return
	game.enemy_hazards.clear();game.tactics.memory.erase("phase_plan");game.tactics.memory.erase("lair_open")
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.scout(slot).has("drowned_minion"):game.encounter.despawn(slot)

static func valid_saved(game:Node)->bool:
	if not Rules.modern(game):return game.tactics.boss_kind!=Rules.KIND or game.tactics.boss_phase in [0,1,2]
	var phase:int=game.tactics.boss_phase;var memory:Dictionary=game.tactics.memory
	if not Rules.modern_phase(Rules.KIND,phase) or game.battlefield.boss_phase!=phase:return false
	if not memory.get("last_intercept",false) is bool or not memory.get("bank_turns",{}) is Dictionary:return false
	for duration in memory.get("bank_turns",{}).values():
		if not duration is float or not is_finite(duration) or absf(duration)>.701:return false
	for key in ["drowned_lobe","drowned_cursor","drowned_hatch_cursor"]:
		if not memory.get(key) is int or memory[key]<0:return false
	if not memory.get("drowned_brood_due",2) is int or memory.get("drowned_brood_due",2)<0:return false
	if memory.drowned_lobe>=Rules.LOBES.size() or game.tactics.position!=(Vector3.ZERO if Rules.final_basin(phase) else Rules.lobe(memory.drowned_lobe)):return false
	if game.encounter_party_size<1 or game.encounter_party_size>4 or minion_count(game)>Rules.minion_limit(game.encounter_party_size):return false
	for slot in game.encounter.scout_count():
		var body:Dictionary=game.encounter.scout(slot)
		if body.kind!=Rules.MINION_KIND or not body.get("summoned",false) or not body.get("drowned_minion") is Dictionary or not body.drowned_minion.get("site") is int or body.drowned_minion.site not in range(8):return false
		if game.encounter.alive(slot) and game.battlefield.occupied(body.pos,.34):return false
	if not game.tactics.winding_up:return phase!=Rules.WHIRLPOOL or game.encounter.hp(-1)<=0
	var plan:Dictionary=memory.get("phase_plan",{})
	if plan.get("mode")!=game.tactics.attack_mode or not plan.get("began") is int or not plan.get("windup") is int or not plan.get("recovery") is int or not plan.get("hazard") is int or plan.began+plan.windup!=game.tactics.strike_at or plan.get("from")!=game.tactics.position or not plan.get("face") is Vector3 or not plan.face.is_finite() or not plan.get("to") is Vector3 or not plan.to.is_finite() or not plan.get("hatches") is Array or plan.get("areas")!=[]:return false
	if plan.mode in [Hazards.BREACH,Hazards.SURGE,Hazards.SWEEP,Hazards.SLAM,Hazards.EBB,Hazards.RAIN,Hazards.LASH,Hazards.SEEP]:
		if phase==Rules.WHIRLPOOL or (plan.mode in [Hazards.SLAM,Hazards.EBB])!=(phase==Rules.FINAL) or plan.windup!=Hazards.spec(plan.mode).windup or not plan.hatches.is_empty() or plan.hazard<=0:return false
		return game.enemy_hazards.any(func(entry):return entry.kind==plan.mode and entry.id==plan.get("hazard") and entry.activate==game.tactics.strike_at and entry.origin==plan.from and (plan.mode!=Hazards.EBB or (entry.face==plan.face and plan.face==plan.to)) and (plan.mode not in [Hazards.RAIN,Hazards.LASH,Hazards.SEEP] or (entry.face==plan.face and entry.point==plan.to)))
	if plan.hazard!=0:return false
	if plan.mode==COLLAPSE:return phase==Rules.FLOODED and plan.windup==Rules.COLLAPSE_WINDUP and plan.to==Vector3.ZERO
	if plan.mode==VORTEX:return phase==Rules.WHIRLPOOL and plan.windup==Rules.VORTEX_DURATION and plan.to==Vector3.ZERO
	if plan.mode!=HATCH or plan.windup!=Rules.HATCH_WINDUP or plan.hatches.is_empty() or plan.hatches.size()>2:return false
	for site in plan.hatches:
		if not site is Dictionary or not site.get("slot") is int or site.slot not in range(8) or site.get("phase")!=phase or site.get("point")!=Rules.hatch(site.slot,phase):return false
	return true

static func hints(game:Node,now:int)->Array:
	var result:Array=[]
	if game.encounter.hp(-1)<=0:return result
	var memory:Dictionary=game.tactics.memory;var plan:Dictionary=memory.get("phase_plan",{})
	if game.tactics.winding_up and not plan.is_empty():
		var remaining:=maxf(0.0,float(game.tactics.strike_at-now)*.001)
		var elapsed:=clampf(1.0-remaining*1000.0/float(plan.windup),0,1)
		result.append({"id":HINT_BASE,"role":"drowned_pose","actor":-1,"pose":plan.mode,"from":Rules.pack(plan.from),"to":Rules.pack(plan.to),"face":Rules.pack(plan.face),"radius":Rules.body_radius(game.tactics.boss_phase),"remaining":remaining,"elapsed":elapsed})
		if plan.mode in [COLLAPSE,VORTEX]:result.append({"id":HINT_BASE-1,"role":plan.mode,"from":Rules.pack(Vector3.ZERO),"to":Rules.pack(Vector3.ZERO),"radius":Rules.INNER_WATER_RADIUS,"remaining":remaining,"elapsed":elapsed,"cue":"Retreat from the collapsing bank" if plan.mode==COLLAPSE else "The colony rises"})
		for index in plan.hatches.size():
			result.append({"id":HINT_BASE-10-index,"role":HATCH,"from":Rules.pack(plan.from),"to":Rules.pack(plan.hatches[index].point),"radius":.78,"remaining":remaining,"elapsed":elapsed,"cue":"Drowned emerging"})
	var exposure:Dictionary=memory.get("lair_open",{})
	if now<int(exposure.get("until",0)) and not game.tactics.winding_up:
		result.append({"id":HINT_BASE-2,"role":"drowned_pose","actor":-1,"pose":"drowned_settle","from":Rules.pack(game.tactics.position),"to":Rules.pack(game.tactics.position),"radius":Rules.body_radius(game.tactics.boss_phase),"remaining":maxf(0.0,float(exposure.until-now)*.001),"elapsed":clampf(1.0-float(exposure.until-now)/2950.0,0,1)})
	return result
