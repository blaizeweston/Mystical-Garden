extends RefCounted
## Render the same authored nursery bed and rib footprints that the
## battlefield and committed hazard owner use. No decorative collision.
const Rules=preload("res://matriarch_moves.gd")
const Model=preload("res://matriarch_model.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const Petals=preload("res://bloom_model.gd")
const Props=preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const FLOOR=preload("res://assets/shaders/matriarch_nursery_floor.gdshader")
const ROLE:=["matriarch_ribs","matriarch_rake","matriarch_hatch","matriarch_scream",Rules.LANCE,Rules.CRUSH]
static var dormant:StandardMaterial3D
static var awake:StandardMaterial3D
static var socket_dark:StandardMaterial3D
static var socket_awake:StandardMaterial3D
static var rootwood:StandardMaterial3D
static var buried_wood:StandardMaterial3D
static var rib_mesh:ArrayMesh
static var ridge_mesh:ArrayMesh
const RAISED_ANGLE:=1.36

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
	# Local +Z is the strike direction. At impact the widest vertices
	# are exactly on the tapered boundary used by the host.
	var surface:=SurfaceTool.new();surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous:=PackedVector3Array()
	var spine:Array[Vector3]=[]
	var widths:Array[float]=[]
	for j in Rules.SECTIONS+1:
		var t:=float(j)/Rules.SECTIONS
		var ring:=PackedVector3Array()
		var arch:=sin(PI*t)
		var radius:=.023+.16*(1.-t)
		var height:=radius+.37*arch
		var width:=Rules.half_width(t)
		for k in 12:
			var angle:=TAU*k/12.
			ring.append(Vector3(width*cos(angle),height+radius*sin(angle),Rules.along(t)))
		# A dark winding seam in the back of each ivory hook.
		if j>0 and j<Rules.SECTIONS:
			spine.append(Vector3(.12*arch*sin(6.*t),height+radius*.89,Rules.along(t)))
			widths.append(lerpf(.079,.015,t))
		if j>0:
			for k in 12:
				var next:=(k+1)%12
				for point:Vector3 in [previous[k],ring[next],previous[next],previous[k],ring[k],ring[next]]:
					surface.set_uv(Vector2(point.x+.5,point.z));surface.add_vertex(point)
		if j in [0,Rules.SECTIONS]:
			for k in range(1,11):
				for index in ([0,k,k+1] if j==0 else [0,k+1,k]):
					surface.set_uv(Vector2(.5,.5));surface.add_vertex(ring[index])
		previous=ring
	surface.index();surface.generate_normals()
	rib_mesh=surface.commit()
	ridge_mesh=Model.tube(spine,widths)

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

static func row_group(slot:int,pattern:=0)->Node3D:
	resources()
	var group:=Node3D.new();group.name="Strip%d"%slot
	group.set_meta("pattern",pattern)
	for tooth in Rules.TEETH:
		if not Rules.enabled(pattern,tooth):continue
		var pivot:=Node3D.new();group.add_child(pivot)
		pivot.name="Socket%d"%tooth
		pivot.position=Rules.socket(slot,tooth)
		var inward:=Rules.inward(slot,tooth)
		pivot.rotation.y=atan2(inward.x,inward.z)
		var rib:=Model.mesh(pivot,rib_mesh,Model.wood,Vector3.UP*.038)
		rib.name="Rib"
		Model.mesh(rib,ridge_mesh,rootwood,Vector3.ZERO)
		Model.joint(pivot,Vector3.UP*.10,Vector3(Rules.BASE_HALF*2,.49,Rules.RIB_THICKNESS),rootwood)
	pose_ribs(group,1.,true,1.)
	return group

static func pose_ribs(group:Node3D,t:float,active:bool,decay:float)->void:
	# Rise, hold high, accelerate down into the dirt, pause at impact and rebound.
	var angle:=RAISED_ANGLE*(1.-pow(smoothstep(.76,1.,t),2.))
	if active:angle=RAISED_ANGLE*smoothstep(.28,1.,decay)
	group.position.y=0. if active else lerpf(-2.22,0.,smoothstep(.21,.62,t))
	for pivot in group.get_children():
		pivot.get_node("Rib").rotation.x=-angle

static func update_rows(root:Node3D,mask:int)->void:
	root.set_meta("rib_mask",mask)
	for slot in Rules.RIB_COUNT:
		var name:="Strip%d"%slot
		var old:=root.get_node_or_null(name) as Node3D
		if mask&(1<<slot):
			var pattern:=Rules.pattern_at(mask,slot)
			if old!=null and old.get_meta("pattern")!=pattern:
				root.remove_child(old);old.queue_free();old=null
			if old==null:root.add_child(row_group(slot,pattern))
		elif old!=null:
			old.name="Sinking%d"%slot
			var tween:=old.create_tween();tween.tween_property(old,"position:y",-2.22,Rules.RIB_SINK_MS*.001)
			tween.tween_callback(old.queue_free)

static func update(stage:Node,field:RefCounted)->bool:
	var root:=stage.terrain.get_node_or_null("MatriarchNursery") as Node3D
	if root==null or root.get_meta("map_key",Vector3i(-1,-1,-1))!=field.configured_key:return false
	update_beds(root,field.boss_phase);update_rows(root,field.matriarch_mask)
	return true

static func rib_warning(fx:Node,lines:Array,fill:Array,slot:int,pattern:int,progress:float,impact:float)->void:
	var axis:=Rules.longitudinal(slot)
	for tooth in Rules.TEETH:
		if not Rules.enabled(pattern,tooth):continue
		var stem:=Rules.socket(slot,tooth)+Vector3.UP*.08
		var normal:=Rules.inward(slot,tooth)
		var a:=stem+normal*Rules.along(0.)-axis*Rules.BASE_HALF
		var b:=a+axis*Rules.BASE_HALF*2.
		Draw.line(fx,lines,a,b,.06)
		for n in range(1,Rules.SECTIONS+1):
			var t:=float(n)/Rules.SECTIONS
			var center:=stem+normal*Rules.along(t)
			var c:=center+axis*Rules.half_width(t);var d:=center-axis*Rules.half_width(t)
			Draw.quad(fx,fill,a,b,c,d)
			Draw.line(fx,lines,a,d,.052);Draw.line(fx,lines,b,c,.052)
			a=d;b=c
		Draw.line(fx,lines,a,b,.06)
		var tip:=stem+normal*Rules.along(progress)
		var dash:=axis*Rules.half_width(progress)
		Draw.line(fx,lines,tip-dash,tip+dash,.095)
		if impact>0.:
			# Brief splinters along the individual impact, never across an opening.
			for j in 3:
				var origin:=stem+normal*(.36+j*.60)
				var drift:=axis*(.15*sin(tooth*9.+j*2.)) + Vector3.UP*(.4+.29*cos(j+tooth))
				Draw.line(fx,lines,origin+drift*(1.-impact),origin+drift*(1.-impact*.47),.07*impact)

static func lance_warning(fx:Node,lines:Array,fill:Array,start:Vector3,aim:Vector3,t:float,force:float)->void:
	var edge:=aim.cross(Vector3.UP)*Rules.LANCE_HALF
	var origin:=start+Vector3.UP*.085
	var end:=origin+aim*Rules.LANCE_REACH
	for side:float in [-1.,1.]:Draw.line(fx,lines,origin+edge*side,end+edge*side,.095)
	for point in [origin,origin.lerp(end,t),end]:Draw.line(fx,lines,point-edge,point+edge,.11)
	for j in 16:
		var a:=origin.lerp(end,j/16.);var b:=origin.lerp(end,(j+1)/16.)
		Draw.quad(fx,fill,a-edge,b-edge,b+edge,a+edge)
		var stem:=a+edge*.36*sin(j*4.)
		var tip:=b+edge*.36*sin((j+1)*4.)
		Draw.line(fx,lines,stem,tip,.065)
		if force>0.:Draw.line(fx,lines,stem,tip+Vector3.UP*force*(.77+.4*cos(j*2.)),.17*force)

static func crush_warning(fx:Node,lines:Array,fill:Array,start:Vector3,t:float,force:float)->void:
	var center:=start+Vector3.UP*.09
	Draw.ring_outline(fx,lines,center,Rules.CRUSH_RADIUS,.11)
	Draw.ring_outline(fx,lines,center,Rules.CRUSH_RADIUS*t,.07,true)
	for i in 36:
		var a:=Draw.ray(i*TAU/36.)*Rules.CRUSH_RADIUS
		var b:=Draw.ray((i+1)*TAU/36.)*Rules.CRUSH_RADIUS
		for j in 4:
			Draw.quad(fx,fill,center+a*(j/4.),center+b*(j/4.),center+b*((j+1)/4.),center+a*((j+1)/4.))
		if i%3==0:
			var root:=center+a*.38
			Draw.line(fx,lines,root,center+b*.8,.08)
			Draw.line(fx,lines,center+b*.8,center+a+Vector3.UP*force,.09+.12*force)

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
	var lines:Array=[];var fill:Array=[];var color:=Color("#e9d5b6") if not active else Color("#e4ae93")
	var show_preview:=false;var show_bud:=false
	match str(event.role):
		"matriarch_ribs":
			var slot:int=event.slot
			var pattern:int=event.get("pattern",0)
			var raised:bool=event.get("raised",false)
			if not active or fade>0.:
				rib_warning(fx,lines,fill,slot,pattern,t,fade if active else 0.)
			show_preview=not raised and t>.21 and at.distance_to(fx.observer)<fx.sight+Rules.RIB_LENGTH*.6
			if show_preview:
				if not hint.has("ribs"):
					hint.ribs=row_group(slot,pattern);hint.root.add_child(hint.ribs)
				pose_ribs(hint.ribs,t,active,1.-fade)
				for part:Node3D in hint.ribs.get_children():
					part.visible=part.position.distance_to(fx.observer)<=fx.sight+1.
				hint.ribs.show()
			if raised:
				var strip:=fx.stage.terrain.get_node_or_null("MatriarchNursery/Strip%d"%slot) as Node3D
				if strip!=null:pose_ribs(strip,1.,true,1.-fade)
		Rules.LANCE:
			lance_warning(fx,lines,fill,start,start.direction_to(fx.point(event.face)),t,fade if active else 0.)
		Rules.CRUSH:
			crush_warning(fx,lines,fill,start,t,fade if active else 0.)
		"matriarch_rake":
			sector(fx,lines,fill,start,fx.point(event.face),float(event.radius),float(event.span),t,active)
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
	if hint.has("ribs") and not show_preview:hint.ribs.hide()
	if hint.has("bud") and not show_bud:hint.bud.hide()
	var stroke:=hint.mesh as MeshInstance3D
	var mat:=stroke.material_override as StandardMaterial3D
	color.a=.88 if not active else .95*fade;mat.albedo_color=color;mat.emission=color
	Draw.paint_lines(fx,stroke,lines)
	Draw.paint_triangles(Draw.surface(hint,"nursery_fill",fx,.10 if not active else .20*fade,color),fill)
	hint.root.visible=not lines.is_empty() or not fill.is_empty() or show_preview or show_bud
