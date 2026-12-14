extends RefCounted
const Brood=preload("res://enemy_sporemidden.gd")
const WiltCase=preload("res://tests/support/wiltshade_case.gd")
const Lob=preload("res://tests/support/nightbloom_lob_case.gd")
const Vitals=preload("res://player_vitals.gd")
const Cond=preload("res://player_hit_conditions.gd")
const Clock=preload("res://combat_clock.gd")
const Codec=preload("res://expedition_suspend_codec.gd")
const Outgoing=preload("res://outgoing_hits.gd")
const HATCH:="broodmother_hatch"
const LUNGE:="stalkling_lunge"

static func target(game:Node,origin:Vector3,radius:float)->Vector3:
	for i in 24:
		var at:=origin+Vector3(cos(i*TAU/24.0),0,sin(i*TAU/24.0))*radius
		if game.battlefield.can_spawn(at) and game.battlefield.clear_line(origin,at,.4):return at
	return Vector3.INF

static func children(game:Node)->Array[int]:
	var result:Array[int]=[]
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and int(game.encounter.scout(slot).kind)==Brood.CHILD:result.append(slot)
	return result

static func lock(game:Node,slot:int,ability:String)->bool:return WiltCase.lock(game,slot,ability)

static func warning(game:Node,point:Vector3)->bool:
	return game.attack_hints_snapshot().any(func(h):return h.role=="hatch" and Lob.world_point(h.to).is_equal_approx(point))

static func model(game:Node,slot:int,identity:String)->bool:
	var visual:Dictionary=game.stage.scout_models[slot]
	game.stage.ensure_enemy(game.stage.support_models[slot],visual,game.encounter.scout_codes(Clock.now())[slot])
	var rig:Node3D=visual.model.get_node_or_null("Husk")
	return visual.model.get_meta("prototype_enemy_id","")==identity and rig!=null and rig.runner==(identity=="stalkling") and rig.clip!=null

static func exercise(game:Node,slot:int,verify_trophy:=false)->String:
	var parent:Dictionary=game.encounter.scout(slot)
	var player:Dictionary=game.players[1]
	var origin:Vector3=parent.pos;var far:=target(game,origin,5.3)
	player.pos=far
	if not far.is_finite() or not lock(game,slot,HATCH):return "actual scripted distant hatch"
	var at:Vector3=parent.attack.hatch[0]
	if not warning(game,at) or not model(game,slot,"broodmother"):return "actual warned hatch and parent model"
	var hp:=Vitals.current_hp(player)
	player.pos=at
	Lob.advance_to(game,int(parent.windup))
	if not children(game).is_empty() or int(parent.summons)!=0 or Vitals.current_hp(player)!=hp:return "occupied captured hatch site must refuse without spending birth or causing damage"
	player.pos=far
	if not lock(game,slot,HATCH):return "accepted second hatch attempt"
	var capture:Dictionary=parent.attack.framework_release.duplicate(true)
	at=parent.attack.hatch[0]
	var saved:=Codec.new().encode(game.encounter.savepoint())
	parent.attack.framework_release.hatch[0]+=Vector2(11,0)
	game.enemy_framework.invalidate()
	if game.enemy_framework.prepare():return "outside authored sites must refuse restoration"
	game.encounter.restore_savepoint(Codec.new().decode(saved));game.enemy_framework.invalidate();parent=game.encounter.scout(slot)
	if not game.prepare_resumed_enemy_framework() or parent.attack.framework_release!=capture:return "valid exact hatch commitment must restore without re-selection"
	Lob.advance_to(game,int(parent.windup))
	var live:=children(game)
	if live.size()!=1 or int(parent.summons)!=1 or Vitals.current_hp(player)!=hp:return "actual nondamaging hatch creates one child"
	var child:=live[0];var token:int=game.encounter.token(child);var body:Dictionary=game.encounter.scout(child)
	if game.encounter.position(child)!=at or not body.summoned or not Brood.valid(game,child) or not model(game,child,"stalkling"):return "distinct independent reduced-health model/body at exact marked location"
	player.pos=target(game,at,2.0)
	if not Vector3(player.pos).is_finite() or not lock(game,child,LUNGE):return "actual new independent child lunge"
	var landing:Vector3=body.attack.to
	player.pos=landing;player[Cond.STATE]=player[Cond.STATE].clear_grace()
	hp=Vitals.current_hp(player);var due:int=body.windup
	Lob.advance_to(game,due-20)
	if Vitals.current_hp(player)!=hp:return "child cannot damage before warned lunge resolves"
	Lob.advance_to(game,due)
	if not game.encounter.position(child).is_equal_approx(landing) or Vitals.current_hp(player)>=hp:return "actual certified lunge moves and hits at warning"
	var kills:int=game.encounter_kill_records.size()
	var drops:int=game.wild_item_drops.size()
	var xp:Array=player.character.xp.duplicate()
	var familiarity:Array=player.character.monsters.duplicate()
	var wallet:int=game.wallet_for(player).earned_sparks()
	if verify_trophy:
		var pre_despawn:Dictionary=game.encounter.savepoint()
		game.encounter.despawn(child)
		game.record_enemy_death(child,landing,player.pos,token)
		if game.monster_rewards.pending_count()!=0 or game.wild_item_drops.size()!=drops:return "removing a Stalkling without defeating it cannot pay a sprout"
		game.encounter.restore_savepoint(pre_despawn)
		parent=game.encounter.scout(slot)
	Outgoing.hit_world(game,1,child,landing,{"damage":1000.0,"knockback":0.0},Clock.now())
	if game.encounter.alive(child) or game.encounter_kill_records.size()!=kills:return "child cannot count as an ordinary kill"
	if verify_trophy:
		var key:="%d:%d" % [game.participation.epoch(),token]
		if not game.monster_rewards.experience_awards(key).is_empty() or not game.monster_rewards.pending_profile_ids().is_empty():return "brood receipt cannot report XP or request a profile settlement"
		var frozen:Array=game.monster_rewards.pending_receipts()
		if frozen.size()!=1 or not frozen[0].item_only or frozen[0].rewards.size()!=1 or frozen[0].rewards[0].item!="monster_10":return "actual brood rolls its sprout in a frozen private receipt"
		var staged:Array=[]
		var accepted:bool=game.Transactions.run(game,func():
			staged.append(game.flush_kill_rewards() and game.wild_item_drops.size()==drops+1)
			game.SaveBatch.record_serializer_error(ERR_FILE_CANT_WRITE,game.progress.path)
			return true)
		if accepted or staged!=[true] or game.wild_item_drops.size()!=drops or game.monster_rewards.pending_receipts()!=frozen:return "failed settlement must restore frozen sprout and remove the uncommitted ground item"
		parent=game.encounter.scout(slot)
		if not game.flush_kill_rewards():return "brood reward did not settle"
		game.record_enemy_death(child,landing,player.pos,token)
		var sprout:Dictionary=game.wild_item_drops.back() if game.wild_item_drops.size()>drops else {}
		if sprout.is_empty() or game.wild_item_drops.size()!=drops+1 or sprout.owner!=1 or sprout.stack!={"item":"monster_10","quantity":1}:return "eligible brood pays exactly one private sprout across a repeated death"
		if player.character.xp!=xp or player.character.monsters!=familiarity or game.wallet_for(player).earned_sparks()!=wallet:return "sprout must not pay class XP, familiarity or essence"
	elif game.has_method("is_practice_world") and game.wild_item_drops.size()!=drops:return "practice brood never pays a trophy"
	player.pos=far
	if not lock(game,slot,HATCH):return "second successful lifetime hatch"
	at=parent.attack.hatch[0]
	Lob.advance_to(game,int(parent.windup))
	live=children(game)
	if live.size()!=1 or int(parent.summons)!=2 or game.encounter.token(live[0])==token or Brood.room(game,slot):return "two committed births, replacement token and exhausted original budget"
	child=live[0];body=game.encounter.scout(child)
	Outgoing.hit_world(game,1,slot,origin,{"damage":1000.0,"knockback":0.0},Clock.now())
	if game.encounter.alive(slot) or not game.encounter.alive(child) or game.encounter_kill_records.size()!=kills+1:return "one original trophy-bearing death, offspring remains independent"
	at=body.pos;player.pos=target(game,at,2.0)
	if not Vector3(player.pos).is_finite() or not lock(game,child,LUNGE):return "orphan performs legal independent lunge"
	hp=Vitals.current_hp(player);player.pos=body.attack.to;player[Cond.STATE]=player[Cond.STATE].clear_grace()
	Lob.advance_to(game,int(body.windup))
	if Vitals.current_hp(player)>=hp:return "orphan lunge remains real"
	if verify_trophy:
		Outgoing.hit_world(game,1,child,body.pos,{"damage":1000.0,"knockback":0.0},Clock.now())
		if not game.flush_kill_rewards() or game.wild_item_drops.filter(func(drop):return drop.stack.item=="monster_10").size()!=2:return "a natural orphan still drops its single sprout"
	return ""
