extends RefCounted
const Grave=preload("res://enemy_gravegraft.gd")
const Loader=preload("res://mob_sim/definitions/definition_loader.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Wilt=preload("res://tests/support/wiltshade_case.gd")
const Brood=preload("res://tests/support/sporemidden_case.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const Clock=preload("res://combat_clock.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const RITE:="pallbearer_tether"
const FALLBACK:="support_desperate_lash"

static func config()->Dictionary:return Loader.shared().ability(RITE).revival
static func lock(game:Node,slot:int,ability:=RITE)->bool:
	if Wilt.lock(game,slot,ability):return true
	var body:Dictionary=game.encounter.scout(slot)
	var sim=game.enemy_framework.sim
	print("Gravegraft fixture failed lock: ",{"wanted":ability,"actual":body.get("attack",{}).get("framework_release",{}).get("ability","none"),"status":game.status,"ready":body.ready-Clock.now(),"targets":Grave.targets(game,slot,config()),"source":body.pos,"player":game.players[1].pos,"source_hp":game.encounter.hp(slot),"mana":sim.pool.mana[slot] if sim!=null else -1,"available":sim.pool.revival_available[slot] if sim!=null else -1,"behaviour":sim.pool.behaviour[slot] if sim!=null else -1,"ready_mask":sim.rules.attack_ready(slot,0,sim.clock.tick) if sim!=null else false})
	for candidate in game.encounter.scout_count():
		if not game.encounter.can_reanimate(candidate):continue
		var at:Vector3=game.encounter.position(candidate)
		print("Revival candidate ",candidate," at ",at," distance ",at.distance_to(body.pos)," safe ",Grave.safe(game,at)," line ",game.battlefield.clear_line(body.pos,at)," spawn ",game.battlefield.can_spawn(at)," roster ",game.encounter.scout_views().map(func(s):return [s.kind,s.pos,s.hp,s.get("consumed_corpses",[])]))
	return false
static func die(game:Node,slot:int,peer:int=1)->bool:
	var at:Vector3=game.encounter.position(slot)
	Outgoing.hit_world(game,peer,slot,at,{"damage":1000.0,"knockback":0.0},Clock.now())
	return not game.encounter.alive(slot)
static func warning(game:Node,point:Vector3)->bool:
	return game.attack_hints_snapshot().any(func(h):return h.role=="corpse_tether" and h.get("cue","")=="Reanimation tether" and Lob.world_point(h.to).is_equal_approx(point))

static func practice_setup(game:Node)->Dictionary:
	var caster:Dictionary=game.encounter.scout(0);var ally:Dictionary=game.encounter.scout(1)
	if int(caster.get("kind",-1))!=15 or int(ally.get("kind",-1))!=0:return {}
	for i in 24:
		var direction:=Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))
		var corpse:Vector3=caster.pos+direction*2.8
		var observer:Vector3=caster.pos-direction*3.0
		if not game.battlefield.can_spawn(corpse) or not game.battlefield.can_spawn(observer) or not game.battlefield.clear_line(caster.pos,corpse,.45) or not game.battlefield.clear_line(caster.pos,observer,.45):continue
		ally.pos=corpse;ally.ready=Clock.now()+60000;ally.rooted_until=Clock.now()+60000
		caster.rooted_until=Clock.now()+60000;caster.engaged=true
		game.players[1].pos=observer
		return {"caster":0,"fighter":1,"observer":observer}
	return {}

static func receipts(game:Node)->Dictionary:
	var stats:Dictionary=game.expedition_statistics.savepoint()
	var xp:=0
	for row in stats.rows.values():xp+=int(row.get("xp",0))
	return {"kills":game.encounter_kill_records.size(),"defeats":Wilt.defeat_count(game),"xp":xp,"drops":game.wild_item_drops.size(),"rewards":game.monster_rewards.savepoint().receipts}

static func exercise(game:Node,setup:Dictionary)->String:
	var source:int=setup.caster;var fallen:int=setup.fighter
	var caster:Dictionary=game.encounter.scout(source);var fighter:Dictionary=game.encounter.scout(fallen)
	var player:Dictionary=game.players[1];var origin:Vector3=caster.pos
	var old_token:int=game.encounter.token(fallen);var maximum:int=fighter.max_hp
	if not Grave.targets(game,source,config()).is_empty():return "living or despawned bodies cannot be eligible corpses"
	if not die(game,fallen) or not game.encounter.can_reanimate(fallen,old_token):return "actual confirmed defeat from normal outgoing owner"
	var corpse:Vector3=game.encounter.position(fallen)
	var reward:=receipts(game)
	player.pos=setup.observer
	if not lock(game,source):return "actual independent scripted reanimation while last fighter is defeated"
	var capture:Dictionary=caster.attack.framework_release.revival.duplicate()
	if capture.token!=old_token or capture.slot!=fallen or not warning(game,corpse) or not Grave.Rite.valid(capture,Grave.xz(origin),float(caster.max_hp),config()):return "exact corpse token/position and health values projected in warning"
	var visual:Dictionary=game.stage.scout_models[source]
	game.stage.ensure_enemy(game.stage.support_models[source],visual,game.encounter.scout_codes(Clock.now())[source])
	game.stage.animate_enemy(game.stage.support_models[source],visual,game.stage.WILD_OFFSET+origin,true,.2,caster.attack)
	if visual.model.get_node("FungalBody").scale.y>=.9:return "fungus visibly wilts during the actual rite"
	var before_hp:int=game.encounter.hp(source);var due:int=caster.windup
	# A genuine landed player stagger interrupts the same existing outgoing
	# owner; the player's damage is distinct from any rite health spend.
	Outgoing.hit_world(game,1,source,origin,{"affinity_hp":1,"damage":0.0,"stagger":1200,"knockback":0.0},Clock.now())
	if int(caster.windup)>0:return "accepted player stagger interrupts actual tether"
	var interrupted_hp:int=game.encounter.hp(source)
	Lob.advance_to(game,due+20)
	if game.encounter.alive(fallen) or game.encounter.hp(source)!=interrupted_hp or interrupted_hp>=before_hp:return "interrupted rite leaves body defeated and costs no extra source health"
	# Rebuild an actual warning, then stand on the original site.
	if not lock(game,source):return "fresh rite after interruption"
	player.pos=corpse;before_hp=game.encounter.hp(source)
	Lob.advance_to(game,int(caster.windup))
	if game.encounter.alive(fallen) or game.encounter.hp(source)!=before_hp:return "occupied exact corpse site rejects without health spend"
	player.pos=setup.observer
	if not lock(game,source):return "third actual rite"
	capture=caster.attack.framework_release.revival.duplicate()
	var saved:=Codec.new().encode(game.encounter.savepoint())
	caster.attack.framework_release.revival.cost+=1
	game.enemy_framework.invalidate()
	if game.enemy_framework.prepare():return "tampered captured health cost refuses restore"
	game.encounter.restore_savepoint(Codec.new().decode(saved));game.enemy_framework.invalidate();caster=game.encounter.scout(source)
	if not game.prepare_resumed_enemy_framework() or caster.attack.framework_release.revival!=capture:return "valid exact corpse and cost survive rebuild"
	before_hp=game.encounter.hp(source);due=caster.windup
	Lob.advance_to(game,due-20)
	if game.encounter.hp(source)!=before_hp or game.encounter.alive(fallen):return "no pre-release debit or restoration"
	Lob.advance_to(game,due)
	var next_token:int=game.encounter.token(fallen)
	if game.encounter.hp(source)!=before_hp-int(capture.cost) or game.encounter.hp(fallen)!=int(capture.restored) or game.encounter.scout(fallen).max_hp!=maximum or game.encounter.position(fallen)!=corpse or next_token==old_token or not game.encounter.reanimated(fallen) or game.encounter.scout(fallen).has("summoned"):return "actual health-funded fresh combat life restored at original mark"
	if receipts(game)!=reward:return "revival itself cannot replay rewards or defeat records"
	var stale:=Outgoing.hit_world(game,1,fallen,corpse,{"damage":1000.0},Clock.now(),old_token)
	if not stale.is_empty() or game.encounter.hp(fallen)!=int(capture.restored):return "old projectile/attack token cannot affect restored life"
	var body:Dictionary=game.encounter.scout(fallen)
	caster.ready=Clock.now()+60000
	player.pos=Brood.target(game,corpse,2.0)
	if not Vector3(player.pos).is_finite() or not lock(game,fallen,"rootbound_sweep"):return "restored ally executes actual original base kit"
	player.pos=body.pos
	Lob.advance_to(game,int(body.windup))
	if not die(game,fallen) or game.encounter.can_reanimate(fallen,next_token) or receipts(game)!=reward:return "second actual death cannot reward or create another eligible corpse"
	# The old close fallback still makes a lone Gravegraft fightable.
	# The preceding three legitimate casts spent mana; allow the existing
	# ranged brain and channel owner to recover rather than grant mana.
	var retreat:=Brood.target(game,caster.pos,8.0)
	if not retreat.is_finite():retreat=game.battlefield.entry
	if retreat.distance_to(caster.pos)<=7.0:return "clear channel distance unavailable for fallback fixture"
	player.pos=retreat
	var sim=game.enemy_framework.sim
	var sufficient:float=sim.species.mana_low[sim.pool.species[source]]
	for _tick in 1200:
		Lob.step(game)
		if sim.pool.mana[source]>=sufficient:break
	if sim.pool.mana[source]<sufficient:return "ordinary caster mana channel before lone fallback (%.1f / %.1f)"%[sim.pool.mana[source],sufficient]
	caster.ready=Clock.now()+3000
	player.pos=Brood.target(game,caster.pos,.9)
	if not Vector3(player.pos).is_finite() or not lock(game,source,FALLBACK):return "alone with no eligible corpse, ordinary desperate lash remains"
	var hp:=Vitals.current_hp(player);player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Lob.advance_to(game,int(caster.windup))
	if Vitals.current_hp(player)>=hp:return "fallback actually contacts the player"
	return ""
