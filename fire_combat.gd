extends RefCounted
const Effects = preload("res://enemy_affinity_effects.gd")
const OutgoingHits = preload("res://outgoing_hits.gd")

const Catalog = preload("res://affinity_card_catalog.gd")
const SEQUENCE := "fire_card_sequence"
const STOKING := "fire_stoking_targets"
const CARD_FIELDS := [SEQUENCE, STOKING]
const Sources = preload("res://affinity_status_source.gd")
const PlayerLifecycle = preload("res://player_lifecycle.gd")

const Clock = preload("res://affinity_time.gd")
const Footprint = preload("res://core_footprint.gd")
const BURNING := "affinity_burning"
const RESPONSE := "affinity_ember_response"
const COLOR := Color("#f29b57")
const RADIUS := 2.4
const RESPONSE_MS := 4500
const BURN_MS := 3000
const TICK_MS := 250
const TICK_HP_PER_STACK := .125
const DECAY_MS := 500
const DECAY_STACKS := 8
# Provisional linear loss: doubling maintained input doubles high-intensity
# equilibrium. Below 80 stacks the existing eight-stack decay is unchanged.
const DECAY_PERCENT := 10
const FIELD_APPLICATION_MS := 750
const APPLICATION_STACKS := {"core":16,"form":8,"catalyst":12}
const FIELD_MS := 3200
const HALF_LENGTH := 2.15
const WIDTH := .68
const COOLDOWN_MS := 8000
const QUALITY := {
	"ordinary": {"stack_bonus": 0, "impact_hp": 8, "burst_hp": 5},
	"refined": {"stack_bonus": 4, "impact_hp": 12, "burst_hp": 8},
}
const VERSION_DATA := [RADIUS, RESPONSE_MS, BURN_MS, TICK_MS, TICK_HP_PER_STACK, DECAY_MS, DECAY_STACKS, DECAY_PERCENT, FIELD_APPLICATION_MS, APPLICATION_STACKS, FIELD_MS, HALF_LENGTH, WIDTH, COOLDOWN_MS, QUALITY, "stoking_per_target", "manual_fire_actions_v1"]


static func description(slot: String, quality: String, resolved: Dictionary = {}) -> String:
	var p: Dictionary = QUALITY[quality] if resolved.is_empty() else resolved
	var line: String = {
		"core": "Ember Wake · %.1f s burning-root trail. %d HP on first contact per enemy, then maintains Burning. %.1f s cooldown." % [(FIELD_MS+int(p.get("field_duration_ms",0))) / 1000.0, p.impact_hp, COOLDOWN_MS / 1000.0],
		"form": "Burning Strikes · Direct weapon contacts ignite the enemies actually hit.",
		"catalyst": "Fire Catalyst · Offensive class skills ignite. An actual block bursts for %d HP and ignites within %.1f m. Mapped healing and movement can grant a %.1f s single-use response to an unblocked enemy hit you survive." % [p.burst_hp, RADIUS, RESPONSE_MS / 1000.0],
	}[slot]
	return line + "\nApplies %d shared Burning stacks. Each stack deals %.3f damage every %.2f s; fractional damage carries between ticks. Every %.1f s, lose %d%% of current intensity (rounded up), at least %d stacks. No fixed intensity ceiling. A contributor expires %.1f s after its last application. The field adds stacks at most once per %.2f s per enemy." % [
		APPLICATION_STACKS[slot]+int(p.stack_bonus),TICK_HP_PER_STACK,TICK_MS/1000.0,DECAY_MS/1000.0,DECAY_PERCENT,DECAY_STACKS,BURN_MS/1000.0,FIELD_APPLICATION_MS/1000.0]



static func count(status: Dictionary) -> int:
	var total:=0
	for row in status.get("contributors",{}).values(): total+=int(row.stacks)
	return total

## Old suspended contributions may mix historical spread and direct stacks.
## Retain their full damage and consumption, but never guess spread provenance.
static func eligible(row: Dictionary) -> int:
	return clampi(int(row.get("eligible_stacks",0)),0,int(row.get("stacks",0)))

## Shared decay and expenditure remove a proportional share of each bucket.
## Round eligible loss upward, never converting a surviving secondary stack
## into direct Burning, even when an application refreshes a mixed row.
static func remove_stacks(row: Dictionary, amount: int) -> void:
	var total:=int(row.stacks)
	var used:=clampi(amount,0,total)
	if used==0:return
	var direct:=eligible(row)
	var direct_loss:=clampi(ceili(float(used)*float(direct)/float(total)),maxi(0,used-(total-direct)),mini(used,direct))
	row.eligible_stacks=direct-direct_loss
	row.stacks=total-used
	if row.eligible_stacks==0:row.secondary_only=true

## Round the percentage upward using integer arithmetic without total*percent
## overflow. Work is per contributor (at most four), never per stack.
static func decay_amount(total: int) -> int:
	@warning_ignore("integer_division")
	var proportional := (total/100)*DECAY_PERCENT + ((total%100)*DECAY_PERCENT+99)/100
	return mini(total,maxi(DECAY_STACKS,proportional))

static func prune(game: Node, status: Dictionary, at: int) -> void:
	for key in status.contributors.keys():
		var row: Dictionary=status.contributors[key]
		if int(row.until)<=at or int(row.stacks)<=0 or not Sources.current(game,row): status.contributors.erase(key)

static func deal_tick(game: Node, target: int, status: Dictionary, now: int) -> void:
	var owner := Sources.dominant(status.contributors,"stacks")
	var hp := Sources.whole_tick(status,count(status)*Sources.units(TICK_HP_PER_STACK))
	if hp>0 and not owner.is_empty(): OutgoingHits.affinity_and_clear(game,int(owner.actor),target,hp,now,COLOR,status.contributors.values().all(func(row):return row.get("secondary_only",false)),{"stat_affinity":"Burning","stat_weights":Sources.damage_weights(game,status.contributors.values(),"stacks")})

static func advance(game: Node, target: int, elapsed: int, now: int) -> Dictionary:
	var actor := Effects.read(game,target)
	var status: Dictionary=actor.get(BURNING,{})
	if status.is_empty(): return {}
	if not Sources.target_current(game,target,status):
		actor.erase(BURNING)
		return {}
	# Apply decay before a tick at the same instant. Decay removes the oldest
	# contributing activation first, with peer-ID ties. No source gets its own clock.
	while mini(int(status.next),int(status.decay))<=elapsed:
		var at := mini(int(status.next),int(status.decay))
		prune(game,status,at)
		if status.contributors.is_empty(): break
		if int(status.decay)<=int(status.next):
			status.decay+=DECAY_MS
			var remaining := decay_amount(count(status))
			var ordered: Array=status.contributors.keys()
			ordered.sort_custom(func(a,b):
				var left: Dictionary=status.contributors[a];var right: Dictionary=status.contributors[b]
				return int(left.activation)<int(right.activation) or (left.activation==right.activation and int(left.actor)<int(right.actor)))
			for key in ordered:
				if remaining<=0: break
				var row: Dictionary=status.contributors[key]
				var budget:=mini(remaining,int(row.stacks))
				var denominator:=100+int(row.get("retention_rating",0))
				# Fixed-point carry makes every efficiency copy useful even at low intensity.
				# Decompose before multiplication, as in the existing decay arithmetic.
				@warning_ignore("integer_division")
				var loss_units: int=(budget/denominator)*100000+((budget%denominator)*100000)/denominator+int(row.get("decay_remainder",0))
				@warning_ignore("integer_division")
				var removed: int=loss_units/1000
				row.decay_remainder=loss_units%1000
				remove_stacks(row,removed);remaining-=budget
				if int(row.stacks)<=0: status.contributors.erase(key)
		else:
			status.next+=TICK_MS
			deal_tick(game,target,status,now)
			if game.persistence_session.is_blocked() or not Sources.target_current(game,target,status): return {}
	prune(game,status,elapsed)
	if status.contributors.is_empty():
		actor.erase(BURNING)
		return {}
	return status

static func identity(row: Dictionary) -> Dictionary:
	return {"actor":row.actor,"binding":row.binding,"life":row.life,"epoch":row.epoch,
		"activation":row.activation,"slot":row.slot,"quality":row.quality,"item":row.item}


static func interval_with_tempo(interval_ms: int, percent: int) -> int:
	return maxi(preload("res://affinity_card_ledger.gd").STRIKE_MIN_MS,roundi(interval_ms/(1.0+maxi(0,percent)/100.0)))


static func tempo_percent(game: Node, player: Dictionary, now: int) -> int:
	var row: Dictionary=player.get(SEQUENCE,{})
	return int(row.get("tempo_percent",0)) if not row.is_empty() and Sources.current(game,row) and now<int(row.get("tempo_until",0)) else 0


static func form_sequence(game: Node, event: RefCounted, target: int, q: Dictionary, already: bool, now: int) -> int:
	if event.source!="form" or int(q.get("stoking_stacks",0))+int(q.get("tempo_percent",0))==0: return 0
	var p: Dictionary=game.players[event.actor]
	# Retain the existing player-wide Feverish Tempo sequence. Stoking's
	# Burning bonus is independent and can never read this global hit count.
	var old: Dictionary=p.get(SEQUENCE,{})
	var current: bool=not old.is_empty() and Sources.current(game,old) and now<int(old.get("until",0))
	var row: Dictionary=old if current else Sources.capture(event)
	if int(row.get("activation",-1))!=event.identity or not row.has("hits"):
		row.hits=int(row.get("hits",0))+1 if current else 1
		row.activation=event.identity
	row.until=now+int(Catalog.DEFINITIONS.stoking_strikes.tuning.window_ms)
	if already and int(q.get("tempo_percent",0))>0 and int(row.hits)>1:
		row.tempo_percent=(int(row.hits)-1)*int(q.tempo_percent)
		row.tempo_until=now+int(Catalog.DEFINITIONS.feverish_tempo.tuning.duration_ms)
	p[SEQUENCE]=row
	return stoking_bonus(game,event,target,int(q.get("stoking_stacks",0)),now)


static func stoking_bonus(game: Node, event: RefCounted, target: int, per_hit: int, now: int) -> int:
	if per_hit<=0: return 0
	# One bounded slot per live encounter member, with the actual spawn token,
	# world epoch and player life/binding guarding recycled enemy slots.
	var targets: Dictionary=game.players[event.actor].get_or_add(STOKING,{})
	for slot: int in targets.keys():
		var previous: Dictionary=targets[slot]
		if now>=int(previous.until) or not Sources.current(game,previous) or not Sources.target_current(game,slot,previous):
			targets.erase(slot)
	var row: Dictionary=targets.get(target,{})
	if row.is_empty():
		row=Sources.capture(event)
		row.token=game.encounter.spawn_identity(target)
		row.hits=0
	if not event.take_response("stoking/%d/%d" % [target,row.token]):
		return maxi(0,int(row.hits)-1)*per_hit
	row.hits=int(row.hits)+1
	row.activation=event.identity
	row.until=now+int(Catalog.DEFINITIONS.stoking_strikes.tuning.window_ms)
	targets[target]=row
	return (int(row.hits)-1)*per_hit


static func fits(existing: int, offered: int) -> bool:
	@warning_ignore("integer_division")
	var exact_stacks: int=(Sources.MAX_INTEGER-(Sources.UNITS_PER_HP-1))/Sources.units(TICK_HP_PER_STACK)
	return offered>0 and Sources.sum_fits(existing,offered) and existing+offered<=exact_stacks

static func apply_stacks(game: Node, source: Dictionary, target: int, offered: int,
		q: Dictionary, now: int, native := true) -> Dictionary:
	if not game.multiplayer.is_server() or not Sources.current(game,source) or game.persistence_session.is_blocked() or not game.encounter.alive(target) or offered<=0: return {}
	var elapsed:=Clock.now(game)
	var status:=advance(game,target,elapsed,now)
	if game.persistence_session.is_blocked() or not game.encounter.alive(target): return {}
	var fresh:=status.is_empty()
	if fresh:status={"epoch":source.epoch,"token":game.encounter.spawn_identity(target),"contributors":{},"next":elapsed+TICK_MS,"decay":elapsed+DECAY_MS,"remainder":0}
	var existing:=count(status)
	if not fits(existing,offered):
		preload("res://diagnostic_journal.gd").event("combat","affinity_application_rejected",{"family":"fire","actor":source.actor,"reason":"integer_representation"})
		return {}
	var key:=Sources.key(source)
	var row: Dictionary=status.contributors.get(key,identity(source))
	row.eligible_stacks=eligible(row)+offered if native else eligible(row)
	row.stacks=int(row.get("stacks",0))+offered
	row.until=elapsed+BURN_MS
	row.retention_rating=maxi(int(row.get("retention_rating",0)),int(q.get("retention_rating",0)))
	if native:
		row.secondary_only=false
	elif not row.has("secondary_only"): row.secondary_only=true
	status.contributors[key]=row
	Effects.edit(game,target)[BURNING]=status
	if fresh: deal_tick(game,target,status,now)
	return status


static func ignite(game: Node, event: RefCounted, target: int, now: int) -> void:
	var source:=Sources.capture(event)
	if not Sources.current(game,source) or not game.encounter.alive(target): return
	var spawn: int=game.encounter.spawn_identity(target)
	var status:=advance(game,target,Clock.now(game),now)
	if game.persistence_session.is_blocked() or not game.encounter.alive(target,spawn): return
	var already:=count(status)>0
	var q: Dictionary=event.potency()
	var bonus:=int(q.get("stack_bonus",0))+form_sequence(game,event,target,q,already,now)
	if already and event.source == "core":
		bonus += int(q.get("rekindled_stacks", 0))
	if already and event.source=="catalyst":bonus+=int(q.get("burning_target_stacks",0))
	if bonus<0 or not Sources.sum_fits(int(APPLICATION_STACKS[event.source]),bonus):return
	var offered:=int(APPLICATION_STACKS[event.source])+bonus
	status=apply_stacks(game,source,target,offered,q,now)
	if status.is_empty() or not Sources.target_current(game,target,status):return
	if event.source=="catalyst" and int(q.get("resonance_percent",0))>0 and event.take_response("fire_resonance"):
		var point: Vector3=game.enemy_position(target)
		var radius:=float(Catalog.DEFINITIONS.ember_resonance.tuning.radius_m)
		var stacks:=maxi(1,roundi(offered*float(q.resonance_percent)/100.0))
		for victim in game.skill_area_targets(point,radius,point):
			if victim!=target:apply_stacks(game,source,victim,stacks,q,now,false)


static func active_tuning(game: Node, id: String) -> Dictionary:
	var tuning: Dictionary=Catalog.DEFINITIONS[id].tuning.duplicate()
	var editor=game.developer_tuning
	if editor!=null and editor.authorized(game):
		for property_name in tuning:
			if property_name!="minimum_remaining":tuning[property_name]=editor.applied(id+"."+property_name)
	return tuning

static func owned_row(game: Node, status: Dictionary, peer: int) -> Dictionary:
	for row: Dictionary in status.get("contributors",{}).values():
		if int(row.actor)==peer and Sources.current(game,row):return row
	return {}

## Capture all current candidates before making any expenditure or damage.
## The area helper applies the same clear-line admission as other area skills.
static func prepare_active(game: Node, peer: int, id: String, tuning: Dictionary, conversion: int, now: int) -> Dictionary:
	var center: Vector3=game.players[peer].pos
	var epoch: int=game.participation.epoch()
	var candidates: Array=[]
	for target in game.skill_area_targets(center,float(tuning.activation_radius_m),center):
		var status:=advance(game,target,Clock.now(game),now)
		if game.persistence_session.is_blocked() or game.participation.epoch()!=epoch:return {}
		if not game.encounter.alive(target):continue
		candidates.append({"target":target,"token":game.encounter.spawn_identity(target),"point":game.enemy_position(target),
			"status":status,"row":owned_row(game,status,peer)})
	if id=="wildfire":
		var best: Dictionary={}
		# skill_area_targets is in ascending stable roster slot order. Explicit
		# tie-breaker keeps the result independent of dictionary order.
		for candidate in candidates:
			var amount:=eligible(candidate.row)
			if amount>0 and (best.is_empty() or amount>eligible(best.row) or (amount==eligible(best.row) and candidate.target<best.target)):
				best=candidate
		if best.is_empty():return {}
		var stacks:=maxi(1,roundi(float(eligible(best.row))*float(tuning.spread_percent)/100.0))
		var recipients: Array=[]
		for candidate in candidates:
			if candidate.target!=best.target and fits(count(candidate.status),stacks):
				candidate.unlit = count(candidate.status) == 0
				recipients.append(candidate)
		if recipients.is_empty():return {}
		return {"source":identity(best.row),"origin":best.point,"stacks":stacks,"retention":{"retention_rating":best.row.get("retention_rating",0)},"recipients":recipients}
	var explosions: Array=[]
	for candidate in candidates:
		if candidate.row.is_empty():continue
		var owned:=int(candidate.row.stacks)
		var spend:=mini(owned-int(tuning.minimum_remaining),maxi(1,floori(float(owned)*float(tuning.consume_percent)/100.0)))
		var hp:=roundi(float(spend)*float(conversion)*float(tuning.damage_scale_percent)/10000.0)
		if spend<=0 or hp<=0:continue
		var victims: Array=[]
		for victim in game.skill_area_targets(candidate.point,float(tuning.radius_m),candidate.point):
			victims.append({"target":victim,"token":game.encounter.spawn_identity(victim)})
		if not victims.is_empty():
			candidate.spent=spend;candidate.hp=hp;candidate.victims=victims
			explosions.append(candidate)
	return {} if explosions.is_empty() else {"explosions":explosions}

static func execute_active(game: Node, peer: int, id: String, plan: Dictionary, tuning: Dictionary, now: int) -> void:
	var cards = load("res://affinity_cards.gd")
	if id=="wildfire":
		var root_ms: int = cards.amount(game.players[peer], "cinder_clutch")
		for member in plan.recipients:
			if not Sources.current(game,plan.source) or game.persistence_session.is_blocked():break
			if not game.encounter.alive(member.target,member.token):continue
			if apply_stacks(game,plan.source,member.target,plan.stacks,plan.retention,now,false).is_empty():continue
			if game.persistence_session.is_blocked() or not Sources.current(game, plan.source):break
			if root_ms > 0 and member.unlit and game.encounter.alive(member.target, member.token):
				load("res://combat_status.gd").root(game, member.target, now + root_ms)
			game.emit_combat_event("ability","wildfire",plan.origin,member.point,.65,COLOR,0.55,peer,{"label":""})
			preload("res://diagnostic_journal.gd").event("combat","wildfire",{"actor":peer,"target":member.target,"stacks":plan.stacks})
		return
	# Spend every admitted contribution before any explosion. Neither another
	# player's stacks nor new stacks from callbacks can enter this activation.
	for blast in plan.explosions:
		remove_stacks(blast.row,blast.spent)
	var pull_m: float = cards.amount(game.players[peer], "backdraft") / 100.0
	var pulled := {}
	for blast in plan.explosions:
		if game.persistence_session.is_blocked() or not Sources.current(game,blast.row):break
		game.emit_combat_event("ability","flashover",blast.point,blast.point,.65,COLOR,float(tuning.radius_m),peer,{"label":""})
		for victim in blast.victims:
			if game.persistence_session.is_blocked() or not Sources.current(game,blast.row):break
			if game.encounter.alive(victim.target,victim.token):
				var hit := OutgoingHits.affinity_world(game,peer,victim.target,blast.hp,now,COLOR,true,{"stat_affinity":"Flashover","damage_cue":"flashover"})
				if pull_m > 0.0 and int(hit.get("applied_hp",0)) > 0 and victim.target != blast.target and not pulled.has(victim.token) \
						and Sources.current(game,blast.row) and not game.persistence_session.is_blocked() and game.encounter.alive(victim.target,victim.token):
					pulled[victim.token] = true
					load("res://subclass_combat.gd").pull(game, victim.target, blast.point, pull_m, now)
		preload("res://diagnostic_journal.gd").event("combat","flashover",{"actor":peer,"target":blast.target,"spent":blast.spent,"hp":blast.hp})


static func tick(game: Node, elapsed: int, now: int) -> void:
	if not game.multiplayer.is_server():return
	var epoch: int=game.participation.epoch()
	for target in range(-1,game.encounter.scout_count()):
		if game.participation.epoch()!=epoch or game.persistence_session.is_blocked():return
		if Effects.read(game,target).has(BURNING):
			advance(game,target,elapsed,now)


static func field(game: Node, cast: Dictionary, now: int) -> bool:
	var elapsed := Clock.now(game)
	if not cast.grown:
		cast.grown = true
		cast.field_started = elapsed
		cast.field_until = elapsed + FIELD_MS + int(cast.affinity_action.potency().get("field_duration_ms",0))
		cast.shapes = Footprint.build(game.battlefield, cast, cast.cast_origin)
		cast.next_maintain = elapsed
		cast.stack_ready = {}
		for shape in cast.shapes:
			game.emit_combat_event("ability", "ember_trail", shape.from, shape.to, (int(cast.field_until)-elapsed) / 1000.0, COLOR, WIDTH, cast.owner,
				{"label": "Ember Wake", "core_shapes": Footprint.encode(cast.shapes)})
	if elapsed >= int(cast.field_until):
		return true
	if elapsed < int(cast.next_maintain):
		return false
	cast.next_maintain = elapsed + 80
	for target in Footprint.targets(game, cast.shapes, cast.center):
		var first: bool = cast.affinity_action.publish(game, "core_action", "impact", game.encounter.contact_key(target), now, {"enemy": target})
		var token: String = game.encounter.contact_key(target)
		if first:
			cast.stack_ready[token]=elapsed+FIELD_APPLICATION_MS
		elif elapsed>=int(cast.stack_ready.get(token,0)):
			cast.stack_ready[token]=elapsed+FIELD_APPLICATION_MS
			ignite(game,cast.affinity_action,target,now)
	return false


static func on_event(game: Node, event: RefCounted, kind: String, details: Dictionary, now: int) -> void:
	match kind:
		"core_action":
			OutgoingHits.affinity_and_clear(game, event.actor, int(details.enemy), int(event.potency().impact_hp), now, COLOR)
			ignite(game, event, int(details.enemy), now)
		"weapon_contact", "class_contact", "incoming_hit":
			ignite(game, event, int(details.enemy), now)
		"actual_block":
			var center: Vector3 = details.center
			game.emit_combat_event("ability", "ember_guard", center, center, .55, COLOR, RADIUS, details.recipient, {"label": "Ember Ward"})
			for enemy in game.skill_area_targets(center, RADIUS, center):
				OutgoingHits.affinity_and_clear(game, event.actor, enemy, int(event.potency().burst_hp), now, COLOR)
				ignite(game, event, enemy, now)
		"class_action":
			var response: String = details.get("response", "")
			match response:
				"recipient_ember_response", "self_ember_response":
					var recipients: Array = [event.actor] if response == "self_ember_response" else details.recipients
					for id in recipients:
						if game.players.has(id) and game.Life.alive(game.players[id]):
							game.players[id][RESPONSE] = {"event": event, "until": Clock.now(game) + RESPONSE_MS}
				"burn":
					var enemies: Array = details.enemies
					if details.get("target_scope") == "designated_area":
						enemies = game.skill_area_targets(details.center, details.radius, details.center)
					for enemy in enemies:
						ignite(game, event, enemy, now)


static func incoming(game: Node, recipient: Dictionary, id: int, now: int) -> void:
	var response: Dictionary = recipient.get(RESPONSE, {})
	if response.is_empty():
		return
	if Clock.now(game) >= int(response.until) or response.event.epoch != game.participation.epoch():
		recipient.erase(RESPONSE)
		return
	var target: int = game.tactics.attacking_slot()
	if not game.encounter.alive(target):
		return
	recipient.erase(RESPONSE)
	response.event.publish(game, "incoming_hit", str(id), game.encounter.contact_key(target), now, {"enemy": target})
