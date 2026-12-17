extends RefCounted
## The Matriarch attacks are single-contact encounter records.
## Existing receipt delivery handles guarded rollback and participant identity.
const Rules=preload("res://matriarch_moves.gd")
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Delivery=preload("res://enemy_expanding_waves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const RIB:="matriarch_ribs"
const RAKE:="matriarch_rake"
const FLASH_MS:=310

static func owns(entry:Dictionary)->bool:return entry.get("kind","") in [RIB,RAKE,Rules.LANCE,Rules.CRUSH]
static func base(game:Node,kind:String,at:Vector3,now:int,windup:int,duration:int,damage:float)->Dictionary:
	game.enemy_hazard_serial+=1
	return {"id":game.enemy_hazard_serial,"kind":kind,"point":at,"radius":Rules.RAKE_RADIUS if kind==RAKE else Rules.RIB_LENGTH*.5,
		"launch":now,"activate":now+windup,"until":now+windup+duration,"next":now+windup,"damage":damage,"heavy_damage":damage,
		"started":false,"wave":Wave.begin(0.0,0.0),"source_commitment":{"slot":-1,"token":0,"epoch":game.participation.epoch(),"target":0,"target_life":-1}}

static func ribs(game:Node,slot:int,now:int,damage:float)->Dictionary:
	var entry:=base(game,RIB,Rules.rib_center(slot),now,Rules.RIB_WINDUP_MS,Rules.RIB_LIFE_MS,damage)
	entry.slot=slot;entry.raised=false
	entry.pattern=Rules.chosen_pattern(game.participation.seed(),entry.id,slot)
	return entry

static func rake(game:Node,origin:Vector3,face:Vector3,now:int,damage:float)->Dictionary:
	var entry:=base(game,RAKE,origin,now,Rules.RAKE_WINDUP_MS,FLASH_MS,damage)
	entry.face=face
	return entry

static func roots(game:Node,mode:String,origin:Vector3,face:Vector3,now:int,damage:float)->Dictionary:
	var lance:=mode==Rules.LANCE
	var entry:=base(game,mode,origin,now,Rules.LANCE_MS if lance else Rules.CRUSH_MS,FLASH_MS,damage)
	entry.radius=Rules.LANCE_REACH if lance else Rules.CRUSH_RADIUS
	entry.face=face
	return entry

static func valid(entry:Dictionary)->bool:
	if not owns(entry) or not entry.get("point") is Vector3 or not entry.point.is_finite() or not entry.get("started") is bool or not entry.get("wave") is Dictionary or not entry.get("source_commitment") is Dictionary:return false
	for key in ["id","launch","activate","until","next"]:
		if not entry.get(key) is int:return false
	if entry.id<=0 or entry.next!=entry.activate:return false
	for key in ["damage","heavy_damage","radius"]:
		if not (entry.get(key) is float or entry.get(key) is int) or not is_finite(float(entry[key])) or float(entry[key])<=0:return false
	if not is_equal_approx(float(entry.damage),float(entry.heavy_damage)) or not Wave.valid(entry.wave,0.0,0.0):return false
	if entry.wave.contacts.size()+entry.wave.pending.size()>4 or not entry.wave.contacts.all(func(life):return life>0) or not entry.wave.pending.all(func(row):return row.life>0):return false
	if not entry.started and (not entry.wave.pending.is_empty() or not entry.wave.contacts.is_empty()):return false
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.slot!=-1 or source.token!=0 or source.epoch<0 or source.target!=0 or source.target_life!=-1:return false
	if entry.kind!=RIB:
		if not entry.get("face") is Vector3 or not entry.face.is_finite() or entry.face.distance_squared_to(entry.point)<=.01 or entry.until-entry.activate!=FLASH_MS:return false
		var delay:int=entry.activate-entry.launch
		match entry.kind:
			Rules.LANCE:return delay==Rules.LANCE_MS and is_equal_approx(entry.radius,Rules.LANCE_REACH)
			Rules.CRUSH:return delay==Rules.CRUSH_MS and is_equal_approx(entry.radius,Rules.CRUSH_RADIUS)
			RAKE:return delay in [Rules.RAKE_WINDUP_MS,Rules.OLD_RAKE_MS] and is_equal_approx(entry.radius,Rules.RAKE_RADIUS)
	if entry.has("pattern") and (not entry.pattern is int or entry.pattern<1 or entry.pattern>Rules.PATTERNS):return false
	return entry.get("slot") is int and entry.slot>=0 and entry.slot<Rules.RIB_COUNT and entry.point==Rules.rib_center(entry.slot) and entry.get("raised") is bool and (not entry.raised or (entry.started and entry.wave.pending.is_empty())) and entry.activate-entry.launch==Rules.RIB_WINDUP_MS and entry.until-entry.activate==Rules.RIB_LIFE_MS and is_equal_approx(float(entry.radius),Rules.RIB_LENGTH*.5)

static func valid_saved(game:Node)->bool:
	var seen:={}
	for entry in game.enemy_hazards:
		if not owns(entry):continue
		if not Rules.modern(game) or not valid(entry) or not Hits.commitment_is_current(game,entry.source_commitment):return false
		if entry.kind==RIB:
			if seen.has(entry.slot):return false
			seen[entry.slot]=true
	return seen.size()<=2

static func mask(game:Node)->int:
	var result:=0
	for entry in game.enemy_hazards:
		if entry.kind==RIB and entry.get("raised",false):result|=Rules.raised_mask(entry.slot,entry.get("pattern",0))
	return result

static func occupied_slot(game:Node,slot:int)->bool:
	return game.enemy_hazards.any(func(entry):return entry.kind==RIB and entry.slot==slot)

static func covers(entry:Dictionary,at:Vector3,margin:=0.0)->bool:
	match entry.kind:
		RIB:return Rules.rib_hit(entry.slot,entry.get("pattern",0),at,margin)
		Rules.CRUSH:return at.distance_to(entry.point)<=Rules.CRUSH_RADIUS+margin
		Rules.LANCE:
			var delta:Vector3=at-entry.point
			var aim:Vector3=entry.point.direction_to(entry.face)
			var depth:=delta.dot(aim)
			return depth>=-margin and depth<=Rules.LANCE_REACH+margin and absf(delta.dot(aim.cross(Vector3.UP)))<=Rules.LANCE_HALF+margin
		_:return preload("res://boss_lair_fights.gd").inside_sweep(Rules.rake(entry.point,entry.face),at,margin)

static func append(game:Node,entry:Dictionary)->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or game.Bosses.free_hazard_slots(game)<=0 or not valid(entry) or not Hits.commitment_is_current(game,entry.source_commitment):return false
	game.enemy_hazards.append(entry)
	return true

static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not Rules.modern(game) or not valid(entry) or not Delivery.current(game,entry):return false
	if now<int(entry.activate):return true
	if not entry.started:
		entry.started=true
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			var life:=Delivery.eligible(actor,peer,entry.source_commitment)
			# Ribs hit only beneath selected teeth; the tall Matriarch's
			# rake can reach across her own low, movement-only ribs.
			if life>0 and covers(entry,actor.pos) and game.battlefield.combat_sight(entry.point,actor.pos):Wave.queue(entry.wave,life,true)
		game.Journal.event("combat","matriarch_impact",{"kind":entry.kind,"slot":entry.get("slot",-1),"hazard":entry.id,"scheduled_ms":entry.activate})
	if not Delivery.deliver_pending(game,entry,now):return true
	if entry.kind!=RIB:return now<int(entry.until)
	if not entry.raised:
		if now<int(entry.until):
			entry.raised=true
			preload("res://matriarch_fight.gd").refresh_rows(game,true)
		else:return false
	if now>=int(entry.until):
		entry.raised=false
		preload("res://matriarch_fight.gd").refresh_rows(game,false)
		return false
	return true

static func hint(entry:Dictionary,now:int)->Dictionary:
	var result:Dictionary={"id":-1000-int(entry.id),"role":entry.kind,"from":Rules.pack(entry.point),"to":Rules.pack(entry.point),"radius":entry.radius,
		"active":entry.started,"remaining":maxf(0.0,float(entry.activate-now)*.001),
		"elapsed":clampf(float(now-int(entry.launch))/float(maxi(1,int(entry.activate)-int(entry.launch))),0,1)}
	if entry.kind==RIB:
		result.slot=entry.slot;result.raised=entry.raised;result.pattern=entry.get("pattern",0)
		result.remaining=maxf(0.0,float((entry.until if entry.raised else entry.activate)-now)*.001)
		result.cue="Snapping ribs" if not entry.started else ""
		result.decay=clampf(float(now-int(entry.activate))/FLASH_MS,0,1)
	else:
		result.face=Rules.pack(entry.face)
		if entry.kind==RAKE:
			result.span=Rules.RAKE_SPAN;result.inner=0.0
		result.remaining=maxf(0.0,float(entry.activate-now)*.001)
		result.decay=clampf(float(now-int(entry.activate))/FLASH_MS,0,1)
		result.cue="" if entry.started else {RAKE:"Wide rake",Rules.LANCE:"Taproot",Rules.CRUSH:"Cradle crush"}[entry.kind]
	return result
