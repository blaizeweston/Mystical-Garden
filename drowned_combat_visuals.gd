extends RefCounted
## Exact, sight-clipped ground tells; cyan water motion is secondary to the
## warm dashed danger footprint. None of these meshes admit a contact.
const Rules=preload("res://drowned_moves.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const Model=preload("res://drowned_model.gd")
const ROLE:=["drowned_breach","drowned_bank_sweep","drowned_crossing_surge","drowned_collapse","drowned_whirlpool","drowned_minions","drowned_crest"]

static func rect_point(rect:Rect2,u:float,v:float,y:=.13)->Vector3:
	return Vector3(rect.position.x+rect.size.x*u,y,rect.position.y+rect.size.y*v)

static func rectangle(fx:Node,lines:Array,fill:Array,rect:Rect2)->void:
	for side in [[0.0,0.0,1.0,0.0],[1.0,0.0,1.0,1.0],[1.0,1.0,0.0,1.0],[0.0,1.0,0.0,0.0]]:
		for j in 12:
			var a:=float(j)/12.0;var b:=(float(j)+.70)/12.0
			Draw.line(fx,lines,rect_point(rect,lerpf(side[0],side[2],a),lerpf(side[1],side[3],a)),rect_point(rect,lerpf(side[0],side[2],b),lerpf(side[1],side[3],b)),.085)
	for x in 12:
		for z in 4:
			Draw.quad(fx,fill,rect_point(rect,float(x)/12.0,float(z)/4.0,.11),rect_point(rect,float(x+1)/12.0,float(z)/4.0,.11),rect_point(rect,float(x+1)/12.0,float(z+1)/4.0,.11),rect_point(rect,float(x)/12.0,float(z+1)/4.0,.11))

static func sector(fx:Node,lines:Array,fill:Array,center:Vector3,face:Vector3,radius:float,span:float,t:float)->void:
	center.y=.13
	var dir:=(face-center);dir.y=0;dir=dir.normalized()
	for index in 40:
		var a:=dir.rotated(Vector3.UP,lerpf(-span*.5,span*.5,float(index)/40.0));var b:=dir.rotated(Vector3.UP,lerpf(-span*.5,span*.5,float(index+1)/40.0))
		Draw.line(fx,lines,center+a*radius,center+b*radius,.10)
		for j in 6:
			var low:=radius*j/6.0;var high:=radius*(j+1)/6.0
			Draw.quad(fx,fill,center+a*low,center+b*low,center+b*high,center+a*high)
	for sign_value:float in [-1.0,1.0]:Draw.line(fx,lines,center,center+dir.rotated(Vector3.UP,span*.5*sign_value)*radius,.10)
	var sweep:=dir.rotated(Vector3.UP,lerpf(-span*.5,span*.5,t))
	Draw.line(fx,lines,center+sweep*radius*.55,center+sweep*radius,.20)

static func swirl(fx:Node,foam:Array,center:Vector3,radius:float,t:float)->void:
	# Slow inward spirals are the transition's decorative water motion.
	for arm in 3:
		for i in 44:
			var a:=float(i)/44.0;var b:=float(i+1)/44.0
			var a0:=TAU*(a*1.2+arm/3.0+t*.8);var a1:=TAU*(b*1.2+arm/3.0+t*.8)
			Draw.line(fx,foam,center+Draw.ray(a0)*radius*(1.0-a),center+Draw.ray(a1)*radius*(1.0-b),lerpf(.17,.04,a))

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var from:Vector3=fx.point(event.from);var at:Vector3=fx.point(event.to)
	var active:bool=bool(event.get("active",false));var t:float=float(event.get("elapsed",0));var fade:float=1.0-float(event.get("decay",0))
	var lines:Array=[];var fill:Array=[];var foam:Array=[];var label_at:=at+Vector3.UP*1.1
	var show_bud:=false;var color:=Color("#edb28b")
	match str(event.role):
		"drowned_breach":
			Draw.ring_outline(fx,lines,at+Vector3.UP*.145,float(event.radius),.105,not active)
			Draw.ring_fill(fx,fill,at+Vector3.UP*.125,0,float(event.radius))
			if not active:
				var swell:=from.lerp(at,smoothstep(0.0,.92,t))+Vector3.UP*.13
				for i in 3:
					Draw.ring_outline(fx,foam,swell+Vector3.UP*.022*i,(.48+i*.36)*(1.0+.26*t),.10-i*.017,true)
				Draw.line(fx,foam,from.lerp(at,maxf(0.0,t-.18))+Vector3.UP*.13,swell,.22)
			else:Draw.ring_outline(fx,foam,at+Vector3.UP*.16,float(event.radius)*lerpf(.35,1.0,1.0-fade),.17)
		"drowned_bank_sweep":
			sector(fx,lines,fill,at,fx.point(event.face),float(event.radius),float(event.span),t)
			label_at=at+(fx.point(event.face)-at).normalized()*3.6+Vector3.UP*.85
		"drowned_crossing_surge":
			var rect:=Rules.crossing(int(event.slot));rectangle(fx,lines,fill,rect)
			var front:float=clampf(float(event.front)/rect.size.x,0,1) if active else .06+.19*t
			for index in 16:
				var a:=float(index)/16.0;var b:=float(index+1)/16.0
				var wave:=front+(.037 if active else .022)*sin(a*TAU*2.0)
				var next:=front+(.037 if active else .022)*sin(b*TAU*2.0)
				Draw.line(fx,foam,rect_point(rect,clampf(wave,0,1),a,.16),rect_point(rect,clampf(next,0,1),b,.16),.24 if active else .12)
				if active:Draw.quad(fx,fill,rect_point(rect,front,a,.13),rect_point(rect,front,b,.13),rect_point(rect,front,b,.50),rect_point(rect,front,a,.50))
			label_at=Vector3(-Rules.NARROW_WIDTH-.55,.95,at.z)
		"drowned_collapse":
			Draw.ring_outline(fx,lines,at+Vector3.UP*.15,Rules.INNER_WATER_RADIUS,.13,true)
			Draw.ring_fill(fx,fill,at+Vector3.UP*.115,0,Rules.INNER_WATER_RADIUS)
			for i in 15:
				var dir:=Draw.ray(i*TAU/15.0+.13);var end:=dir*Rules.INNER_WATER_RADIUS
				Draw.line(fx,lines,end+Vector3.UP*.13,end-dir*lerpf(.08,1.0,t)+Vector3(.14,.13,.08),.075)
			label_at=fx.observer.move_toward(Vector3.ZERO,2.3)+Vector3.UP*1.0
		"drowned_whirlpool":
			color=Color("#7ec2c5");swirl(fx,foam,Vector3.UP*.14,Rules.INNER_WATER_RADIUS,t)
			label_at=fx.observer.move_toward(Vector3.ZERO,2.3)+Vector3.UP*1.0
		"drowned_minions":
			color=Color("#a1bca8");Draw.ring_outline(fx,foam,at+Vector3.UP*.14,float(event.radius),.09,true)
			show_bud=Draw.local(fx,at)
			if show_bud:
				if not hint.has("bud"):hint.bud=Model.make(true);hint.root.add_child(hint.bud)
				hint.bud.position=at+Vector3.DOWN*lerpf(.85,.08,smoothstep(.12,.98,t));hint.bud.scale=Vector3.ONE*lerpf(.32,.95,t);hint.bud.show()
		"drowned_crest":
			if not active:
				Draw.ring_outline(fx,lines,at+Vector3.UP*.15,Rules.SLAM_RADIUS,.12,true)
				Draw.ring_fill(fx,fill,at+Vector3.UP*.115,0,Rules.SLAM_RADIUS)
				Draw.ring_outline(fx,foam,at+Vector3.UP*.12,Rules.CREST_RADIUS,.04,true)
			else:
				var front:float=event.front
				Draw.ring_outline(fx,lines,at+Vector3.UP*.15,front,.12)
				Draw.ring_outline(fx,foam,at+Vector3.UP*.21,front,.23)
				Draw.ring_outline(fx,foam,at+Vector3.UP*.14,maxf(.01,front-.28),.10,true)
	if hint.has("bud") and not show_bud:hint.bud.hide()
	var stroke:MeshInstance3D=hint.mesh;var mat:=stroke.material_override as StandardMaterial3D
	color.a=.92 if not active else .86*maxf(.1,fade);mat.albedo_color=color;mat.emission=color
	Draw.paint_lines(fx,stroke,lines)
	Draw.paint_triangles(Draw.surface(hint,"drowned_fill",fx,.15 if not active else .10*fade,color),fill)
	Draw.paint_lines(fx,Draw.surface(hint,"drowned_foam",fx,.85,Color("#a9e3e1")),foam)
	Draw.label(hint,str(event.get("cue","")),label_at,not active and Draw.local(fx,label_at))
	hint.root.visible=not lines.is_empty() or not fill.is_empty() or not foam.is_empty() or show_bud
