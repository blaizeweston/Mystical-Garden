extends RefCounted
## Host-authored stationary boss specialist. Existing tactics, roster,
## settlement and snapshot owners retain their authority.
const Rules=preload("res://bloom_moves.gd")
const Hazards=preload("res://bloom_hazards.gd")
const Attacks=preload("res://enemy_attack.gd")
const Omens=preload("res://oracle_omens.gd")
const Audio=preload("res://event_audio.gd")
const HINT_BASE:=-530000

static func prepare(game:Node)->void:
	game.tactics.boss_phase=Rules.OPENING
	game.tactics.memory.bloom_version=Rules.VERSION
	game.tactics.memory.bloom_beat=0
	game.tactics.memory.bloom_cursor=0
	game.tactics.memory.bloom_middle_casts=0

static func max_guardian_hp(game:Node,enhanced:bool)->int:
	return maxi(22,roundi(float(game.encounter_health())*Rules.GUARDIAN_HP_RATIO*(Rules.ENHANCED_HP_SCALE if enhanced else 1.0)))

static func guardian_body(game:Node,slot:int,enhanced:bool)->Dictionary:
	var at:=Rules.anchor(slot)
	var body:Dictionary=game.make_scout(Rules.GUARDIAN_KIND,at,100+slot,0,0)
	body.hp=max_guardian_hp(game,enhanced);body.max_hp=body.hp
	body.summoned=true;body.variant="";body.engaged=true;body.ranged=false
	body.bloom_guardian={"index":slot,"anchor":at,"regrow_at":0,"enhanced":enhanced}
	return body

static func seed_guardians(game:Node)->void:
	if not Rules.modern(game):return
	for slot in Rules.ANCHOR_COUNT:
		var at:=Rules.anchor(slot)
		assert(not game.battlefield.occupied(at,Rules.GUARDIAN_RADIUS),"The authored Bloom anchor must remain viable")
		assert(game.encounter.register_scout(guardian_body(game,slot,false),slot)==slot,"The Bloom's six fixed slots must be admitted")

static func guardian_death(game:Node,slot:int,now:int)->void:
	if not Rules.modern(game) or not game.encounter.scout(slot).has("bloom_guardian"):return
	var body:Dictionary=game.encounter.scout(slot)
	body.bloom_guardian.regrow_at=now+Rules.REGROW_MS
	Hazards.cancel_guardian(game,slot,game.encounter.token(slot))
	game.Journal.event("combat","bloom_guardian_cut",{"slot":slot,"token":game.encounter.token(slot),"regrow_at":body.bloom_guardian.regrow_at})

static func regrow(game:Node,slot:int,enhanced:bool)->void:
	var old_token:int=game.encounter.token(slot)
	if game.encounter.register_scout(guardian_body(game,slot,enhanced),slot)!=slot:return
	# The replacement is a fresh life at the same authored anchor. Retire
	# only a still-visible former body, using the existing death-event flag.
	for event in game.enemy_death_events:
		if int(event.get("source_token",-1))==old_token:event.retired=true
	game.Journal.event("combat","bloom_guardian_regrown",{"slot":slot,"old_token":old_token,"token":game.encounter.token(slot),"enhanced":enhanced})

static func active_hazards(game:Node)->bool:
	return game.enemy_hazards.any(func(entry):return Hazards.owns(entry))

static func safe_from(game:Node,at:Vector3,entries:Array,windup_ms:int)->Vector3:
	if not entries.any(func(entry):return Hazards.covers(entry,at)):return at
	var budget:float=game.WALK_SPEED*windup_ms*.001-.40
	for distance in [1.2,2.1,3.0,4.2,5.5,7.0]:
		if float(distance)>budget:continue
		for index in 24:
			var direction:=Vector3(cos(TAU*index/24.0),0,sin(TAU*index/24.0))
			var candidate:=at+direction*float(distance)
			if game.battlefield.occupied(candidate,.50) or not game.battlefield.clear_line(at,candidate,game.Battlefield.CLEARANCE):continue
			if entries.any(func(entry):return Hazards.covers(entry,candidate)):continue
			# The actor may stop short. Require a landing comfortably inside a
			# petal gap, even when its center is just across an angular seam.
			if entries.size()==1 and entries[0].kind==Hazards.PETAL_KIND:
				var offset:=fposmod(atan2(candidate.z,candidate.x)-float(entries[0].axis),Rules.PETAL_STEP*.5)
				if candidate.length()*sin(absf(offset-Rules.PETAL_STEP*.25))<.32:continue
			var overlaps:=false
			for slot in Rules.ANCHOR_COUNT:
				if game.encounter.alive(slot) and candidate.distance_to(Rules.anchor(slot))<Rules.GUARDIAN_RADIUS+.35:overlaps=true;break
			if not overlaps:return candidate
	return Vector3.INF

static func can_escape(game:Node,entries:Array,windup_ms:int)->bool:
	for actor in game.players.values():
		if game.Life.alive(actor) and not safe_from(game,actor.pos,entries,windup_ms).is_finite():return false
	return true

static func commit(game:Node,mode:String,now:int,focus:=Vector3.ZERO)->bool:
	var memory:Dictionary=game.tactics.memory
	var phase:int=game.tactics.boss_phase
	var damage:float=game.Director.Balance.boss_hit(game,game.Enemies.get_kind(Rules.KIND),mode)
	var plan:Dictionary={"mode":mode,"cadence":Rules.CADENCE,"from":Vector3.ZERO,"to":Vector3.ZERO,"origin":Vector3.ZERO,"face":Vector3.ZERO,"began":now,"windup":0,"recovery":1850,"areas":[],"lanes":[],"sites":[]}
	var entries:Array[Dictionary]=[]
	if mode=="bloom_rings":
		var inward:=int(memory.get("bloom_cycles",0))%2==1
		for i in Rules.RINGS.size()-1:
			var band:=Rules.RINGS.size()-2-i if inward else i
			entries.append(Hazards.ring(game,band,now,damage,inward))
		plan.windup=(Rules.RINGS.size()-1)*Rules.RING_BEAT_MS;plan.recovery=2200
		if not can_escape(game,[entries[0]],Rules.RING_BEAT_MS):return false
	elif mode=="bloom_petals":
		var axis:=atan2(focus.z,focus.x) if not focus.is_zero_approx() else 0.
		for half in 2:
			var petal:=Hazards.petals(game,axis,half,now,damage)
			if not can_escape(game,[petal],Rules.RING_BEAT_MS):return false
			entries.append(petal)
		plan.windup=2*Rules.RING_BEAT_MS;plan.recovery=1100
	elif mode=="bloom_cones":
		var beat:int=memory.bloom_beat
		var lead:=beat
		# Alternate the rotation with an occupied sector, only at commitment.
		# A cut bed still leaves its assigned lane empty.
		if phase!=Rules.OPENING and beat%2==0 and not focus.is_zero_approx():
			var closest:=roundi((atan2(focus.x,focus.z)-PI/6.)/Rules.PETAL_STEP)
			if game.encounter.alive(posmod(closest,Rules.ANCHOR_COUNT)):lead=closest
		var slots:=Rules.pattern(phase,lead)
		var first:Array[Dictionary]=[];var repeats:Array[Dictionary]=[]
		for index in slots.size():
			var slot:=slots[index]
			var enhancement:="ordinary"
			if phase==Rules.FINAL:enhancement="extended" if (beat+index)%2==0 else "repeat"
			# Capture the assigned mix even where a fallen guardian leaves its
			# stable place blank. Regrowth cannot borrow a mid-cast lane.
			plan.sites.append({"slot":slot,"enhancement":enhancement,"token":game.encounter.token(slot) if game.encounter.alive(slot) else 0})
			if not game.encounter.alive(slot):continue
			first.append(Hazards.cone(game,slot,enhancement,now,damage))
			if enhancement=="repeat":repeats.append(Hazards.cone(game,slot,"repeat_hit",now,damage))
		if not can_escape(game,first,Rules.LANE_WINDUP_MS):return false
		# Every repeat is a narrower subset of an already warned ordinary
		# lane. Its own shorter tell grants a second independent crossing.
		entries.append_array(first);entries.append_array(repeats)
		plan.windup=Rules.LANE_WINDUP_MS+(Rules.REPEAT_DELAY_MS if not repeats.is_empty() else 0)
		plan.recovery=1500 if posmod(int(memory.bloom_cursor),4)==3 else 850
		plan.face=Rules.anchor(slots[0]);plan.to=plan.face
	elif mode=="bloom_restore":
		plan.windup=Rules.RESTORE_MS;plan.recovery=1450
	else:return false
	if not entries.is_empty() and not Hazards.append(game,entries):return false
	if mode=="bloom_cones":memory.bloom_beat+=1
	if mode=="bloom_rings":memory.bloom_cycles=int(memory.get("bloom_cycles",0))+1
	if mode!="bloom_restore":
		memory.bloom_cursor=posmod(int(memory.bloom_cursor)+1,4)
		if phase==Rules.MIDDLE:memory.bloom_middle_casts+=1
	game.tactics.memory.phase_plan=plan
	game.tactics.attack_mode=mode;game.tactics.active_radius=0.0;game.tactics.landing=plan.to
	game.tactics.strike_at=now+int(plan.windup);game.tactics.winding_up=true
	Omens.begin_attack(game,memory,plan,now)
	Audio.enemy(game,plan,false)
	game.tactics.boss_moves+=1
	game.Journal.event("combat","bloom_cast",{"phase":phase,"mode":mode,"beat":memory.bloom_beat,"sites":plan.sites,"due":game.tactics.strike_at})
	return true

static func tick(game:Node,_delta:float,now:int)->void:
	if game.encounter.hp(-1)<=0:return
	var memory:Dictionary=game.tactics.memory
	if game.tactics.winding_up and game.tactics.attack_mode=="bloom_restore":
		if now>=game.tactics.strike_at:game.tactics.resolve_attack_from(-1,finish.bind(game,now))
		return
	for slot in Rules.ANCHOR_COUNT:
		if game.encounter.alive(slot):continue
		var body:Dictionary=game.encounter.scout(slot)
		if body.has("bloom_guardian") and int(body.bloom_guardian.regrow_at)>0 and now>=int(body.bloom_guardian.regrow_at):
			regrow(game,slot,game.tactics.boss_phase==Rules.FINAL)
	if game.tactics.winding_up:
		if now>=game.tactics.strike_at:game.tactics.resolve_attack_from(-1,finish.bind(game,now))
		return
	if active_hazards(game) or now<maxi(game.tactics.ready_at,game.tactics.stagger_until):return
	var target:int=game.Director.target(game,Vector3.ZERO,memory,now)
	if target==0:return
	game.tactics.engaged=true
	var wanted:int=game.Bosses.phase(game)
	if wanted>=1 and game.tactics.boss_phase==Rules.OPENING:
		game.tactics.boss_phase=Rules.MIDDLE;game.battlefield.boss_phase=Rules.MIDDLE
		memory.bloom_cursor=1;memory.bloom_middle_casts=0;game.tactics.ready_at=now+750
		game.Journal.event("combat","bloom_middle",{"floor":game.participation.floor()})
		return
	if game.encounter.hp(-1)<=game.encounter_health()*Rules.RESTORE_FRACTION and game.tactics.boss_phase==Rules.MIDDLE and int(memory.bloom_middle_casts)>0:
		if not commit(game,"bloom_restore",now):game.tactics.ready_at=now+400
		return
	var mode:="bloom_rings" if int(memory.bloom_cursor)==0 else "bloom_cones"
	var split_at:=2 if game.tactics.boss_phase==Rules.MIDDLE else 3
	if int(memory.bloom_cursor)==split_at:mode="bloom_petals"
	if not commit(game,mode,now,game.players[target].pos):game.tactics.ready_at=now+400

static func finish(game:Node,now:int)->void:
	var memory:Dictionary=game.tactics.memory
	var plan:Dictionary=memory.get("phase_plan",{})
	if plan.is_empty():game.tactics.stop_attack();return
	game.tactics.winding_up=false
	game.tactics.ready_at=now+int(plan.recovery)+game.tactics.recovery_bonus
	game.tactics.recovery_bonus=0
	memory.erase("phase_plan")
	game.tactics.ready_at=Omens.release_attack(memory,plan,game.tactics.ready_at)
	if plan.mode=="bloom_restore":
		game.tactics.boss_phase=Rules.FINAL;game.battlefield.boss_phase=Rules.FINAL
		var restored:=0
		for slot in Rules.ANCHOR_COUNT:
			if not game.encounter.alive(slot):regrow(game,slot,true);restored+=1
			else:
				var body:Dictionary=game.encounter.scout(slot)
				body.max_hp=max_guardian_hp(game,true);body.bloom_guardian.enhanced=true
				game.encounter.set_hp(slot,body.max_hp)
		memory.bloom_cursor=1;memory.bloom_pulse_until=now+650
		game.Journal.event("combat","bloom_final_restoration",{"floor":game.participation.floor(),"restored":restored,"guardians":Rules.ANCHOR_COUNT})
	else:memory.lair_open={"kind":"bloom_recovery","until":game.tactics.ready_at,"duration":game.tactics.ready_at-now}
	Audio.enemy(game,plan,true)

static func defeated(game:Node)->void:
	if not Rules.modern(game):return
	for slot in Rules.ANCHOR_COUNT:
		if game.encounter.scout(slot).has("bloom_guardian") and game.encounter.alive(slot):game.encounter.despawn(slot)
	game.enemy_hazards.clear()
	game.tactics.memory.erase("phase_plan");game.tactics.memory.erase("lair_open");game.tactics.memory.erase("bloom_pulse_until")

static func valid_saved(game:Node)->bool:
	if not Rules.modern(game):return game.tactics.boss_kind!=Rules.KIND or game.tactics.boss_phase<=2
	if not Rules.modern_phase(game.tactics.boss_kind,game.tactics.boss_phase) or not game.tactics.position.is_equal_approx(Vector3.ZERO) or game.encounter.scout_count()!=Rules.ANCHOR_COUNT:return false
	var memory:Dictionary=game.tactics.memory
	for key in ["bloom_beat","bloom_cursor","bloom_middle_casts"]:
		if not memory.get(key) is int or int(memory[key])<0:return false
	if not memory.get("bloom_cycles",0) is int or int(memory.get("bloom_cycles",0))<0:return false
	if int(memory.bloom_cursor)>3:return false
	var plan:Dictionary=memory.get("phase_plan",{})
	if game.tactics.winding_up:
		if plan.get("mode","") not in ["bloom_rings","bloom_cones","bloom_restore","bloom_petals"] or not plan.get("began") is int or not plan.get("windup") is int or not plan.get("recovery") is int or plan.windup<=0 or game.tactics.strike_at!=plan.began+plan.windup:return false
		var timing:=Rules.timing(plan)
		if timing.is_empty():return false
		if plan.mode=="bloom_restore" and (game.tactics.boss_phase!=Rules.MIDDLE or plan.windup!=Rules.RESTORE_MS):return false
		if plan.mode=="bloom_petals" and plan.windup!=2*timing.beat:return false
		if plan.mode=="bloom_rings" and plan.windup!=(Rules.RINGS.size()-1)*timing.beat:return false
		if plan.mode=="bloom_cones" and plan.windup not in [timing.lane,timing.lane+timing.repeat_delay]:return false
	for slot in Rules.ANCHOR_COUNT:
		var body:Dictionary=game.encounter.scout(slot)
		if not body.get("bloom_guardian") is Dictionary or int(body.get("kind",-1))!=Rules.GUARDIAN_KIND or not body.get("summoned",false):return false
		var guardian:Dictionary=body.bloom_guardian
		if guardian.get("index",-1)!=slot or not guardian.get("anchor") is Vector3 or not guardian.anchor.is_equal_approx(Rules.anchor(slot)) or not body.pos.is_equal_approx(guardian.anchor):return false
		if not guardian.get("regrow_at") is int or not guardian.get("enhanced") is bool or guardian.enhanced!=(game.tactics.boss_phase==Rules.FINAL):return false
		if body.max_hp!=max_guardian_hp(game,guardian.enhanced) or game.encounter.hp(slot)>int(body.max_hp):return false
		if game.encounter.alive(slot) and (guardian.regrow_at!=0 or game.encounter.hp(-1)<=0):return false
		if not game.encounter.alive(slot) and game.encounter.hp(-1)>0 and guardian.regrow_at<=0:return false
	return true

static func pose_hint(id:int,slot:int,mode:String,origin:Vector3,face:Vector3,elapsed:float,total:float)->Dictionary:
	var hint:=Attacks.warning(id,"bloom_pose",origin,face,0.0,0.0,maxf(0.0,total-elapsed))
	hint.actor=slot;hint.pose=mode;hint.face=Rules.pack(face);hint.elapsed=elapsed;hint.total=total
	return hint

static func hints(game:Node,now:int)->Array:
	var result:Array=[]
	if game.encounter.hp(-1)<=0:return result
	var memory:Dictionary=game.tactics.memory
	var plan:Dictionary=memory.get("phase_plan",{})
	var restoring:bool=game.tactics.winding_up and plan.get("mode","")=="bloom_restore"
	var linking:bool=game.tactics.winding_up and plan.get("mode","")=="bloom_cones"
	if game.tactics.winding_up and not plan.is_empty() and not linking:
		var elapsed:=maxf(0.0,float(now-int(plan.began))*.001)
		result.append(pose_hint(HINT_BASE,-1,plan.mode,Vector3.ZERO,plan.face,elapsed,float(plan.windup)*.001))
		if restoring:
			result.append({"id":HINT_BASE-1,"role":"bloom_restore","from":Rules.pack(Vector3.ZERO),"to":Rules.pack(Vector3.ZERO),"radius":Rules.ANCHOR_RADIUS,"elapsed":clampf(elapsed/(Rules.RESTORE_MS*.001),0.0,1.0),"remaining":maxf(0.0,float(game.tactics.strike_at-now)*.001),"active":false,"cue":"Root network restores"})
	elif int(memory.get("bloom_pulse_until",0))>now:
		result.append({"id":HINT_BASE-1,"role":"bloom_restore","from":Rules.pack(Vector3.ZERO),"to":Rules.pack(Vector3.ZERO),"radius":Rules.ANCHOR_RADIUS,"elapsed":1.0,"remaining":float(memory.bloom_pulse_until-now)*.001,"active":true,"cue":"Restored • enhanced"})
	elif int(memory.get("lair_open",{}).get("until",0))>now:
		var recovery:float=float(memory.lair_open.until-now)*.001
		result.append(pose_hint(HINT_BASE,-1,"bloom_recovery",Vector3.ZERO,Vector3.ZERO,maxf(0.,float(memory.lair_open.get("duration",0))*.001-recovery),recovery))
	for slot in Rules.ANCHOR_COUNT:
		var body:Dictionary=game.encounter.scout(slot)
		if not body.has("bloom_guardian") or game.encounter.alive(slot):continue
		var due:int=game.tactics.strike_at if restoring else body.bloom_guardian.regrow_at
		if due<=0 or now<due-Rules.REGROW_BUD_MS:continue
		var at:=Rules.anchor(slot)
		result.append({"id":HINT_BASE-20-slot,"role":"bloom_regrow","from":Rules.pack(at),"to":Rules.pack(at),"radius":Rules.GUARDIAN_RADIUS,"remaining":maxf(0,float(due-now)*.001),"elapsed":clampf(1.0-float(due-now)/Rules.REGROW_BUD_MS,0.0,1.0),"enhanced":restoring or game.tactics.boss_phase==Rules.FINAL,"cue":"Regrowing"})
	for entry in game.enemy_hazards:
		if not Hazards.owns(entry) or entry.kind!=Hazards.LANE_KIND or not Hazards.valid(entry) or not Hazards.current_source(game,entry) or now<int(entry.launch) or now>=int(entry.until):continue
		var slot:int=entry.source_commitment.slot
		if not game.encounter.alive(slot):continue
		var kind:String="bloom_lane_"+entry.enhancement
		var age:=maxf(0,float(now-entry.launch)*.001)
		var duration:=float(entry.activate-entry.launch)*.001
		# The center answers each live volley once, including the shorter echo.
		if linking:
			result.append(pose_hint(HINT_BASE,-1,"bloom_cones",Vector3.ZERO,plan.face,age,duration))
			linking=false
		result.append(pose_hint(HINT_BASE-40-slot,slot,kind,Rules.anchor(slot),Vector3.ZERO,age,duration))
	return result
