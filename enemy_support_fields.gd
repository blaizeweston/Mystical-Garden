extends RefCounted
## Host projection of the shared sustained support membership rule. Uses
## living canonical roster positions, including fighters still on the legacy
## resolver and the gate elite. No independently saved field or buff timer.
const Support=preload("res://mob_sim/abilities/sustained_support.gd")
const Catalog=preload("res://enemy_catalog.gd")
const Participation=preload("res://expedition_participation.gd")
const Attacks=preload("res://enemy_attack.gd")
const MotionFields=preload("res://enemy_motion_fields.gd")

static func planar(at:Vector3)->Vector2:return Vector2(at.x,at.z)
static func world_point(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)
static func sight(game:Node)->Callable:
	return func(a:Vector2,b:Vector2)->bool:return game.battlefield.clear_line(world_point(a),world_point(b))

static func strain(actor:Dictionary)->int:
	var value:Variant=actor.get("framework_support_strain",-1)
	return int(value) if actor.get("framework_kit","")=="botanical_base_v1" and Catalog.get_kind(int(actor.get("kind",-1))).id=="bellcap" and Support.valid_strain(value) else -1

static func project(game:Node,preferred:Dictionary={})->Dictionary:
	var sources:Array=[]
	if not game.multiplayer.is_server() or not game.participation.active():return {"fields":[],"goals":{}}
	for slot in game.encounter.scout_count():
		if not game.encounter.alive(slot):continue
		var actor:Dictionary=game.encounter.scout(slot)
		var type:=strain(actor)
		if type>=0:
			sources.append({"key":slot,"token":game.encounter.token(slot),"point":planar(actor.pos),"strain":type,"radius":float(Catalog.get_kind(actor.kind).escort_radius),"preferred":preferred.get(slot,-999)})
	if sources.is_empty():return {"fields":[],"goals":{}}
	var fighters:Array=[]
	if game.encounter.alive(-1) and not Catalog.is_support(game.enemy_kind):fighters.append({"key":-1,"point":planar(game.tactics.position)})
	for slot in game.encounter.scout_count():
		if game.encounter.alive(slot) and not game.encounter.scout(slot).has("framework_copy") and not Catalog.is_support(int(game.encounter.scout(slot).kind)):
			fighters.append({"key":slot,"point":planar(game.encounter.scout(slot).pos)})
	return Support.project(sources,fighters,sight(game),not game.is_practice_world() or game.session.settings.attacks)

static func mobility(game:Node,kind:int,at:Vector3,legacy:bool=false)->float:
	if legacy:return Catalog.HASTE_SPEED_SCALE
	if Catalog.is_support(kind):return 1.0
	return Support.movement_scale(project(game).fields,planar(at),sight(game))

static func recovery(game:Node,kind:int,at:Vector3,legacy:bool=false)->float:
	if legacy:return Support.RECOVERY_SCALE
	if Catalog.is_support(kind):return 1.0
	return Support.recovery_scale(project(game).fields,planar(at),sight(game))

static func player_scale(game:Node,player:Dictionary)->float:
	if not Participation.is_wild(player) or not game.Life.alive(player):return 1.0
	return minf(Support.player_scale(project(game).fields,planar(player.pos),sight(game)),MotionFields.scale(game,planar(player.pos)))

static func active_strains(game:Node)->Dictionary:
	var result:Dictionary={}
	for field in project(game).fields:result[field.key]=field.strain
	return result

static func hints(game:Node)->Array:
	var result:Array=[]
	for field in project(game).fields:
		var at:=world_point(field.point)
		var hint:=Attacks.warning(-4100-int(field.key),"pollen_field",at,at,field.radius,0.0,0.0)
		hint.strain=field.strain;hint.cue=Support.LABELS[field.strain]
		result.append(hint)
	return result
