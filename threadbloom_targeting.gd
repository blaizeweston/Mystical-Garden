extends RefCounted
## A single selected enemy, never a line-shaped damage volume. No state is
## written here; the existing held action owner retains the occupant identity.
const Motion=preload("res://weapon_motion.gd")
const Hurt=preload("res://enemy_hurtbox.gd")
static var _sight_radius:=0.0

static func valid(game:Node, origin:Vector3, reach:float, connection:Dictionary)->bool:
	if connection.is_empty():return false
	var id:=int(connection.id);var token:=int(connection.token)
	if token<0 or not game.encounter.alive(id,token):return false
	var center:Vector3=game.enemy_position(id)
	var edge:=Hurt.contact(game,id,origin,true)
	# Resolve the existing sight constant lazily; the map scene's rendering
	# dependencies must not join the combat/catalog initialization graph.
	if _sight_radius<=0.0:_sight_radius=float(load("res://exploration.gd").SIGHT)
	return center.is_finite() and origin.distance_to(edge)<=reach and origin.distance_to(center)<=_sight_radius and game.battlefield.combat_sight(origin,center) and not preload("res://mob_sim/abilities/directional_screen.gd").obscures(game,origin,center,id)

static func choose(game:Node,origin:Vector3,aim:Vector3,distance:float,reach:float,previous:Dictionary={}) -> Dictionary:
	var profile:=Motion.maintained_profile("threadbloom")
	aim.y=0;aim=aim.normalized()
	if aim.is_zero_approx():return {}
	# Once a connection loses its occupant, range or terrain clearance, the
	# physical hold ends. It must never silently hop to a replacement.
	if not previous.is_empty() and not valid(game,origin,reach,previous):return {}
	var cursor:=origin+aim*distance
	var best:=INF
	var candidate:Dictionary={}
	for target in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(target):continue
		var entry:Dictionary={"id":target,"token":game.encounter.spawn_identity(target)}
		var at:Vector3=game.enemy_position(target)
		var offset:=at-origin
		var dot:=aim.dot(offset.normalized()) if offset.length_squared()>.001 else 1.0
		var score:=cursor.distance_to(at) if distance>=0.0 else (1.0-dot)*8.0+offset.length()*.12
		if distance>=0.0:
			if score>Hurt.radius(game,target)+float(profile.cursor_padding):continue
		elif dot<float(profile.acquire_dot):continue
		if not valid(game,origin,reach,entry):continue
		# Stable preference for the existing occupant only on an exact tie.
		if score<best or (is_equal_approx(score,best) and entry==previous):
			candidate=entry;best=score
	if previous.is_empty():return candidate
	var prior:Vector3=game.enemy_position(int(previous.id))-origin
	var alignment:=aim.dot(prior.normalized()) if prior.length_squared()>.001 else 1.0
	if not candidate.is_empty() and (distance>=0.0 or alignment<float(profile.acquire_dot)):return candidate
	return previous if alignment>=float(profile.keep_dot) else {}
