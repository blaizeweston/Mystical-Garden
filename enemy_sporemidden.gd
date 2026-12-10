extends RefCounted
## An ordinary hatch creates a real, independently controlled roster member.
## The source has a bounded lifetime budget. Real natural offspring may drop
## their sprout without paying ordinary kill rewards or generating a corpse.
const KIND:=9
const CHILD_ID:="stalkling"
const CHILD:=24
const KEY:="framework_brood"
const Hatch=preload("res://mob_sim/abilities/brood_hatch.gd")
const Support=preload("res://enemy_support.gd")
const Feedback=preload("res://enemy_move_feedback.gd")

static func slots(game:Node)->Array[int]:
	var result:Array[int]=[]
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot) and game.encounter.scout(slot).get("summoned",false):result.append(slot)
	for slot in range(game.encounter.scout_count(),game.EncounterConfig.MAX_SCOUTS):result.append(slot)
	return result

static func room(game:Node,source:int)->bool:
	if source< -1 or not game.encounter.alive(source):return false
	var parent:Dictionary=game.encounter.combat_body(source)
	return int(parent.kind)==KIND and int(parent.get("summons",0))<Hatch.LIMIT and not slots(game).is_empty()

static func safe(game:Node,source:int,point:Vector3)->bool:
	return room(game,source) and Support.hatch_safe(game,point) and game.battlefield.can_spawn(point) and (not game.encounter.alive(-1) or game.tactics.position.distance_to(point)>=1.1)

static func hatch(game:Node,source:int,point:Vector3)->bool:
	if not safe(game,source,point):return false
	var parent:Dictionary=game.encounter.combat_body(source)
	if not game.battlefield.clear_line(parent.pos,point,.45):return false
	var slot:int=slots(game)[0]
	var child:Dictionary=game.make_scout(CHILD,point,slot+1,0,0,true)
	child.hp=maxi(1,roundi(float(parent.max_hp)*Hatch.CHILD_HP_FRACTION));child.max_hp=child.hp
	child.summoned=true
	if parent.get("summoned", false): child.brood_no_trophy = true
	child.framework_kit=parent.framework_kit
	child[KEY]={"source":game.encounter.spawn_identity(source),"max_hp":int(parent.max_hp)}
	if game.encounter.register_scout(child,slot)<0:return false
	Feedback.release(game,"burst",point,point,.48,Color("#d6ab86"))
	game.Journal.event("combat","stalkling_hatch",{"source":game.encounter.spawn_identity(source),"child":game.encounter.token(slot),"floor":game.participation.floor()})
	return true

## Boss actors reuse the child species. Only the actual hatch owns a brood record.
static func drops_sprout(game:Node,slot:int)->bool:
	var body:Dictionary=game.encounter.scout(slot)
	return int(body.get("kind",-1))==CHILD and not body.get("brood_no_trophy",false) and valid(game,slot)

static func valid(game:Node,slot:int)->bool:
	var scout:Dictionary=game.encounter.combat_body(slot)
	if int(scout.kind)==KIND:
		var used:Variant=scout.get("summons",0)
		return not scout.has(KEY) and used is int and used>=0 and used<=Hatch.LIMIT
	if int(scout.kind)!=CHILD:return not scout.has(KEY)
	var birth:Variant=scout.get(KEY)
	return birth is Dictionary and birth.size()==2 and birth.get("source") is int and birth.source>0 and birth.source!=game.encounter.token(slot) and birth.get("max_hp") is int and birth.max_hp>0 and bool(scout.get("summoned",false)) and int(scout.max_hp)==maxi(1,roundi(float(birth.max_hp)*Hatch.CHILD_HP_FRACTION))
