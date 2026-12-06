extends RefCounted
## Project only the accepted visual receipt and host-owned ember hazard.
const Attacks=preload("res://enemy_attack.gd")
const Clock=preload("res://combat_clock.gd")

static func hints(game:Node)->Array:
	var result:Array=[]
	if not game.participation.active():return result
	var now:=Clock.now()
	for slot in range(-1,game.encounter.scout_count()):
		if not game.encounter.alive(slot):continue
		var actor:Dictionary=game.encounter.combat_body(slot)
		if int(actor.get("kind",-1))!=17 or int(actor.get("windup",0))>0:continue
		var record:Dictionary=actor.get("cinder_visual_release",{})
		var at:=int(record.get("at",-1));var until:=int(record.get("until",0))
		if at<0 or at>now or until<=now or until!=int(actor.get("framework_recovery",0)) or record.get("kind","") not in ["sweep","rupture"]:continue
		if not record.get("point") is Vector3 or not record.point.is_finite() or not record.get("face") is Vector3 or not record.face.is_finite() or game.enemy_position(slot).distance_to(record.point)>.05:continue
		var hint:=Attacks.warning(-5200-slot,"cinder_pose",record.point,record.face,0.,0.,float(until-now)*.001)
		hint.actor=slot;hint.pose="cinder_rupture_recovery" if record.kind=="rupture" else "cinder_sweep_recovery"
		hint.elapsed=float(now-at)*.001;hint.total=float(until-at)*.001
		result.append(hint)
	return result

static func ember_hint(game:Node,entry:Dictionary,hint:Dictionary,now:int)->void:
	if entry.get("kind","")!="ember":return
	var source:Dictionary=entry.get("source_commitment",{})
	var slot:=int(source.get("slot",-2))
	if slot< -1 or not game.encounter.alive(slot,int(source.get("token",-1))):return
	var actor:Dictionary=game.encounter.combat_body(slot)
	if int(actor.get("kind",-1))!=17 or not actor.has("framework_pressure"):return
	hint.cinder_left=maxf(0.,float(int(entry.until)-now)*.001)
	hint.cinder_duration=maxf(.001,float(int(entry.until)-int(entry.activate))*.001)
