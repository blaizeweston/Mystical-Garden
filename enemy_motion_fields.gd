extends RefCounted
## Actual temporary occupied portions of a committed creature movement,
## resolved against canonical living roster positions. No timed debuff,
## damage event or independent persistent field writer.
const Motion=preload("res://mob_sim/abilities/committed_motion.gd")
const Attacks=preload("res://enemy_attack.gd")
const Clock=preload("res://combat_clock.gd")

static func v3(at:Vector2)->Vector3:return Vector3(at.x,0,at.y)

static func available(game:Node)->bool:
	return game.multiplayer.is_server() and game.participation.active() and (not game.is_practice_world() or game.session.settings.attacks)

static func body(game:Node,slot:int)->Dictionary:
	if not game.encounter.alive(slot):return {}
	var actor:Dictionary=game.encounter.scout(slot) if slot>=0 else game.encounter.leader_tactics()
	var state:Dictionary=actor.get("framework_motion",{})
	if state.is_empty() or not state.has("front_depth"):return {}
	var source:Dictionary=state.source
	if not source.is_empty() and (source.get("epoch",game.participation.epoch())!=game.participation.epoch() or source.get("token",game.encounter.spawn_identity(slot))!=game.encounter.spawn_identity(slot)):return {}
	# A real external displacement can arrive before the next native tick.
	# Never project a stretched body into the displacement gap.
	var at:Vector3=game.enemy_position(slot)
	if Vector2(at.x,at.z).distance_to(state.point)>Motion.EPSILON:return {}
	return state

static func scale(game:Node,point:Vector2)->float:
	if not available(game):return 1.0
	var result:=1.0
	var sight:=func(a:Vector2,b:Vector2)->bool:return game.battlefield.clear_line(v3(a),v3(b))
	for slot in range(-1,game.encounter.scout_count()):
		result=minf(result,Motion.trail_scale(body(game,slot),point,sight))
	return result

static func hints(game:Node)->Array:
	var result:Array=[]
	if not available(game):return result
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):continue
		var actor:Dictionary=game.encounter.scout(slot) if slot>=0 else game.encounter.leader_tactics()
		var roll:Dictionary=actor.get("framework_motion",{})
		if int(actor.get("kind",-1))==8 and int(actor.get("windup",0))<=0:
			var release:Dictionary=actor.get("husk_visual_release",{})
			var now:=Clock.now();var at:=int(release.get("at",-1));var deadline:=int(actor.get("framework_recovery",0))
			if at>=0 and at<=now and deadline>now and release.get("kind","") in ["drop","ring"] and release.get("origin") is Vector3 and release.origin.is_finite() and release.get("point") is Vector3 and release.point.is_finite() and game.enemy_position(slot).distance_to(release.point)<.05:
				var pose:=Attacks.warning(-5100-slot,"husk_pose",release.origin,release.point,0.,0.,(deadline-now)*.001)
				pose.actor=slot;pose.pose="husk_drop_recover" if release.kind=="drop" else "husk_ring_recover"
				pose.elapsed=(now-at)*.001;pose.total=(deadline-at)*.001;pose.husk_heading=float(release.get("heading",0.))
				result.append(pose)
		if roll.get("ability","")=="rootbound_sweep" and game.enemy_position(slot).distance_to(v3(roll.point))<.01:
			var remaining:=maxf(0.,float(roll.brake_left)/60.)
			var hint:=Attacks.warning(-4900-slot,"bramble_pose",v3(roll.origin),v3(roll.point),0.,0.,remaining)
			hint.actor=slot;hint.pose="bramble_brake" if int(roll.brake_left)>=0 else "bramble_travel"
			hint.face=[roll.aim.x,0,roll.aim.y];hint.total=float(roll.brake_ticks)/60.
			result.append(hint)
		if int(actor.get("framework_dormancy",0))==2:
			var at:Vector3=actor.pos
			var wake:=Attacks.warning(-4600-slot,"mould_wake",at,at,0.0,0.0,maxf(0,(int(actor.framework_wake_until)-Clock.now())/1000.0))
			wake.actor=slot;wake.pose="mould_wake"
			result.append(wake)
		var state:=body(game,slot)
		var trail:=Motion.trail_geometry(state)
		if not trail.is_empty():
			var hint:=Attacks.warning(-4300-slot,"mould_trail",v3(trail.from),v3(trail.to),float(trail.width),float(trail.width),0.0)
			hint.actor=slot;hint.pose="mould_trail";hint.cue="Slowing mould"
			result.append(hint)
		if not state.is_empty() and int(state.brake_left)<0 and not state.trail_cancelled:
			var forward:Vector2=(state.aim-state.origin).normalized()
			var at:Vector2=state.point
			var depth:float=state.front_depth
			var edge:=Attacks.warning(-4500-slot,"mould_edge",v3(at-forward*depth),v3(at+forward*depth),float(state.radius),float(state.radius),0.0)
			edge.actor=slot;edge.pose="mould_edge";edge.face=[state.end.x,0,state.end.y]
			result.append(edge)
	return result
