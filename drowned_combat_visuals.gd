extends RefCounted
## Exact, sight-clipped ground tells. Foam shows the direction of the surge,
## and the pearl edge and dark backing separate the hazard from its water.
const Rules=preload("res://drowned_moves.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const Model=preload("res://drowned_model.gd")
const ROLE:=["drowned_breach","drowned_bank_sweep","drowned_crossing_surge","drowned_collapse","drowned_whirlpool","drowned_minions","drowned_crest","drowned_undertow","drowned_rain","drowned_seep","drowned_tidal_lash"]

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

# One transient mesh per warning. All points are presentation-only, in the
# same local space as the existing foam, clipped against the observer.
class Runoff:
	var fx:Node
	var surface:ImmediateMesh
	var started:=false

	func _init(view:Node,hint:Dictionary,clock:float):
		fx=view
		if not hint.has("runoff"):
			var node:=MeshInstance3D.new()
			var skin:=ShaderMaterial.new()
			skin.shader=load(Model.FILM)
			skin.set_shader_parameter("runoff",true)
			node.material_override=skin
			node.mesh=ImmediateMesh.new()
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hint.root.add_child(node)
			hint.runoff=node
		hint.runoff.material_override.set_shader_parameter("gleam",clock)
		surface=hint.runoff.mesh
		surface.clear_surfaces()

	func band(a:PackedVector3Array,b:PackedVector3Array,na:PackedVector3Array,nb:PackedVector3Array)->void:
		for i in a.size():
			var j:=(i+1)%a.size()
			if not (Draw.local(fx,a[i]) and Draw.local(fx,a[j]) and Draw.local(fx,b[i]) and Draw.local(fx,b[j])):continue
			if not started:
				surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
				started=true
			surface.surface_set_normal(na[i]);surface.surface_add_vertex(a[i])
			surface.surface_set_normal(nb[i]);surface.surface_add_vertex(b[i])
			surface.surface_set_normal(nb[j]);surface.surface_add_vertex(b[j])
			surface.surface_set_normal(na[i]);surface.surface_add_vertex(a[i])
			surface.surface_set_normal(nb[j]);surface.surface_add_vertex(b[j])
			surface.surface_set_normal(na[j]);surface.surface_add_vertex(a[j])

	# Draw a rounded drop or a flattened bubbling pool with the same wet skin.
	func bead(at:Vector3,size:float,height:float)->void:
		if size<.014 or not Draw.local(fx,at):return
		var a:=PackedVector3Array();var na:=PackedVector3Array()
		var sides:=16 if size>.5 else 8
		for row in 6:
			var angle:=PI*(row*.2-.5)
			var b:=PackedVector3Array();var nb:=PackedVector3Array()
			for i in sides:
				var radial:=Draw.ray(TAU*i/sides)*cos(angle)
				b.append(at+radial*size+Vector3.UP*height*sin(angle))
				nb.append((radial*height+Vector3.UP*size*sin(angle)).normalized())
			if row>0:band(a,b,na,nb)
			a=b;na=nb

	# A curved spine with a varying cross section, from the wet base to the tip.
	func limb(points:PackedVector3Array,widths:PackedFloat32Array,side:Vector3,flat:=1.0)->void:
		var a:=PackedVector3Array();var na:=PackedVector3Array()
		var sides:=12 if flat<1. else 7
		for row in points.size():
			var forward:=points[maxi(0,row-1)].direction_to(points[mini(row+1,points.size()-1)])
			var up:=forward.cross(side).normalized()
			var b:=PackedVector3Array();var nb:=PackedVector3Array()
			for i in sides:
				var angle:=TAU*i/sides
				var x:=side*cos(angle);var y:=up*sin(angle)
				b.append(points[row]+(x+y*flat)*widths[row])
				nb.append((x*flat+y).normalized())
			if row>0:band(a,b,na,nb)
			a=b;na=nb

static func flight(origin:Vector3,end:Vector3,u:float,i:int)->Vector3:
	var arc:=(4.1-.33*i)*sin(PI*u)
	return origin.lerp(end,u)+Vector3.UP*(1.55*(1.-u)+arc)+Draw.ray(2.4*i)*(.27*arc)

static func rain(fx:Node,water:Runoff,foam:Array,origin:Vector3,at:Vector3,t:float,active:bool,decay:float)->void:
	if not active:
		# The tight cluster fans out on ascent, then lands inside one locked disk.
		for i in 5:
			var u:=smoothstep(.08+i*.055,1.,t)
			var spread:=Draw.ray(2.4*i)*(.0 if i==0 else .85+.15*sin(i*3.))
			var end:=at+spread
			var p:=flight(origin,end,u,i)
			var size:float=.39 if i==0 else .20
			water.bead(p,size,size*(1.22+.42*u))
			if u>.14:
				var last:=p
				for j in 5:
					var drop:=flight(origin,end,maxf(0.,u-(j+1)*.030),i)
					if j==2 or j==4:water.bead(drop,size*(.34-.043*j),size*.30)
					if j<4:Draw.line(fx,foam,last,drop,.057-.012*j)
					last=drop
		Draw.ring_outline(fx,foam,at,Rules.RAIN_RADIUS*(1.-t),.07)
	else:
		var spread:=Rules.RAIN_RADIUS*sqrt(decay)
		Draw.ring_outline(fx,foam,at,spread,.145*(1.-decay))
		for i in 15:
			var dir:=Draw.ray(TAU*i/15.)
			var p:=at+dir*spread*.89
			var tip:=p+Vector3.UP*sin(PI*decay)*(.54+.32*sin(7.*i))
			Draw.line(fx,foam,p-dir*.19,tip,.095*(1.-decay))
			water.bead(tip,.114*(1.-decay),.13)

static func seep(fx:Node,water:Runoff,foam:Array,at:Vector3,t:float,active:bool,decay:float)->void:
	var u:=t+decay*3.2
	var rise:=smoothstep(0.,.14,decay)*(1.-smoothstep(.78,1.,decay)) if active else .0
	var size:=Rules.SEEP_RADIUS*(.13+.78*t)*(1.-smoothstep(.89,1.,decay))
	water.bead(at,size,.093)
	for i in 10:
		var dir:=Draw.ray(i*2.4)
		var phase:=fposmod(u*1.4+.61*i,1.)
		var bud:=at+dir*size*(.20+.065*i)+Vector3.UP*(.04+.24*phase)
		water.bead(bud,size*(.04+.063*sin(phase*PI)),.14)
		if i%2==0:Draw.ring_outline(fx,foam,at+dir*size*.67+Vector3.UP*.11,.075+.23*phase,.038)
	if rise<=0.:return
	for i in 7:
		var axis:=Draw.ray(TAU*i/7.+.11*sin(i*4.))
		var curl:=.82+.49*sin(i*2.4+u*3.)
		var points:=PackedVector3Array();var widths:=PackedFloat32Array()
		for j in 9:
			var k:=j/8.
			var distance:=1.09+rise*(.43*sin(k*3.6)-curl*k*k*.65)
			var height:=rise*(1.32+.46*cos(i*4.1+u*1.8))*(k+.19*sin(k*4.8))
			points.append(at+axis*distance+Vector3.UP*height)
			widths.append((.22+.042*sin(k*11.)-.20*k)*rise)
		water.limb(points,widths,axis.cross(Vector3.UP))
		water.bead(points[8],.063*rise,.08*rise)

# The bank can be visible while the rooted actor is outside sight. In that
# case draw only the in-sight cut of the same posed surface under the hint.
# Never reveal the enemy, its labels or its encounter HUD through the fog.
static func bank_edge(fx:Node,hint:Dictionary)->bool:
	if hint.has("lip"):hint.lip.hide()
	var actor:Dictionary=fx.stage.foe_model
	if not actor.get("drowned_presentation",false):return false
	var body:MeshInstance3D=actor.model.get_node("SurfaceLobe")
	if not actor.model.get_meta("lashing",false):return false
	var skin:ShaderMaterial=body.material_override
	var eye:Vector3=fx.stage.WILD_OFFSET+fx.observer
	if fx.stage.foe.position.distance_to(eye)<=fx.sight+Rules.LOBE_RADIUS:
		skin.set_shader_parameter("bank_view",Vector3.ZERO)
		return false
	if not hint.has("lip"):
		hint.lip=Model.surface(hint.root,"Crest",body.mesh,skin)
		hint.lip.custom_aabb=body.custom_aabb
	var local:=body.to_local(eye)
	skin.set_shader_parameter("bank_view",Vector3(local.x,local.z,fx.sight))
	hint.lip.global_transform=body.global_transform
	hint.lip.show()
	return true

static func lash(fx:Node,water:Runoff,lines:Array,fill:Array,foam:Array,origin:Vector3,end:Vector3,t:float,active:bool,decay:float)->void:
	var axis:=origin.direction_to(end)
	var side:=axis.cross(Vector3.UP)
	var width:=Rules.LASH_HALF
	var length:=origin.distance_to(end)
	var base:=origin+Vector3.UP*.15
	var count:=ceili(length*2.5)
	for sign_value:float in [-1.,1.]:
		var edge:=base+side*sign_value*width
		Draw.line(fx,lines,edge,edge+axis*length,.11)
		for j in count:
			var step:=axis*length/count
			var p:=base+step*j;var q:=edge+step*j
			Draw.quad(fx,fill,p,q,q+step,p+step)
	for u in [0.,length]:
		Draw.line(fx,lines,base+axis*u-side*width,base+axis*u+side*width,.11)
	if not active:
		for i in 5:
			var tip:=base+axis*length*(i+fposmod(t*2.,1.))/5.
			for s:float in [-1.,1.]:
				Draw.line(fx,foam,tip,tip+side*s*.51-axis*.39,.074)
	# The actual colony now folds into the lane. Only its spray is separate.
	if active:
		for i in 2:
			var edge:=side*(.73+.41*decay)*(-1. if i==0 else 1.)
			Draw.line(fx,foam,base+edge,base+edge+axis*length,.106*(1.-decay))
		# The impact pushes a broken curtain of spray out along both flanks.
		for j in count:
			var life:=minf(1.,decay*(1.32+.34*sin(j*4.)))
			if life>=1.:continue
			var lift:=4.*life*(1.-life)
			var outward:=side*(-1. if j%2 else 1.)
			var foot:=base+axis*(j+.46+.33*sin(4.17*j))*length/count+outward*(.73+.10*sin(8.*j))
			var jet:=foot+outward*(.12+.4*life)+Vector3.UP*lift*(.84+.33*sin(j*7.))
			Draw.line(fx,foam,foot.lerp(jet,smoothstep(.03,.5,life)),jet,.086*(1.-life))
			var size:=.119+.042*cos(2.7*j)
			water.bead(jet,size*lift,size*1.27*lift)

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var from:Vector3=fx.point(event.from);var at:Vector3=fx.point(event.to)
	var active:bool=bool(event.get("active",false));var t:float=float(event.get("elapsed",0));var fade:float=1.0-float(event.get("decay",0))
	var lines:Array=[];var fill:Array=[];var foam:Array=[]
	var wet:=false
	var show_bud:=false;var color:=Color("#ffcb81")
	match str(event.role):
		"drowned_rain","drowned_seep","drowned_tidal_lash":
			var decay:=1.-fade
			var water:=Runoff.new(fx,hint,t*4.+decay*5.)
			if event.role=="drowned_tidal_lash":
				wet=bank_edge(fx,hint)
				lash(fx,water,lines,fill,foam,from,at,t,active,decay)
			else:
				for mark in event.marks:
					var target:Vector3=fx.point(mark)+Vector3.UP*.15
					Draw.ring_outline(fx,lines,target,event.radius,.115,not active)
					Draw.ring_fill(fx,fill,target-Vector3.UP*.027,0.,event.radius)
					if event.role=="drowned_rain":
						rain(fx,water,foam,from,target,t,active,decay)
					else:
						seep(fx,water,foam,target,t,active,decay)
				if event.role=="drowned_seep" and active:fade=1.
			if water.started:
				water.surface.surface_end()
				wet=true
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
	hint.root.visible=wet or not lines.is_empty() or not fill.is_empty() or not foam.is_empty() or show_bud
