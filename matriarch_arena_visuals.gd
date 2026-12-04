extends RefCounted
## Render the same authored nursery bed and rib footprints that the
## battlefield and committed hazard owner use. No decorative collision.
const Rules=preload("res://matriarch_moves.gd")
const Model=preload("res://matriarch_model.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const Petals=preload("res://bloom_model.gd")
const Props=preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const FLOOR=preload("res://assets/shaders/matriarch_nursery_floor.gdshader")
const ROLE:=["matriarch_ribs","matriarch_rake","matriarch_hatch","matriarch_scream"]
static var dormant:StandardMaterial3D
static var awake:StandardMaterial3D
static var socket_dark:StandardMaterial3D
static var socket_awake:StandardMaterial3D
static var rootwood:StandardMaterial3D
static var buried_wood:StandardMaterial3D
static var rib_meshes:Array[ArrayMesh]=[]

static func resources()->void:
	if dormant!=null:return
	Model.resources()
	dormant=Model.material(Color("#59443b"));dormant.albedo_texture=preload("res://assets/terrain_m02/revised/ground/B.png");dormant.cull_mode=BaseMaterial3D.CULL_DISABLED
	awake=Model.material(Color("#ab778a"),.08);awake.albedo_texture=dormant.albedo_texture;awake.cull_mode=BaseMaterial3D.CULL_DISABLED
	socket_dark=Model.material(Color("#77695d"));socket_awake=Model.material(Color("#b584a0"),.22)
	rootwood=Model.wood.duplicate() as StandardMaterial3D
	rootwood.albedo_color=Color("#b59b81");rootwood.cull_mode=BaseMaterial3D.CULL_DISABLED
	rootwood.albedo_texture=preload("res://assets/enemies/orchard_walking_grove_Bark albedo.png")
	rootwood.emission_enabled=true;rootwood.emission=Color("#5d4942");rootwood.emission_energy_multiplier=.10
	buried_wood=rootwood.duplicate() as StandardMaterial3D;buried_wood.albedo_color=Color("#b4a38c")
	for i in 4:
		var points:Array[Vector3]=[];var radii:Array[float]=[]
		for j in 13:
			var t:=float(j)/12.0
			points.append(Vector3(.04*sin(t*TAU+i),1.43*sin(t*PI*.76)*(1.0+.045*sin(i*2.1)),1.10*pow(sin(t*PI*.5),1.75)))
			radii.append(lerpf(.19,.03,t)*(.95+.04*cos(i*1.9)))
		rib_meshes.append(Model.tube(points,radii))

static func root_path(slot:int)->Array[Vector3]:
	var at:=Rules.bed(slot);var direction:=at.normalized();var side:=direction.cross(Vector3.UP)
	var controls:Array[Vector3]=[direction*4.15+side*.25,at*.43+side*(.50+.25*sin(slot)),at*.58-side*.34,
		at*.72+side*.52,at*.86-side*.30,at-direction*.54]
	var result:Array[Vector3]=[]
	for i in controls.size()-1:
		for j in 4:result.append(controls[i].cubic_interpolate(controls[i+1],controls[maxi(i-1,0)],controls[mini(i+2,controls.size()-1)],float(j)/4.0))
	result.append(controls.back());return result

static func ground(root:Node3D,field:RefCounted)->void:
	var outline:PackedVector2Array=field.generated.layout.boundary.playable.outline
	var tool:=SurfaceTool.new();tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in Geometry2D.triangulate_polygon(outline):
		var at:=outline[index];tool.set_uv(at);tool.set_normal(Vector3.UP);tool.add_vertex(Vector3(at.x,.022,at.y))
	var mat:=ShaderMaterial.new();mat.shader=FLOOR
	mat.set_shader_parameter("soil",preload("res://assets/terrain_m02/revised/ground/B.png"));mat.set_shader_parameter("litter",preload("res://assets/terrain_m02/revised/ground/D.png"))
	mat.set_shader_parameter("bed_radius",Rules.BED_RADIUS);mat.set_shader_parameter("arena_radius",Rules.ARENA_RADIUS)
	mat.set_shader_parameter("rib_distance",Rules.RIB_DISTANCE);mat.set_shader_parameter("rib_length",Rules.RIB_LENGTH)
	mat.set_shader_parameter("rib_width",Rules.RIB_WIDTH);mat.set_shader_parameter("rib_gap",Rules.RIB_GAP);mat.set_shader_parameter("rib_thickness",Rules.RIB_THICKNESS)
	mat.set_shader_parameter("seed_phase",float(posmod(field.configured_key.z,997))*.011)
	mat.set_shader_parameter("awake_mask",0)
	var surface:=Model.mesh(root,tool.commit(),mat,Vector3.ZERO);surface.name="TurnedEarth";surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func growth_sites(seed_value:int)->Array[Dictionary]:
	var phase:=float(posmod(seed_value,997))*.013
	var result:Array[Dictionary]=[]
	for slot in Rules.BED_COUNT:
		var at:=Rules.bed(slot);var dir:=at.normalized();var tangent:=dir.cross(Vector3.UP)
		# Crowded outer/flank pockets, open inward and between the two sites.
		for i in 23:
			var a:=lerpf(-2.03,2.03,float(i)/22.0)+.21*sin(i*3.6+phase+slot)
			var point:=at+(dir*cos(a)+tangent*sin(a))*(1.66+.43*sin(i*2.43+slot+phase))
			if point.distance_to(Rules.hatch(slot,-1))<.85 or point.distance_to(Rules.hatch(slot,1))<.85:continue
			var height:=.21+.20*(.5+.5*sin(i*3.97+phase+slot))
			result.append({"at":point,"height":height,"yaw":i*2.39996+slot+phase,"slot":slot})
	return result

static func growth(root:Node3D,seed_value:int)->void:
	Petals.resources()
	var branches:Array[Transform3D]=[];var pale:Array[Transform3D]=[];var muted:Array[Transform3D]=[]
	for site in growth_sites(seed_value):
		var at:Vector3=site.at;var h:float=site.height;var yaw:float=site.yaw
		var base:=at+Vector3.UP*.024;var dir:=Vector3(sin(yaw),0,cos(yaw))
		var knee:=base+Vector3.UP*h*.52+dir*.035;var top:=base+Vector3.UP*h+dir*.075
		branches.append(Draw.pose_segment(base,knee,.037));branches.append(Draw.pose_segment(knee,top,.021))
		for i in 3:
			var turn:=yaw+i*2.39996;var size:=h*(.72+float(i)*.07)
			var leaf_at:=knee.lerp(top,float(i)/3.0)
			var pose:=Transform3D((Basis(Vector3.UP,turn)*Basis(Vector3.RIGHT,-.27)).scaled_local(Vector3(size*.57,size*.45,size)),leaf_at)
			if i==1:muted.append(pose)
			else:pale.append(pose)
	var leaf:=Model.material(Color("#afa392"));leaf.cull_mode=BaseMaterial3D.CULL_DISABLED
	var dry:=Model.material(Color("#7f7864"));dry.cull_mode=BaseMaterial3D.CULL_DISABLED
	Draw.batch(root,"StuntedStems",Model.limb_mesh,rootwood,branches)
	Draw.batch(root,"PaleFronds",Petals.petal_mesh,leaf,pale)
	Draw.batch(root,"WitheredLeaves",Petals.petal_mesh,dry,muted)

static func scenery_sites(seed_value:int)->Array[Dictionary]:
	var phase:=float(posmod(seed_value,1009))*.009
	var records:Array[Dictionary]=[]
	for slot in Rules.BED_COUNT:
		var at:=Rules.bed(slot);var dir:=at.normalized();var tangent:=dir.cross(Vector3.UP)
		for hand:float in [-1.0,1.0]:
			var point:=at+dir*(1.46+.17*sin(phase+slot+hand))+tangent*hand*1.66
			var type:="fern_e" if (slot+int(hand))%2==0 else "fern_f"
			records.append({"id":type,"role":"fern","at":Vector2(point.x,point.z),"size":Vector3(.71,.34,.72),"yaw":phase+slot*2.1+hand})
			point=at+dir*2.04+tangent*hand*(.62+.14*cos(slot+phase))
			type="fungus_a" if slot%2==0 else "fungus_b"
			records.append({"id":type,"role":"fungus","at":Vector2(point.x,point.z),"size":Vector3(.60,.27,.56),"yaw":phase+slot+hand})
	return records

static func scenery_dressing(stage:Node,root:Node3D,scenery,seed_value:int)->void:
	var groups:Dictionary={}
	for row in scenery_sites(seed_value):
		var asset:Dictionary=scenery.asset(row.id);var bounds:AABB=asset.bounds
		var basis:=Basis(Vector3.UP,row.yaw)*Basis.from_scale(Vector3(row.size)/bounds.size)
		var pose:=Props.placed_pose(bounds,basis,row.at,.022)
		if not groups.has(row.id):groups[row.id]={"role":row.role,"poses":[]}
		groups[row.id].poses.append(pose)
	for id:String in groups:
		var group:Dictionary=groups[id];var model:Dictionary=scenery.entry(id,group.role,false)
		var mat:=model.material.duplicate() as ShaderMaterial
		mat.set_shader_parameter("bark_color",Vector3(.92,.80,.65));mat.set_shader_parameter("leaf_color",Vector3(.94,.83,.66))
		var poses:Array[Transform3D]=[];poses.assign(group.poses)
		Draw.batch(root,"Nursery_"+id,model.mesh,mat,poses)
		stage.wilds_air.materials["nursery_"+id]=mat

static func seam_path(slot:int,row:Rect2)->Array[Vector3]:
	var center:=Vector3(row.get_center().x,.013,row.get_center().y)
	var forward:=Rules.longitudinal(slot);var side:=Rules.transverse(slot)
	var half_length:=maxf(row.size.x,row.size.y)*.5
	var result:Array[Vector3]=[]
	for i in 9:
		var t:=float(i)/8.0
		result.append(center+forward*lerpf(-half_length+.08,half_length-.08,t)+side*(.048*sin(i*1.87+slot)))
	return result

static func build(stage:Node,parent:Node,field:RefCounted)->void:
	resources()
	var root:=Node3D.new();root.name="MatriarchNursery";parent.add_child(root);root.position=stage.WILD_OFFSET
	root.set_meta("map_key",field.configured_key);ground(root,field)
	var roots:=SurfaceTool.new();roots.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seams:=SurfaceTool.new();seams.begin(Mesh.PRIMITIVE_TRIANGLES)
	for slot in Rules.BED_COUNT:
		var at:=Rules.bed(slot)
		var bed:=Node3D.new();bed.name="Bed%d"%slot;root.add_child(bed);bed.position=at
		var direction:=at.normalized();var tangent:=direction.cross(Vector3.UP)
		var path:=root_path(slot)
		for side:float in [-1.0,1.0]:
			var points:Array[Vector3]=[]
			for j in path.size():
				points.append(path[j]+tangent*(side*(.05+.16*sin(float(j)/float(path.size()-1)*PI))+.075*sin(slot+j*.43+side))+Vector3.UP*.007)
			Draw.root_tube(roots,points,.024,.104)
			for j in [7,15]:
				var sidebranch:Array[Vector3]=[points[j],points[j]+direction*.20+tangent*side*.16,points[j]+direction*.41+tangent*side*.36+Vector3.DOWN*.036]
				Draw.root_tube(roots,sidebranch,.054,.012)
		var rim:Array[Vector3]=[]
		for i in 25:
			var angle:=lerpf(-2.20,2.20,float(i)/24.0)
			rim.append(at+direction*cos(angle)*(1.63+.15*sin(i*.54+slot))+tangent*sin(angle)*(1.98+.12*cos(i*.48+slot))+Vector3.UP*.032)
		Draw.root_tube(roots,rim,.12,.095)
		for i in [3,8,15,21]:
			var outward:=(rim[i]-at).normalized();var branch:Array[Vector3]=[rim[i],rim[i]+outward*.24+Vector3.UP*.035,rim[i]+outward*.53+Vector3.DOWN*.01]
			Draw.root_tube(roots,branch,.085,.018)
		for side in [-1,1]:
			var hatch_at:=Rules.hatch(slot,side)-at
			var socket:=Node3D.new();socket.name="Hatch%d"%side;bed.add_child(socket);socket.position=hatch_at
			var marker:=Model.mesh(socket,Draw.bed(),dormant,Vector3.UP*.046,Vector3(.37,1,.34));marker.name="Socket";marker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			# A low curled sprout beside each actual emergence point. It never
			# replaces the authoritative growing sapling or marks a hit zone.
			var base:=direction*.32+Vector3.UP*.04
			Model.branch(socket,base,base+Vector3.UP*.19+tangent*.045,.058,rootwood)
			var tip:=Model.branch(socket,base+Vector3.UP*.19+tangent*.045,base+Vector3.UP*.31-tangent*.07,.037,socket_dark);tip.name="Bud"
	for slot in Rules.RIB_COUNT:
		for row in Rules.rows(slot):Draw.root_tube(seams,seam_path(slot,row),.065,.052)
	var root_mesh:=Model.mesh(root,roots.commit(),rootwood,Vector3.ZERO);root_mesh.name="RootwoodBeds";root_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var seam_mesh:=Model.mesh(root,seams.commit(),buried_wood,Vector3.ZERO);seam_mesh.name="BuriedRibSeams";seam_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	growth(root,field.configured_key.z)
	var features:Node3D=parent.get_node("Wilds/Features")
	scenery_dressing(stage,root,features.scenery,field.configured_key.z)
	stage.set_wilds_art(stage.wilds_art_values)
	update_beds(root,field.boss_phase)
	update_rows(root,field.matriarch_mask)

static func update_beds(root:Node3D,phase:int)->void:
	var active:=Rules.active_beds(phase)
	root.set_meta("phase",phase)
	var mask:=0
	for slot in active:mask|=1<<slot
	var floor_material:ShaderMaterial=root.get_node("TurnedEarth").material_override
	if root.get_meta("awake_mask",-1)!=mask:
		floor_material.set_shader_parameter("awake_mask",mask);root.set_meta("awake_mask",mask)
	for slot in Rules.BED_COUNT:
		var bed:=root.get_node("Bed%d"%slot)
		var is_awake:=slot in active
		if bed.get_meta("awake",not is_awake)==is_awake:continue
		bed.set_meta("awake",is_awake)
		for side in [-1,1]:
			(bed.get_node("Hatch%d/Socket"%side) as MeshInstance3D).material_override=awake if is_awake else dormant
			(bed.get_node("Hatch%d/Bud"%side) as MeshInstance3D).material_override=socket_awake if is_awake else socket_dark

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
	root.set_meta("rib_mask",mask)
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
	if root==null or root.get_meta("map_key",Vector3i(-1,-1,-1))!=field.configured_key:return false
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
	var length:=0.0
	for i in points.size()-1:length+=points[i].distance_to(points[i+1])
	var left:=progress*length
	for i in points.size()-1:
		var distance:=points[i].distance_to(points[i+1])
		if left<=0.0:break
		var t:=clampf(left/maxf(distance,.001),0.0,1.0);left-=distance
		var a:=points[i]+Vector3.UP*.14;var b:=a.lerp(points[i+1]+Vector3.UP*.14,t)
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
				# Previously dormant beds visibly receive the awakening at
				# their two sockets, independent of whether brood capacity
				# admits a hatch. Actual hatches retain their own separate tell.
				if slot not in Rules.active_beds(Rules.MIDDLE) and t>.80:
					var junction:=Rules.bed(slot)+Vector3.UP*.14
					for side in [-1,1]:Draw.line(fx,lines,junction,junction.lerp(Rules.hatch(slot,side)+Vector3.UP*.14,clampf((t-.80)/.20,0.0,1.0)),.085)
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
