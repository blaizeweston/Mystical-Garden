extends RefCounted
## A wave is a bounded record in the existing enemy-hazard timeline. This
## owner contributes geometry and receipt claims; incoming hit/settlement
## still owns HP, defenses, statistics and all persistence outcomes.
const Wave=preload("res://mob_sim/abilities/expanding_wave.gd")
const Hits=preload("res://enemy_attack_hits.gd")
const Life=preload("res://expedition_life.gd")
const Lifecycle=preload("res://player_lifecycle.gd")
const Incoming=preload("res://incoming_player_hit.gd")
const Definitions=preload("res://mob_sim/definitions/definition_loader.gd")
const Enums=preload("res://mob_sim/definitions/definition_enums.gd")
const KIND:="rootwrought_wave"

static func xz(point:Vector3)->Vector2:return Vector2(point.x,point.z)

static func admit(game:Node,source_origin:Vector3,center:Vector3,inner:float,outer:float,now:int,duration:int,heavy:float,damage:float,commitment:Dictionary)->bool:
	if not game.multiplayer.is_server() or not game.participation.active() or not game.persistence_session.can_simulate() or game.Bosses.free_hazard_slots(game)<=0:return false
	if commitment.is_empty() or not Hits.commitment_is_current(game,commitment):return false
	var state:=Wave.begin(inner,outer)
	game.enemy_hazard_serial+=1
	var entry:Dictionary={"id":game.enemy_hazard_serial,"kind":KIND,"point":center,"radius":outer,"activate":now,"until":now+duration,"next":now,"damage":damage,"heavy_damage":heavy,"source_commitment":commitment.duplicate(),"wave":state}
	if not valid(entry):return false
	for peer in game.players:
		var actor:Dictionary=game.players[peer]
		var life:=eligible(actor,peer,commitment)
		if life>0 and actor.pos.distance_to(center)<=inner and game.battlefield.combat_sight(center,actor.pos):Wave.queue(state,life,true)
	# Install the actual bounded release before any lethal guarded callback.
	# A rollback retains the pending captured contact, not a spent receipt.
	game.enemy_hazards.append(entry)
	preload("res://enemy_move_feedback.gd").release(game,"boulder_center",source_origin,center,inner,Color("#d5b58d"))
	game.Journal.event("combat","rootwrought_slam_center",{"actor":commitment.token,"hazard":entry.id,"move":"colossus_boulder_slam","floor":game.participation.floor()})
	game.Journal.event("combat","rootwrought_slam_wave",{"actor":commitment.token,"hazard":entry.id,"center":center,"inner":inner,"outer":outer,"floor":game.participation.floor()})
	tick(game,entry,now)
	return true

static func eligible(actor:Dictionary,peer:int,commitment:Dictionary)->int:
	var life:=Lifecycle.generation(actor)
	return life if life>0 and Life.alive(actor) and (peer!=int(commitment.get("target",0)) or life==int(commitment.get("target_life",-1))) else -1

static func current(game:Node,entry:Dictionary)->bool:
	if not game.participation.active() or not Hits.commitment_is_current(game,entry.source_commitment):return false
	return present(game,entry)

static func present(game:Node,entry:Dictionary)->bool:
	for active in game.enemy_hazards:
		if is_same(active,entry):return true
	return false

static func retire(game:Node,entry:Dictionary)->void:
	for index in game.enemy_hazards.size():
		if is_same(game.enemy_hazards[index],entry):game.enemy_hazards.remove_at(index);return

## Process previously captured recipients before sampling a further radius.
## A verified rollback or uncertain durability must never spend the receipt.
static func deliver_pending(game:Node,entry:Dictionary,now:int)->bool:
	var state:Dictionary=entry.wave
	var commitment:Dictionary=entry.source_commitment
	while not state.pending.is_empty():
		if not current(game,entry) or not game.persistence_session.can_simulate():return false
		var pending:Dictionary=state.pending[0]
		var recipient:=0
		for peer in game.players:
			if eligible(game.players[peer],peer,commitment)==int(pending.life):recipient=peer;break
		if recipient==0:
			Wave.claim(state)
			continue
		var outcome:Dictionary={}
		var damage:=float(entry.heavy_damage) if pending.heavy else float(entry.damage)
		game.tactics.resolve_attack_from(int(commitment.slot),func():outcome.merge(Incoming.resolve_world(game,recipient,int(pending.life),now,damage,0,entry.point,true)))
		if int(outcome.get("kind",Incoming.Outcome.REJECTED))==Incoming.Outcome.UNCOMMITTED:return false
		if not current(game,entry):return false
		if game.enemy_framework!=null:game.enemy_framework.credit_applied_contact(int(commitment.slot),int(commitment.token),recipient,int(outcome.get("applied_hp",0)))
		# Guarded/grace/deflected outcomes are legitimate consumed contacts,
		# never a second damage opportunity for a later outer-band crossing.
		Wave.claim(state)
		if not game.persistence_session.can_simulate():return false
	return true

## True retains the record. A late frame sweeps the actual remaining radial
## band before retirement; participants behind the already passed front do
## not receive retroactive damage.
static func tick(game:Node,entry:Dictionary,now:int)->bool:
	if not current(game,entry) or not valid(entry):return false
	if not deliver_pending(game,entry,now):return true
	var state:Dictionary=entry.wave
	var fraction:=float(now-int(entry.activate))/float(maxi(1,int(entry.until)-int(entry.activate)))
	var next:=Wave.next_front(state,fraction)
	if next>float(state.front):
		var origin:Vector3=entry.point
		for peer in game.players:
			var actor:Dictionary=game.players[peer]
			var life:=eligible(actor,peer,entry.source_commitment)
			if life<=0 or not Wave.is_new(state,life):continue
			if Wave.intersects(state,xz(origin),xz(actor.pos),next) and game.battlefield.combat_sight(origin,actor.pos):Wave.queue(state,life,false)
		state.front=next
		if not deliver_pending(game,entry,now):return true
	return float(state.front)<float(state.outer) or not state.pending.is_empty()

static func valid(entry:Dictionary)->bool:
	if entry.get("kind")!=KIND or not entry.get("point") is Vector3 or not entry.point.is_finite() or not entry.get("wave") is Dictionary or not entry.get("source_commitment") is Dictionary:return false
	var authored=Definitions.shared().ability("colossus_boulder_slam")
	if authored==null:return false
	var effect=authored.effects[1]
	if effect.kind!=Enums.Effect.WAVE or not Wave.valid(entry.wave,float(authored.shape.radius),float(effect.radius)):return false
	for key in ["id","activate","until","next"]:
		if not entry.get(key) is int:return false
	if entry.id<=0 or entry.until-entry.activate!=effect.duration_ms:return false
	for key in ["radius","damage","heavy_damage"]:
		if not (entry.get(key) is int or entry.get(key) is float) or not is_finite(float(entry[key])) or entry[key]<=0.0:return false
	if not is_equal_approx(float(entry.radius),float(effect.radius)) or not is_equal_approx(float(entry.damage)/float(entry.heavy_damage),effect.scale/authored.effects[0].scale):return false
	var source:Dictionary=entry.source_commitment
	for key in ["slot","token","epoch","target","target_life"]:
		if not source.get(key) is int:return false
	if source.slot< -1 or source.token<0 or source.epoch<0:return false
	if entry.wave.pending.size()>4 or entry.wave.contacts.size()>4*(ceili(float(effect.duration_ms)/16.0)+1):return false
	return entry.wave.contacts.all(func(life):return life>0) and entry.wave.pending.all(func(contact):return contact.life>0)

static func valid_saved(game:Node)->bool:
	for entry in game.enemy_hazards:
		if entry.get("kind","")==KIND and not valid(entry):return false
	return true

static func hint(entry:Dictionary,now:int)->Dictionary:
	var at:Vector3=entry.point
	return {"id":-1000-int(entry.id),"role":"rootwrought_wave","from":[at.x,0,at.z],"to":[at.x,0,at.z],"radius":float(entry.wave.front),"inner":float(entry.wave.inner),"outer":float(entry.wave.outer),"remaining":maxf(0,(entry.until-now)/1000.0),"active":true}
