extends RefCounted
## Render the same authored nursery bed and rib footprints that the
## battlefield and committed hazard owner use. No decorative collision.
const Rules=preload("res://matriarch_moves.gd")
const Model=preload("res://matriarch_model.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const ROLE:=["matriarch_ribs","matriarch_rake","matriarch_hatch","matriarch_scream"]
static var soil:StandardMaterial3D
static var dormant:StandardMaterial3D
static var awake:StandardMaterial3D
static var bed_mesh:CylinderMesh
static var rib_meshes:Array[ArrayMesh]=[]

static func resources()->void:
	if soil!=null:return
	Model.resources()
	soil=Model.material(Color("#473a30"));soil.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png")
	dormant=Model.material(Color("#4a3b37"));dormant.albedo_texture=soil.albedo_texture
	awake=Model.material(Color("#73514b"),.035);awake.albedo_texture=soil.albedo_texture
	bed_mesh=CylinderMesh.new();bed_mesh.top_radius=1.0;bed_mesh.bottom_radius=1.04;bed_mesh.height=.035;bed_mesh.radial_segments=26
	for i in 4:
		var points:Array[Vector3]=[];var radii:Array[float]=[]
		for j in 13:
			var t:=float(j)/12.0
			points.append(Vector3(.04*sin(t*TAU+i),1.43*sin(t*PI*.76)*(1.0+.045*sin(i*2.1)),1.10*pow(sin(t*PI*.5),1.75)))
			radii.append(lerpf(.19,.03,t)*(.95+.04*cos(i*1.9)))
		rib_meshes.append(Model.tube(points,radii))

static func root_path(slot:int)->Array[Vector3]:
	var at:=Rules.bed(slot);var direction:=at.normalized();var side:=direction.cross(Vector3.UP)
	return [direction*4.15+side*.25,at*.43+side*(.40+.18*sin(slot)),at*.58-side*.22,
		at*.72+side*.38,at*.86-side*.20,at-direction*.75]

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	resources()
	var root:=Node3D.new();root.name="MatriarchNursery";parent.add_child(root);root.position=stage.WILD_OFFSET
	for slot in Rules.BED_COUNT:
		var at:=Rules.bed(slot)
		var bed:=Node3D.new();bed.name="Bed%d"%slot;root.add_child(bed);bed.position=at
		var floor_patch:=Model.mesh(bed,bed_mesh,soil,Vector3.UP*.026,Vector3(1.48,1,1.22));floor_patch.rotation.y=slot*.78
		var inner:=Model.mesh(bed,bed_mesh,dormant,Vector3.UP*.045,Vector3(.86,1,.72));inner.name="Awakening"
		var path:=root_path(slot)
		for side:float in [-1.0,1.0]:
			var points:Array[Vector3]=[];var widths:Array[float]=[]
			var tangent:=at.normalized().cross(Vector3.UP)
			for j in path.size():
				points.append(path[j]+tangent*(side*(.10+.055*sin(slot+j*1.36))+.075*sin(slot+j*2.0))+Vector3.UP*.025)
				widths.append(lerpf(.028,.105,float(j)/(path.size()-1))*(.80+.20*cos(slot+j)))
			Model.mesh(root,Model.tube(points,widths),Model.dark,Vector3.ZERO)
		for index in 9:
			var direction:=Vector3(cos(index*TAU/9.0+slot),0,sin(index*TAU/9.0+slot))
			var side:=direction.cross(Vector3.UP)
			var point:=direction*(1.10+.12*sin(index*2.7+slot))
			Model.branch(bed,point-direction*.36+Vector3.UP*.04,point+Vector3.UP*.16,.13,Model.dark)
			Model.branch(bed,point+Vector3.UP*.16,point+side*.52+Vector3.UP*.035,.085,Model.wood)
		for side in [-1,1]:
			var hatch_at:=Rules.hatch(slot,side)-at
			Model.branch(bed,hatch_at,hatch_at+Vector3(-.07,.38,.13),.10,Model.ivory)
			Model.branch(bed,hatch_at+Vector3(-.07,.38,.13),hatch_at+Vector3(.14,.55,.12),.07,Model.wood)
			for i in 3:
				var direction:=hatch_at.normalized().rotated(Vector3.UP,(i-1)*.8)
				Model.branch(bed,hatch_at+Vector3.UP*.04,hatch_at+direction*.54+Vector3.UP*.045,.034,Model.wood)
	update_beds(root,field.boss_phase)
	update_rows(root,field.matriarch_mask)

static func update_beds(root:Node3D,phase:int)->void:
	var active:=Rules.active_beds(phase)
	for slot in Rules.BED_COUNT:
		var inner:=root.get_node("Bed%d/Awakening"%slot) as MeshInstance3D
		inner.material_override=awake if slot in active else dormant

static func row_group(slot:int)->Node3D:
	resources()
	var group:=Node3D.new();group.name="Strip%d"%slot
	var forward:=Rules.longitudinal(slot);var side:=Rules.transverse(slot)
	for row in Rules.rows(slot):
		var center:=Vector3(row.get_center().x,0,row.get_center().y)
		var segment:=Node3D.new();group.add_child(segment);segment.position=center
		var inward:Vector3=(Rules.rib_center(slot)-center).dot(side)*side
		inward=inward.normalized()
		# The base strand and four individually rising hooks occupy the
		# actual thin row. Their higher tips lean into the warned strip.
		var roots:Array[Vector3]=[];var widths:Array[float]=[]
		for index in 8:
			roots.append(forward*lerpf(-1.43,1.43,index/7.0)+inward*.045*sin(index*2.0)+Vector3.UP*(.08+.03*cos(index*2.6)))
			widths.append(.14 if index in [0,7] else .19)
		Model.mesh(segment,Model.tube(roots,widths),Model.wood,Vector3.ZERO)
		for tooth in 4:
			var anchor:=forward*((tooth-1.5)*.70)
			var bone:=Model.mesh(segment,rib_meshes[(tooth+slot)%4],Model.ivory,anchor)
			bone.rotation.y=atan2(inward.x,inward.z)
	return group

static func update_rows(root:Node3D,mask:int)->void:
	for slot in Rules.RIB_COUNT:
		var name:="Strip%d"%slot
		var old:=root.get_node_or_null(name) as Node3D
		if mask&(1<<slot):
			if old==null:root.add_child(row_group(slot))
		elif old!=null:
			old.name="Sinking%d"%slot
			var tween:=old.create_tween();tween.tween_property(old,"position:y",-1.45,Rules.RIB_SINK_MS*.001)
			tween.tween_callback(old.queue_free)

static func update(stage:Node,field:RefCounted)->bool:
	var root:=stage.terrain.get_node_or_null("MatriarchNursery") as Node3D
	if root==null:return false
	update_beds(root,field.boss_phase);update_rows(root,field.matriarch_mask)
	return true

static func segment_point(rect:Rect2,u:float,v:float,height:float)->Vector3:
	return Vector3(rect.position.x+rect.size.x*u,height,rect.position.y+rect.size.y*v)

static func rect_draw(fx:Node,segments:Array,fill:Array,rect:Rect2)->void:
	var a:=segment_point(rect,0.0,0.0,.10);var b:=segment_point(rect,1.0,0.0,.10)
	var c:=segment_point(rect,1.0,1.0,.10);var d:=segment_point(rect,0.0,1.0,.10)
	for edge in [[a,b],[b,c],[c,d],[d,a]]:Draw.line(fx,segments,edge[0],edge[1],.10)
	for x in 8:
		for z in 8:
			Draw.quad(fx,fill,segment_point(rect,x/8.0,z/8.0,.065),segment_point(rect,(x+1)/8.0,z/8.0,.065),
				segment_point(rect,(x+1)/8.0,(z+1)/8.0,.065),segment_point(rect,x/8.0,(z+1)/8.0,.065))

static func sector(fx:Node,lines:Array,fill:Array,from:Vector3,face:Vector3,radius:float,span:float,progress:float,active:bool)->void:
	var center:=from+Vector3.UP*.085;var direction:=(face-from).normalized()
	for n in 40:
		var a:=direction.rotated(Vector3.UP,lerpf(-span*.5,span*.5,float(n)/40.0))
		var b:=direction.rotated(Vector3.UP,lerpf(-span*.5,span*.5,float(n+1)/40.0))
		Draw.line(fx,lines,center+a*radius,center+b*radius,.10 if not active else .14)
		for band in 7:
			var r0:=radius*band/7.0;var r1:=radius*(band+1)/7.0
			Draw.quad(fx,fill,center+a*r0,center+b*r0,center+b*r1,center+a*r1)
	for sign_value in [-1.0,1.0]:Draw.line(fx,lines,center,center+direction.rotated(Vector3.UP,sign_value*span*.5)*radius,.105)
	if not active:
		var tip:=direction.rotated(Vector3.UP,lerpf(span*.5,-span*.5,progress))
		Draw.line(fx,lines,center+tip*(radius*.72),center+tip*radius,.18)

static func pulse_path(fx:Node,lines:Array,from:Vector3,slot:int,progress:float)->void:
	var points:=root_path(slot)
	points.push_front(from)
	points.append(Rules.bed(slot))
	for i in points.size()-1:
		var t:=clampf(progress*float(points.size()-1)-i,0.0,1.0)
		if t<=0.0:break
		var a:=points[i]+Vector3.UP*.075;var b:=a.lerp(points[i+1]+Vector3.UP*.075,t)
		Draw.line(fx,lines,a,b,.075 if t<1.0 else .035)

static func draw(fx:Node,hint:Dictionary,event:Dictionary)->void:
	var at:Vector3=fx.point(event.to);var start:Vector3=fx.point(event.from)
	var active:bool=event.get("active",false);var t:float=event.get("elapsed",0.0);var fade:float=1.0-float(event.get("decay",0.0))
	var lines:Array=[];var fill:Array=[];var color:=Color("#c99569") if not active else Color("#e2b295")
	var show_preview:=false;var show_bud:=false;var label_at:=at+Vector3.UP*1.2
	match str(event.role):
		"matriarch_ribs":
			var slot:int=event.slot
			if not active or fade>0.0:
				rect_draw(fx,lines,fill,Rules.strip(slot))
				var axis:=Rules.longitudinal(slot);var normal:=Rules.transverse(slot)
				for sign_value:float in [-1.0,1.0]:
					for i in 4:
						var p:=at+axis*((i-1.5)*1.65)+normal*sign_value*(Rules.RIB_WIDTH-.28)+Vector3.UP*.12
						var end:=p-normal*sign_value*1.13
						Draw.line(fx,lines,p,end,.09)
						Draw.line(fx,lines,end,end+normal*sign_value*.35+axis*.32,.07)
						Draw.line(fx,lines,end,end+normal*sign_value*.35-axis*.32,.07)
				show_preview=not active and t>.36 and at.distance_to(fx.observer)<fx.sight+Rules.RIB_LENGTH*.5
				if show_preview:
					if not hint.has("ribs"):
						hint.ribs=row_group(slot);hint.root.add_child(hint.ribs)
					for part:Node3D in hint.ribs.get_children():
						var inward:=normal*(at-part.position).dot(normal)
						var turn:=-.48*(1.0-smoothstep(.78,1.0,t))*signf(inward.dot(normal))
						part.basis=Basis(axis,turn)
						part.visible=part.position.distance_to(fx.observer)<=fx.sight+1.0
					hint.ribs.position.y=lerpf(-1.6,0.0,smoothstep(.36,.84,t));hint.ribs.show()
			# Persistent raised rows are projected by the same mask as collision.
		"matriarch_rake":
			sector(fx,lines,fill,start,fx.point(event.face),float(event.radius),float(event.span),t,active)
			label_at=start+(fx.point(event.face)-start).normalized()*3.5+Vector3.UP*.8
		"matriarch_hatch":
			color=Color("#91b38e")
			Draw.ring_outline(fx,lines,at+Vector3.UP*.09,.76,.075,true)
			pulse_path(fx,lines,start,int(event.bed),t)
			show_bud=Draw.local(fx,at)
			if show_bud:
				if not hint.has("bud"):
					hint.bud=Model.make(true);hint.root.add_child(hint.bud)
				hint.bud.position=at;Model.bud(hint.bud,t);hint.bud.show()
		"matriarch_scream":
			color=Color("#bd8b9c")
			for slot in Rules.BED_COUNT:
				pulse_path(fx,lines,start,slot,t)
			Draw.ring_outline(fx,lines,start+Vector3.UP*.09,float(event.radius)*t,.12,true)
			label_at=start+Vector3.UP*3.8
	if hint.has("ribs") and not show_preview:hint.ribs.hide()
	if hint.has("bud") and not show_bud:hint.bud.hide()
	var stroke:=hint.mesh as MeshInstance3D
	var mat:=stroke.material_override as StandardMaterial3D
	color.a=.88 if not active else .95*fade;mat.albedo_color=color;mat.emission=color
	Draw.paint_lines(fx,stroke,lines)
	Draw.paint_triangles(Draw.surface(hint,"nursery_fill",fx,.10 if not active else .20*fade,color),fill)
	Draw.label(hint,str(event.get("cue","")),label_at,not active and Draw.local(fx,label_at))
	hint.root.visible=not lines.is_empty() or not fill.is_empty() or show_preview or show_bud
