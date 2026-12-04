extends RefCounted
## Ordinary host projection for the shared corpse rite. A genuine paid
## defeat is eligible once. Current terrain, source/corpse identities,
## living clearance and remaining caster health must all still agree.
const KIND:=15
const Rite=preload("res://mob_sim/abilities/reanimation.gd")
const Clock=preload("res://combat_clock.gd")
const Feedback=preload("res://enemy_move_feedback.gd")

static func xz(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func v3(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)

static func safe(game:Node,at:Vector3)->bool:
	# This is a previously occupied actual body location, not a procedural
	# spawn point. A legal knockback may put it outside a room's broader
	# spawn-attachment margin. Require the shared physical clearance.
	if game.battlefield.occupied(at,.4):return false
	for p in game.players.values():
		if game.Life.alive(p) and game.Participation.is_wild(p) and Vector3(p.pos).distance_to(at)<1.5:return false
	if game.encounter.alive(-1) and game.tactics.position.distance_to(at)<1.1:return false
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and game.encounter.position(slot).distance_to(at)<1.1:return false
	return true

static func targets(game:Node,source:int,config:Dictionary)->Array:
	if source<0 or not game.encounter.alive(source):return []
	var caster:Dictionary=game.encounter.scout(source)
	if int(caster.kind)!=KIND or game.encounter.hp(source)<=Rite.cost(float(caster.max_hp),config):return []
	var result:Array=[]
	var origin:Vector3=caster.pos
	for slot in game.encounter.scout_count():
		var token:int=game.encounter.token(slot)
		if not game.encounter.can_reanimate(slot,token):continue
		var corpse:Dictionary=game.encounter.scout(slot)
		# Legacy feeding already spent that actual body; a redesign must
		# not synthesize it as a new resource on mixed compatible floors.
		if game.encounter.scout_tactics().any(func(s):return s.get("consumed_corpses",[]).has(token)):continue
		var at:Vector3=corpse.pos
		if origin.distance_to(at)>float(config.reach) or not safe(game,at) or not game.battlefield.clear_line(origin,at):continue
		result.append({"slot":slot,"token":token,"point":xz(at),"max_hp":float(corpse.max_hp)})
	result.sort_custom(func(a,b):return xz(origin).distance_squared_to(a.point)<xz(origin).distance_squared_to(b.point) or (is_equal_approx(xz(origin).distance_squared_to(a.point),xz(origin).distance_squared_to(b.point)) and a.slot<b.slot))
	return result

static func revive(game:Node,source:int,record:Dictionary,config:Dictionary)->bool:
	if not game.encounter.alive(source):return false
	var caster:Dictionary=game.encounter.scout(source)
	if not Rite.valid(record,record.origin,float(caster.max_hp),config) or xz(caster.pos).distance_to(record.origin)>=Rite.EPS:return false
	var candidates:=targets(game,source,config)
	if not candidates.any(func(node):return Rite.matches(node,record)):return false
	var corpse:Dictionary=game.encounter.scout(record.slot)
	var body:Dictionary=game.make_scout(int(corpse.kind),corpse.pos,int(corpse.route),int(corpse.mutations),int(corpse.growth))
	body.max_hp=int(corpse.max_hp);body.ready=Clock.now()+900;body.engaged=true
	if corpse.get("framework_kit","")=="botanical_base_v1":game.EnemyFramework.mark_new(body)
	# The original bounded brood budget is never renewed by reanimation.
	if int(corpse.kind)==9:body.summons=int(corpse.get("summons",0))
	if body.has("framework_dormancy"):body.framework_dormancy=0
	if body.has("framework_pressure"):
		var pressure=preload("res://mob_sim/abilities/health_pressure.gd")
		var thresholds=preload("res://mob_sim/definitions/definition_loader.gd").shared().species[int(corpse.kind)].health_pressure.thresholds
		body.framework_pressure.reached=pressure.reached(thresholds,0,float(record.restored),float(body.max_hp))
		body.framework_pressure.spent=body.framework_pressure.reached
	if not game.encounter.reanimate(source,game.encounter.token(source),record.slot,record.token,body,record.cost,record.restored):return false
	for event in game.enemy_death_events:
		if int(event.get("source_token",-1))==record.token:event.retired=true
	Feedback.release(game,"burst",caster.pos,caster.pos,.48,Color("#bc9b81"))
	Feedback.release(game,"burst",corpse.pos,corpse.pos,.60,Color("#b9d19d"))
	game.Journal.event("combat","gravegraft_reanimate",{"source":game.encounter.token(source),"defeat":record.token,"revived":game.encounter.token(record.slot),"cost":record.cost,"health":record.restored,"floor":game.participation.floor()})
	return true
