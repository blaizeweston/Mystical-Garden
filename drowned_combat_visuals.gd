extends RefCounted
## Exact, sight-clipped ground tells. Foam shows the direction of the surge,
## and the pearl edge and dark backing separate the hazard from its water.
const Rules=preload("res://drowned_moves.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const Model=preload("res://drowned_model.gd")
const ROLE:=["drowned_breach","drowned_bank_sweep","drowned_crossing_surge","drowned_collapse","drowned_whirlpool","drowned_minions","drowned_crest","drowned_undertow"]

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

# Keep the gaps unpainted and clear the spent ground behind the advancing lip.
static func undertow(fx:Node,lines:Array,fill:Array,foam:Array,bearing:Vector3,front:float,t:float,active:bool)->void:
	var low:=Rules.INNER_WATER_RADIUS
	var floor_y:=Vector3.UP*.14
	for angle:float in Rules.EBB_ANGLES:
		var axis:=bearing.rotated(Vector3.UP,angle)
		for side:float in [-1.,1.]:
			var edge:=axis.rotated(Vector3.UP,side*Rules.EBB_HALF)
			Draw.line(fx,lines,floor_y+edge*low,floor_y+edge*front,.095)
		for i in 10:
			var a:=axis.rotated(Vector3.UP,Rules.EBB_HALF*(i*.2-1.))
			var b:=axis.rotated(Vector3.UP,Rules.EBB_HALF*(i*.2-.8))
			for j in 9:
				var r:=lerpf(low,front,j/9.)
				var s:=lerpf(low,front,(j+1)/9.)
				Draw.quad(fx,fill,floor_y+a*r,floor_y+b*r,floor_y+b*s,floor_y+a*s)
			if active:
				Draw.line(fx,foam,floor_y+a*front,floor_y+b*front,.21)
				var spray:=floor_y+Vector3.UP*(.18+.10*sin(3.*i+front*4.))
				Draw.quad(fx,fill,floor_y+a*front,floor_y+b*front,spray+b*(front+.18),spray+a*(front+.18))
				Draw.line(fx,foam,spray+a*(front+.18),spray+b*(front+.18),.085)
		if not active:
			for j in 4:
				var tip:=floor_y+axis*(low+.18+2.12*(j+1.-fposmod(t*2.,1.)))
				for side:float in [-1.,1.]:
					Draw.line(fx,foam,tip,tip+axis*.42+axis.cross(Vector3.UP)*side*.48,.095)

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
	var lines:Array=[];var fill:Array=[];var foam:Array=[]
	var show_bud:=false;var color:=Color("#ffcb81")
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
		"drowned_crossing_surge":
			var rect:=Rules.crossing(int(event.slot));rectangle(fx,lines,fill,rect)
			var front:float=clampf(float(event.front)/rect.size.x,0,1) if active else .06+.19*t
			for index in 16:
				var a:=float(index)/16.0;var b:=float(index+1)/16.0
				var wave:=front+(.037 if active else .022)*sin(a*TAU*2.0)
				var next:=front+(.037 if active else .022)*sin(b*TAU*2.0)
				Draw.line(fx,foam,rect_point(rect,clampf(wave,0,1),a,.16),rect_point(rect,clampf(next,0,1),b,.16),.24 if active else .12)
				if active:Draw.quad(fx,fill,rect_point(rect,front,a,.13),rect_point(rect,front,b,.13),rect_point(rect,front,b,.50),rect_point(rect,front,a,.50))
		"drowned_collapse":
			Draw.ring_outline(fx,lines,at+Vector3.UP*.15,Rules.INNER_WATER_RADIUS,.13,true)
			Draw.ring_fill(fx,fill,at+Vector3.UP*.115,0,Rules.INNER_WATER_RADIUS)
			for i in 15:
				var dir:=Draw.ray(i*TAU/15.0+.13);var end:=dir*Rules.INNER_WATER_RADIUS
				Draw.line(fx,lines,end+Vector3.UP*.13,end-dir*lerpf(.08,1.0,t)+Vector3(.14,.13,.08),.075)
		"drowned_whirlpool":
			color=Color("#7ec2c5");swirl(fx,foam,Vector3.UP*.14,Rules.INNER_WATER_RADIUS,t)
		"drowned_minions":
			color=Color("#a1bca8");Draw.ring_outline(fx,foam,at+Vector3.UP*.14,float(event.radius),.09,true)
			show_bud=Draw.local(fx,at)
			if show_bud:
				if not hint.has("bud"):hint.bud=Model.make(true);hint.root.add_child(hint.bud)
				hint.bud.position=at;Model.hatch(hint.bud,t);hint.bud.show()
		"drowned_undertow":
			undertow(fx,lines,fill,foam,fx.point(event.face).normalized(),float(event.front),t,active)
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
	mat.render_priority=2
	var backing: Array = []
	for edge in lines:
		backing.append([Vector3(edge[0])-Vector3.UP*.009,Vector3(edge[1])-Vector3.UP*.009,float(edge[2])+.070])
	Draw.paint_lines(fx,Draw.surface(hint,"drowned_edge",fx,.86 if not active else .78*fade,Color("#112532")),backing)
	Draw.paint_lines(fx,stroke,lines)
	Draw.paint_triangles(Draw.surface(hint,"drowned_fill",fx,.235 if not active else .34*fade,Color("#c27048")),fill)
	Draw.paint_lines(fx,Draw.surface(hint,"drowned_foam",fx,.91,Color("#b6ffef")),foam)
	hint.root.visible=not lines.is_empty() or not fill.is_empty() or not foam.is_empty() or show_bud
