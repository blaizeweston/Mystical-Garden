extends RefCounted
## Cosmetic shapes and status cues use the positions and sizes already resolved by the host.

const HAZARDS := {
	"web": {"label": "Web", "warning": "#ceadf1", "active": "#bf75f3"},
	"spores": {"label": "Spores", "warning": "#e1d78d", "active": "#c8df67"},
	"ember": {"label": "Embers", "warning": "#f6ae69", "active": "#ff633b"},
	"nightbloom_lob": {"label": "Spore impact", "warning": "#dac0f8", "active": "#d38cff"},
	"thornweft_runner": {"label": "Thorn runner", "warning": "#e9bd87", "active": "#b7ce78"},
}
const THREAT := Color("#ffbd83")
const SUPPORT := Color("#abd98e")
const RunnerPath=preload("res://mob_sim/abilities/runner_path.gd")

## Clip decorative line segments to current sight without placing a false
## cap or contact spark at the visibility boundary.
static func _runner_line(fx:Node,mesh:ImmediateMesh,a:Vector3,b:Vector3,observer:Vector3,sight:float,width:float)->bool:
	var origin:=Vector2(a.x-observer.x,a.z-observer.z)
	var delta:=Vector2(b.x-a.x,b.z-a.z)
	var aa:=delta.length_squared()
	if aa<.000001:return false
	var bb:=2.0*origin.dot(delta)
	var cc:=origin.length_squared()-sight*sight
	var disc:=bb*bb-4.0*aa*cc
	if disc<0:return false
	var start:=maxf(0,(-bb-sqrt(disc))/(2.0*aa));var finish:=minf(1,(-bb+sqrt(disc))/(2.0*aa))
	if finish<=start:return false
	fx.ribbon(mesh,a.lerp(b,start),a.lerp(b,finish),width)
	return true

static func paint_runner_path(fx:Node,mesh:ImmediateMesh,event:Dictionary,observer:Vector3,sight:float)->bool:
	var path:=PackedVector2Array()
	for at in event.runner_points:path.append(Vector2(at[0],at[2]))
	var shown:=RunnerPath.slice(path,0.0,float(event.runner_length))
	var phase:int=event.runner_phase
	var width:float=event.width
	var drawn:=false
	var previous_left:=Vector3.INF
	var previous_right:=Vector3.INF
	for i in range(1,shown.size()):
		var a:=Vector3(shown[i-1].x,.07,shown[i-1].y);var b:=Vector3(shown[i].x,.07,shown[i].y)
		var direction:Vector3=(b-a).normalized()
		var side:=direction.cross(Vector3.UP)*width
		if phase==0 or phase==2:
			if previous_left.is_finite():
				drawn=_runner_line(fx,mesh,previous_left,a-side,observer,sight,.055) or drawn
				drawn=_runner_line(fx,mesh,previous_right,a+side,observer,sight,.055) or drawn
			drawn=_runner_line(fx,mesh,a-side,b-side,observer,sight,.055) or drawn
			drawn=_runner_line(fx,mesh,a+side,b+side,observer,sight,.055) or drawn
			previous_left=b-side;previous_right=b+side
		drawn=_runner_line(fx,mesh,a,b,observer,sight,.035 if phase==0 or phase==3 else .17) or drawn
		if phase!=0:
			var middle:=a.lerp(b,.5)
			drawn=_runner_line(fx,mesh,middle-side*.65,middle+direction*.14,observer,sight,.07) or drawn
			drawn=_runner_line(fx,mesh,middle+side*.65,middle+direction*.14,observer,sight,.07) or drawn
	# Caps at the actual path source/end (warning and settled) or the
	# current moving front. Never cap a view-clipped end.
	if not shown.is_empty() and phase<3:
		var caps:=[shown[-1]] if phase==1 else [shown[0],shown[-1]]
		for point in caps:
			var center:=Vector3(point.x,.07,point.y)
			for i in 20:
				var a:=center+Vector3(cos(i*TAU/20),0,sin(i*TAU/20))*width
				var b:=center+Vector3(cos((i+1)*TAU/20),0,sin((i+1)*TAU/20))*width
				drawn=_runner_line(fx,mesh,a,b,observer,sight,.10 if phase==1 else .045) or drawn
	return drawn


## Exact capsule outline and two simultaneous inward strands. Clipping
## never introduces a false endpoint at the edge of the observer's sight.
static func paint_wilt_link(fx:Node,mesh:ImmediateMesh,from:Vector3,to:Vector3,width:float,progress:float,observer:Vector3,sight:float)->bool:
	var direction:Vector3=(to-from).normalized()
	if direction.is_zero_approx():return false
	var side:=direction.cross(Vector3.UP)*width
	var drawn:=_runner_line(fx,mesh,from-side,to-side,observer,sight,.055)
	drawn=_runner_line(fx,mesh,from+side,to+side,observer,sight,.055) or drawn
	for cap in [from,to]:
		var outward:= -direction if cap==from else direction
		for i in 16:
			var a:Vector3=cap+outward.rotated(Vector3.UP,PI*(i/16.0-.5))*width
			var b:Vector3=cap+outward.rotated(Vector3.UP,PI*((i+1)/16.0-.5))*width
			drawn=_runner_line(fx,mesh,a,b,observer,sight,.055) or drawn
	var middle:=from.lerp(to,.5)
	for origin in [from,to]:
		var head:Vector3=origin.lerp(middle,maxf(.04,progress))
		var tail:Vector3=origin.lerp(middle,maxf(0.0,progress-.30))
		drawn=_runner_line(fx,mesh,tail,head,observer,sight,.14) or drawn
	return drawn

## The outward revival strand is non-damaging. Draw only the real
## source/corpse connection and its endpoint; no inferred radius or impact.
static func paint_reanimation(fx:Node,mesh:ImmediateMesh,from:Vector3,to:Vector3,progress:float,observer:Vector3,sight:float)->bool:
	var direction:Vector3=(to-from).normalized()
	if direction.is_zero_approx():return false
	var side:=direction.cross(Vector3.UP)
	var drawn:=false
	for i in 12:
		var a:=float(i)/12.0;var b:=float(i+1)/12.0
		var p:=from.lerp(to,a)+side*sin(a*TAU*2.0)*.10
		var q:=from.lerp(to,b)+side*sin(b*TAU*2.0)*.10
		drawn=_runner_line(fx,mesh,p,q,observer,sight,.05) or drawn
	var head:=from.lerp(to,progress);var tail:=from.lerp(to,maxf(0,progress-.28))
	drawn=_runner_line(fx,mesh,tail,head,observer,sight,.13) or drawn
	# The actual corpse gets a little germination rosette only within sight.
	if to.distance_to(observer)<=sight:
		for i in 16:
			var a:=to+Vector3(cos(i*TAU/16),0,sin(i*TAU/16))*.54
			var b:=to+Vector3(cos((i+1)*TAU/16),0,sin((i+1)*TAU/16))*.54
			drawn=_runner_line(fx,mesh,a,b,observer,sight,.045) or drawn
		for i in 5:
			var radial:=Vector3(cos(i*TAU/5),0,sin(i*TAU/5))
			drawn=_runner_line(fx,mesh,to+radial*.16,to+radial*.39,observer,sight,.055) or drawn
	return drawn

## The hazard's actual timer and accepted heading project a visual-only
## strand within its own circular section. It remains danger until expiry.
static func runner_hint(entry:Dictionary,hint:Dictionary,now:int) -> void:
	var runner:Variant=entry.get("runner",{})
	if not runner is Dictionary or not runner.get("heading") is Vector3 or not runner.heading.is_finite():return
	var heading:Vector3=runner.heading.normalized()
	if heading.is_zero_approx():return
	hint.hazard_kind="thornweft_runner"
	hint.runner_heading=[heading.x,0,heading.z]
	hint.runner_phase=clampf(float(now-int(entry.activate))/maxf(1.0,float(int(entry.until)-int(entry.activate))),0.0,1.0)
	# The full sequence was labeled at the initial lock. No repeated
	# captions over every still-pending patch.
	hint.erase("cue")


## Decorate only a real, already accepted delayed-impact record. The same
## hint survives a rebuilt view; it cannot invent an additional hit.
static func spore_flight_hint(entry:Dictionary,hint:Dictionary,now:int) -> void:
	var flight:Variant=entry.get("lob_flight",{})
	if not flight is Dictionary or not flight.get("from") is Vector3 or not flight.from.is_finite():return
	var duration:int=int(flight.get("ms",0))
	if duration<=0:return
	var origin:Vector3=flight.from
	hint.from=[origin.x,origin.y,origin.z]
	hint.hazard_kind="nightbloom_lob"
	hint.flight_phase=clampf(1.0-float(int(entry.activate)-now)/duration,0.0,1.0)
	# Pending single-tick impacts never become decorative persistent
	# danger merely because a rendering frame arrives before the host tick.
	if entry.get("impact_once",false):hint.active=false
	if not hint.active:
		hint.cue=HAZARDS.nightbloom_lob.label
		hint.remaining=maxf(0.0,(int(entry.activate)-now)*.001)


static func spore_position(from:Vector3,to:Vector3,phase:float) -> Vector3:
	var t:=clampf(phase,0.0,1.0)
	return from.lerp(to,t)+Vector3.UP*(sin(t*PI)*.65)


static func spore_in_sight(at:Vector3,observer:Vector3,sight:float) -> bool:
	return Vector2(at.x,at.z).distance_to(Vector2(observer.x,observer.z))<=sight


## The travel path is presentation only; the landing circle is the hazard
## owner's true footprint. Clip the fading trail to the observer's sight.
static func paint_spore_flight(fx:Node,mesh:ImmediateMesh,from:Vector3,to:Vector3,phase:float,observer:Vector3,sight:float) -> void:
	var at:=spore_position(from,to,phase)
	if not spore_in_sight(at,observer,sight):return
	for i in range(1,7):
		var a:=spore_position(from,to,maxf(0.0,phase-float(i)*.045))
		var b:=spore_position(from,to,maxf(0.0,phase-float(i-1)*.045))
		if a.distance_to(b)>.005 and spore_in_sight(a,observer,sight) and spore_in_sight(b,observer,sight):
			fx.ribbon(mesh,a,b,lerpf(.045,.12,1.0-float(i)/7.0))
	fx.circle(mesh,at,.19,.13)
	fx.ribbon(mesh,at-Vector3.RIGHT*.15,at+Vector3.RIGHT*.15,.15)
	fx.ribbon(mesh,at-Vector3.BACK*.15,at+Vector3.BACK*.15,.15)


static func release(game: Node, shape: String, from: Vector3, to: Vector3, radius: float,
		color: Color = THREAT, width: float = 0.0, span: float = 0.0) -> void:
	game.emit_combat_event("enemy_release", shape, from, to, .42, color, radius, 0,
		{"width": width, "span": span})


static func movement(game: Node, attack: Dictionary, padding: float) -> void:
	if attack.role == "charge":
		var width := float(attack.width) + padding
		var via: Vector3 = attack.via
		if via.is_finite():
			release(game, "lane", attack.from, via, width, THREAT, width)
			release(game, "lane", via, attack.to, float(attack.radius) + padding, THREAT, width)
		else:
			release(game, "lane", attack.from, attack.to, float(attack.radius) + padding, THREAT, width)
	else:
		release(game, "burst", attack.from, attack.to, attack.radius)


static func stopped(game: Node, point: Vector3) -> void:
	game.emit_combat_event("proc", "stopped", point, point, .5, Color("#bce0bd"), 0, -2)


## A regular overlapping eight-circle pattern, reconstructed only for the
## accepted release event. The warning uses its actual captured points.
static func shell_centers(origin:Vector3,first:Vector3) -> Array[Vector3]:
	var result:Array[Vector3]=[]
	for i in 8:result.append(origin+(first-origin).rotated(Vector3.UP,i*TAU/8.0))
	return result


static func shell_hint_centers(hint:Dictionary) -> Array[Vector3]:
	var raw:Variant=hint.get("ring_points",[])
	var result:Array[Vector3]=[]
	if not raw is Array or raw.size()!=8:return result
	for item in raw:
		if not item is Array or item.size()!=3:return []
		var at:=Vector3(float(item[0]),float(item[1]),float(item[2]))
		if not at.is_finite():return []
		result.append(at)
	return result


## Only exposed edges of the union are drawn. The arcs of adjoining
## circles which run inside the damage band would falsely look like gaps.
## These eight authored spots overlap their two neighbors only.
static func paint_shell_outline(fx:Node,mesh:ImmediateMesh,centers:Array[Vector3],radius:float,width:float) -> void:
	for index in centers.size():
		var center:=centers[index]
		var previous:=centers[posmod(index-1,centers.size())]
		var next:=centers[(index+1)%centers.size()]
		for step in 48:
			var a:=TAU*float(step)/48.0
			var b:=TAU*float(step+1)/48.0
			var mid:Vector3=center+Vector3(cos((a+b)*.5),0,sin((a+b)*.5))*radius
			if minf(mid.distance_to(previous),mid.distance_to(next))<radius:continue
			fx.ribbon(mesh,center+Vector3(cos(a),0,sin(a))*radius,center+Vector3(cos(b),0,sin(b))*radius,width)


static func paint_release(fx: Node, mesh: ImmediateMesh, event: Dictionary, from: Vector3, to: Vector3, phase: float) -> void:
	var reach := float(event.reach)
	var height := Vector3.UP * .09
	match str(event.shape):
		"wicker_spring":
			# The actor itself is already at the confirmed landing. These
			# slender fading cane impressions communicate that directional
			# snap without stretching a damage lane between the endpoints.
			var ray:Vector3=(to-from).normalized()
			var side:Vector3=ray.cross(Vector3.UP)
			var fade:=1.-smoothstep(.08,1.,phase)
			if fade>.01:
				for branch in [-1.,1.]:
					for index in range(6):
						var a:=float(index)/6.;var b:=float(index+1)/6.
						var left:Vector3=from.lerp(to,a)+Vector3.UP*(.06+.48*sin(a*PI))+side*float(branch)*.09*sin(a*PI)
						var right:Vector3=from.lerp(to,b)+Vector3.UP*(.06+.48*sin(b*PI))+side*float(branch)*.09*sin(b*PI)
						fx.ribbon(mesh,left,right,.028*fade)
				fx.circle(mesh,to+height,reach,.055*fade)
		"spore_impact":
			# The full marked area is struck at once. Reuse the existing
			# spore fracture as a fading receipt, never a damaging field.
			paint_hazard(fx,mesh,"nightbloom_lob",to+height,reach,true)
		"boulder_center":
			# One confirmed heavy center, no fictional outward damage band.
			var center:=to+height
			fx.circle(mesh,center,reach,lerpf(.13,.035,phase))
			for index in 7:
				var direction:=Vector3(cos(index*TAU/7.0),0,sin(index*TAU/7.0))
				var corner:=direction*reach*.38+direction.cross(Vector3.UP)*reach*.10
				fx.ribbon(mesh,center+direction*reach*.12,center+corner,.075*(1.0-phase)+.02)
				fx.ribbon(mesh,center+corner,center+direction*reach*.82,.065*(1.0-phase)+.02)
		"cinder_rupture":
			# Confirmed whole disk contact; the outward sparks are a fading receipt.
			fx.circle(mesh,to+height,reach,lerpf(.14,.035,phase))
			fx.circle(mesh,to+height,reach*.45,.045*(1.-phase)+.015)
		"orchard_spin":
			# The entire disk is resolved at the committed low sweep.
			# A fading full-radius rim is a receipt, not a traveling wave.
			fx.circle(mesh,from+height,reach,lerpf(.17,.035,phase))
		"orchard_cage":
			var lift := sin(clampf(phase, 0, 1) * PI) * .7
			preload("res://boss_lair_visuals.gd").cage(fx, mesh, from + height, (to - from).normalized(),
				reach, float(event.width), float(event.span), lift)
		"orchard_sweep":
			var forward := (to - from).normalized()
			var inner := float(event.width)
			var half := float(event.span) * .5
			var sweep := lerpf(inner, reach, smoothstep(0, .65, phase))
			for i in 32:
				var a := forward.rotated(Vector3.UP, lerpf(-half, half, i / 32.0))
				var b := forward.rotated(Vector3.UP, lerpf(-half, half, (i + 1) / 32.0))
				fx.ribbon(mesh, from + height + a * sweep, from + height + b * sweep, .18)
		"sector":
			var forward := (to - from).normalized()
			var half := float(event.span) * .5
			var sweep := reach * smoothstep(0, .65, phase)
			for i in 20:
				var a := forward.rotated(Vector3.UP, lerpf(-half, half, i / 20.0))
				var b := forward.rotated(Vector3.UP, lerpf(-half, half, (i + 1) / 20.0))
				fx.ribbon(mesh, from + height + a * sweep, from + height + b * sweep, .16)
		"sonic_sector":
			# A single accepted directional pulse. The nested wave accents
			# stay within its actual sector and are not additional hits.
			var forward:Vector3=(to-from).normalized()
			var half:float=float(event.span)*.5
			for band in 3:
				var arc:float=reach*smoothstep(0.0,.55,phase-float(band)*.09)
				# A just-accepted event is also drawn at phase zero. Keep the
				# leading accent small but nonempty for ImmediateMesh.
				if band==0:arc=maxf(.08,arc)
				elif arc<.07:continue
				for i in 20:
					var a:=forward.rotated(Vector3.UP,lerpf(-half,half,i/20.0))
					var b:=forward.rotated(Vector3.UP,lerpf(-half,half,(i+1)/20.0))
					fx.ribbon(mesh,from+height+a*arc,from+height+b*arc,.10 if band==0 else .065)
		"wilt_link":
			var heading:Vector3=(to-from).normalized()
			var side:=heading.cross(Vector3.UP)
			var count:=maxi(4,ceili(from.distance_to(to)/.48))
			for i in count:
				var center:=from.lerp(to,(i+.5)/count)+height
				var spread:float=reach*(.18+.68*phase)
				for flip in [-1.0,1.0]:
					var tip:Vector3=center+side*spread*float(flip)+Vector3.UP*(.12+.26*sin(phase*PI))
					fx.ribbon(mesh,center-heading*.12,tip+heading*.08,.12)
					fx.ribbon(mesh,center+heading*.12,tip-heading*.08,.08)
		"seed_drop":
			var fade:=1.-smoothstep(.2,1.,phase)
			fx.circle(mesh,to+height,reach,.02+.06*fade)
			for i in 8:
				var radial:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.)*reach
				fx.ribbon(mesh,to+height+radial*(.16+.4*phase),to+height+radial*(.38+.5*phase)+Vector3.UP*(.09+.18*sin(phase*PI)),.012+.025*fade)
		"shell_ring":
			var centers:=shell_centers(from+height,to+height)
			# Both true boundaries remain visible, with a pair of brief
			# moving accents in the band. Nothing crosses the safe center.
			paint_shell_outline(fx,mesh,centers,float(event.width),lerpf(.13,.045,phase))
			var radial:Vector3=to-from
			for index in 2:
				var a:=float(index)*PI+phase*PI*1.7
				fx.ribbon(mesh,from+height+radial.rotated(Vector3.UP,a),from+height+radial.rotated(Vector3.UP,a+.16),.24)
		"pull_pulse":
			# The actual target-local circle contracts toward the marked point;
			# the per-player movement ribbon is emitted only on displacement.
			fx.circle(mesh,to+height,maxf(.05,reach*(1.0-phase)),.11)
			if from.distance_to(to)>.08:
				var head:=to.lerp(from,smoothstep(0.0,.85,phase))
				var tail:=to.lerp(from,maxf(0.0,phase-.15))
				fx.ribbon(mesh,tail+height,head+height,.085)
		"lane", "pulled", "restored", "trophy":
			var center := from.lerp(to, smoothstep(0, .65, phase))
			var tail := from.lerp(to, maxf(0, phase - .28))
			var depth := Vector3.UP * (.7 if event.shape in ["pulled", "restored", "trophy"] else .16)
			fx.ribbon(mesh, tail + depth, center + depth, maxf(.07, float(event.width) * .34))
			if event.shape == "lane":
				fx.circle(mesh, to + height, reach, .085)
			else:
				fx.circle(mesh, to + height, .18 + .36 * phase, .065)
		_:
			fx.circle(mesh, to + height, maxf(.03, reach * smoothstep(0, .60, phase)), .13)
			fx.circle(mesh, to + height, maxf(.03, reach * phase * .68), .045)


static func paint_hazard(fx: Node, mesh: ImmediateMesh, kind: String, at: Vector3, radius: float, active: bool, hint:Dictionary={}) -> void:
	fx.circle(mesh, at, radius, .105 if active else .055)
	if hint.has("cinder_left"):return # exact rim plus separate bounded coal/ember particles
	if not active:
		return
	match kind:
		"web":
			for i in 6:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0) * radius
				fx.ribbon(mesh, at, at + ray, .04)
			fx.circle(mesh, at, radius * .52, .04)
		"spores":
			for i in 5:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 5.0) * radius * .58
				fx.circle(mesh, at + ray, radius * .15, .04)
		"ember":
			for i in 6:
				var ray := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 6.0) * radius
				fx.ribbon(mesh, at + ray * .26, at + ray * .85, .075)
		"nightbloom_lob":
			fx.circle(mesh,at,radius*.55,.08)
			for i in 8:
				var ray:=Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8.0)*radius
				fx.ribbon(mesh,at+ray*.27,at+ray*.9+Vector3.UP*.18,.075)
		"thornweft_runner":
			var raw:Array=hint.get("runner_heading",[0,0,1])
			var forward:=Vector3(float(raw[0]),0,float(raw[2])).normalized() if raw.size()==3 else Vector3.FORWARD
			if forward.is_zero_approx():forward=Vector3.FORWARD
			var side:=forward.cross(Vector3.UP)
			var phase:=clampf(float(hint.get("runner_phase",0.0)),0.0,1.0)
			var growth:=smoothstep(0.0,.13,phase)*(1.0-smoothstep(.70,1.0,phase))
			var length:=radius*.85*maxf(.12,growth)
			# Keep the danger ring at its exact radius. The internal twig
			# curls out and retracts with this individual hazard's lifetime.
			var previous:=at-forward*length
			for i in 4:
				var direction:=(-1.0 if i%2==0 else 1.0)
				var point:=at+forward*lerpf(-length,length,float(i+1)/4.0)+side*radius*.14*direction*growth
				fx.ribbon(mesh,previous,point,.09)
				var branch:=point-forward*radius*.15*growth+side*radius*.22*direction*growth
				fx.ribbon(mesh,point,branch,.055)
				previous=point
