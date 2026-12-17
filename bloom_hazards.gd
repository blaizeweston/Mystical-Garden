extends RefCounted
## A ring, petal set or paired cone is one scheduled single-sample contact in the
## existing floor hazard list. The wave receipt owner supplies rollback-safe
## recipient claims; no visual front or independent damage timer applies HP.
const Rules=preload("res://bloom_moves.gd")
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Delivery=preload("res://enemy_expanding_waves.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const RING_KIND:="bloom_ring"
const PETAL_KIND:="bloom_petal"
const LANE_KIND:="bloom_lane"

static func owns(entry:Dictionary)->bool:
	return entry.get("kind","") in [RING_KIND,LANE_KIND,PETAL_KIND]

static func base(game:Node,kind:String,slot:int,launch:int,activate:int,damage:float)->Dictionary:
	game.enemy_hazard_serial+=1
	return {"id":game.enemy_hazard_serial,"kind":kind,"cadence":Rules.CADENCE,"point":Vector3.ZERO if slot<0 else Rules.anchor(slot),
		"launch":launch,"activate":activate,"until":activate+Rules.IMPACT_VISUAL_MS,"next":activate,
		"damage":damage,"heavy_damage":damage,"started":false,"wave":Wave.begin(0.0,0.0),
		"source_commitment":{"slot":slot,"token":game.encounter.token(slot) if slot>=0 else 0,"epoch":game.participation.epoch(),"target":0,"target_life":-1}}

static func ring(game:Node,band:int,now:int,damage:float,inward:=false)->Dictionary:
	var launch:=now+(Rules.RINGS.size()-2-band if inward else band)*Rules.RING_BEAT_MS
	var entry:=base(game,RING_KIND,-1,launch,launch+Rules.RING_BEAT_MS,damage*Rules.RING_SCALE)
	entry.inward=inward
	entry.band=band;entry.inner=Rules.RINGS[band];entry.radius=Rules.RINGS[band+1]
	return entry

static func petals(game:Node,axis:float,half:int,now:int,damage:float)->Dictionary:
	var launch:=now+half*Rules.RING_BEAT_MS
	var entry:=base(game,PETAL_KIND,-1,launch,launch+Rules.RING_BEAT_MS,damage*Rules.RING_SCALE)
	entry.axis=axis;entry.half=half;entry.radius=Rules.ARENA_RADIUS
	return entry

static func cone(game:Node,slot:int,enhancement:String,now:int,damage:float)->Dictionary:
	var repeat:=enhancement=="repeat_hit"
	var due:=now+Rules.LANE_WINDUP_MS+(Rules.REPEAT_DELAY_MS if repeat else 0)
	var launch:=due-Rules.REPEAT_WARNING_MS if repeat else now
	var entry:=base(game,LANE_KIND,slot,launch,due,damage*(Rules.REPEAT_SCALE if repeat else 1.0))
	var shape:=Rules.lane(slot,enhancement)
	entry.enhancement=enhancement;entry.shape=shape;entry.radius=Rules.ANCHOR_RADIUS
	return entry

static func valid(entry:Dictionary)->bool:
	if not owns(entry) or not entry.get("point") is Vector3 or not entry.point.is_finite() or not entry.get("wave") is Dictionary or not entry.get("source_commitment") is Dictionary or not entry.get("started") is bool:return false
	for key in ["id","launch","activate","until","next"]:
		if not entry.get(key) is int:return false
	if entry.id<=0 or entry.activate<entry.launch or entry.until-entry.activate!=Rules.IMPACT_VISUAL_MS or entry.next!=entry.activate:return false
	for key in ["radius","damage","heavy_damage"]:
		if not (entry.get(key) is float or entry.get(key) is int) or not is_finite(float(entry[key])) or entry[key]<=0.0:return false
	if not is_equal_approx(float(entry.damage),float(entry.heavy_damage)) or not Wave.valid(entry.wave,0.0,0.0):return false
	if entry.wave.contacts.size()+entry.wave.pending.size()>4 or not entry.wave.contacts.all(func(life):return life>0) or not entry.wave.pending.all(func(row):return row.life>0):return false
	if not entry.started and (not entry.wave.contacts.is_empty() or not entry.wave.pending.is_empty()):return false
	var timing:=Rules.timing(entry)
	if timing.is_empty():return false
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.epoch<0 or source.target!=0 or source.target_life!=-1:return false
	if entry.kind==PETAL_KIND:
		if not entry.get("axis") is float or not is_finite(entry.axis) or absf(entry.axis)>PI+.0001:return false
		if not entry.get("half") is int or entry.half not in [0,1]:return false
		return source.slot==-1 and source.token==0 and entry.point==Vector3.ZERO and entry.activate-entry.launch==timing.beat and is_equal_approx(float(entry.radius),Rules.ARENA_RADIUS)
	if entry.kind==RING_KIND:
		if not entry.get("inward",false) is bool:return false
		if not entry.get("band") is int or int(entry.band)<0 or int(entry.band)>=Rules.RINGS.size()-1:return false
		if not (entry.get("inner") is float or entry.get("inner") is int) or not is_finite(float(entry.inner)):return false
		return source.slot==-1 and source.token==0 and entry.point==Vector3.ZERO and entry.activate-entry.launch==timing.beat and is_equal_approx(float(entry.inner),float(Rules.RINGS[entry.band])) and is_equal_approx(float(entry.radius),float(Rules.RINGS[entry.band+1]))
	if source.slot<0 or source.slot>=Rules.ANCHOR_COUNT or source.token<=0 or not entry.point.is_equal_approx(Rules.anchor(source.slot)):return false
	if entry.get("enhancement","") not in ["ordinary","extended","repeat","repeat_hit"] or not entry.get("shape") is Dictionary:return false
	var shape:Dictionary=entry.shape
	var expected:=Rules.lane(source.slot,entry.enhancement)
	if not shape.get("from") is Vector3 or not shape.get("to") is Vector3 or not shape.from.is_equal_approx(expected.from) or not shape.to.is_equal_approx(expected.to):return false
	for key in ["meet","width","tip"]:
		if not (shape.get(key) is float or shape.get(key) is int) or not is_equal_approx(float(shape[key]),float(expected[key])):return false
	return is_equal_approx(float(entry.radius),Rules.ANCHOR_RADIUS) and entry.activate-entry.launch==(timing.warning if entry.enhancement=="repeat_hit" else timing.lane)

static func current_source(game:Node,entry:Dictionary)->bool:
	if not Hits.commitment_is_current(game,entry.source_commitment):return false
	var slot:int=entry.source_commitment.slot
	if slot<0:return game.encounter.alive(-1)
	return game.encounter.scout(slot).has("bloom_guardian") and (entry.started or game.encounter.alive(slot,entry.source_commitment.token))

static func valid_saved(game:Node)->bool:
	for entry in game.enemy_hazards:
		if not owns(entry):continue
		if not Rules.modern(game) or not valid(entry) or not current_source(game,entry):return false
		if game.tactics.winding_up and entry.get("cadence",1)!=game.tactics.memory.get("phase_plan",{}).get("cadence",1):return false
	return true

static func append(game:Node,entries:Array[Dictionary])->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or entries.size()>game.Bosses.free_hazard_slots(game):return false
	if not entries.all(func(entry):return valid(entry) and current_source(game,entry)):return false
	game.enemy_hazards.append_array(entries)
	return true

static func covers(entry:Dictionary,point:Vector3)->bool:
	if entry.kind==PETAL_KIND:return Rules.contains_petal(entry.axis,entry.half,point)
	return Rules.contains_ring(float(entry.inner),float(entry.radius),point) if entry.kind==RING_KIND else Rules.contains_lane(entry.shape,point)

static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not Rules.modern(game) or not valid(entry) or not current_source(game,entry) or not Delivery.current(game,entry):return false
	if now<int(entry.activate):return true
	if not entry.started:
		entry.started=true
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			var life:=Delivery.eligible(actor,peer,entry.source_commitment)
			if life>0 and covers(entry,actor.pos) and game.battlefield.combat_sight(entry.point,actor.pos):Wave.queue(entry.wave,life,true)
		game.Journal.event("combat","bloom_impact",{"kind":entry.kind,"band":entry.get("band",-1),"enhancement":entry.get("enhancement",""),"guardian":entry.source_commitment.slot,"hazard":entry.id,"scheduled_ms":entry.activate})
	if not Delivery.deliver_pending(game,entry,now):return true
	return now<int(entry.until) or not entry.wave.pending.is_empty()

static func cancel_guardian(game:Node,slot:int,token:int)->void:
	# A cut guardian loses its unspent lane and follow-up only. A released
	# receipt may still be settling and retains its original source identity.
	for entry in game.enemy_hazards.duplicate():
		if owns(entry) and entry.kind==LANE_KIND and not entry.started and entry.source_commitment.slot==slot and entry.source_commitment.token==token:Delivery.retire(game,entry)

static func hint(entry:Dictionary,now:int)->Dictionary:
	if now<int(entry.launch):return {}
	var result:Dictionary={"id":-1000-int(entry.id),"role":entry.kind,"from":Rules.pack(Vector3.ZERO),"to":Rules.pack(entry.point),"radius":entry.radius,
		"active":entry.started,"remaining":maxf(0.0,float(int(entry.activate)-now)*.001),
		"elapsed":clampf(float(now-int(entry.launch))/float(maxi(1,int(entry.activate)-int(entry.launch))),0.0,1.0),
		"total":float(int(entry.activate)-int(entry.launch))*.001,
		"decay":clampf(float(now-int(entry.activate))/Rules.IMPACT_VISUAL_MS,0.0,1.0)}
	if entry.kind==RING_KIND:
		result.inward=entry.get("inward",false)
		result.inner=entry.inner;result.band=entry.band;result.cue="Ring %d / %d"%[int(entry.band)+1,Rules.RINGS.size()-1]
		if result.inward:result.cue="Inward · "+result.cue
	elif entry.kind==PETAL_KIND:
		result.axis=entry.axis;result.half=entry.half
		result.cue="Split petals" if entry.half==0 else "Petals switch"
	else:
		result.meet=entry.shape.meet;result.width=entry.shape.width;result.tip=entry.shape.tip;result.enhancement=entry.enhancement;result.slot=entry.source_commitment.slot
		result.cue="Extended cone" if entry.enhancement=="extended" else "Echo cone" if entry.enhancement=="repeat_hit" else "Second charge" if entry.enhancement=="repeat" else "Cones meet"
	return result
