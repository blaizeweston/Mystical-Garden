extends RefCounted
## Render the same authored nursery bed and rib footprints that the
## battlefield and committed hazard owner use. No decorative collision.
const Rules=preload("res://matriarch_moves.gd")
const Model=preload("res://matriarch_model.gd")
const Draw=preload("res://bloom_arena_visuals.gd")
const GROWTH=preload("res://assets/shaders/matriarch_nursery_growth.gdshader")
const Props=preload("res://assets/terrain_m02/terrain_prop_geometry.gd")
const FLOOR=preload("res://assets/shaders/matriarch_nursery_floor.gdshader")
const ROLE:=["matriarch_ribs","matriarch_rake","matriarch_hatch","matriarch_scream",Rules.LANCE,Rules.CRUSH]
static var cradle:Mesh
static var pith:Mesh
static var shelter:Mesh
static var mulch:Mesh
static var bower:Mesh
static var bells:Mesh
static var underleaf:Mesh
static var dormant:ShaderMaterial
static var awake:ShaderMaterial
static var socket_dark:ShaderMaterial
static var socket_awake:ShaderMaterial
static var rootwood:ShaderMaterial
static var buried_wood:ShaderMaterial
static var root_forms:Array[PackedScene]=[]
static var cup_mesh:Mesh
const RAISED_ANGLE:=1.36

static func resources()->void:
	if dormant!=null:return
	Model.resources()
	dormant=ShaderMaterial.new();dormant.shader=GROWTH
	# The headless renderer cannot infer the shader's default parameter.
	dormant.set_shader_parameter("awake",false)
	awake=dormant.duplicate() as ShaderMaterial;awake.set_shader_parameter("awake",true)
	socket_dark=dormant;socket_awake=awake
	rootwood=dormant.duplicate() as ShaderMaterial;rootwood.set_shader_parameter("ground_root",true)
	buried_wood=rootwood.duplicate() as ShaderMaterial;buried_wood.set_shader_parameter("burial",1.)
	var garden:Node=load("res://assets/enemies/hollow_matriarch/nursery_beds.glb").instantiate()
	cradle=(garden.get_node("Cradle") as MeshInstance3D).mesh
	pith=(garden.get_node("Pith") as MeshInstance3D).mesh
	bower=(garden.get_node("Bower") as MeshInstance3D).mesh
	bells=(garden.get_node("Bells") as MeshInstance3D).mesh
	underleaf=(garden.get_node("Underleaf") as MeshInstance3D).mesh
	shelter=(garden.get_node("Shelter") as MeshInstance3D).mesh
	mulch=(garden.get_node("Mulch") as MeshInstance3D).mesh
	garden.free()
	# Keep one shared mesh and skin per variant. Only the pose belongs
	# to the individual root, including on a reconstructed bank.
	var study:Node=load("res://assets/enemies/hollow_matriarch/nursery_ribs.glb").instantiate()
	for i in 3:
		var spine:=study.get_node("Root%d/Skeleton3D"%i) as Skeleton3D
		var rib:=spine.get_node("Ivory%d"%i) as MeshInstance3D
		spine.name="Spine";rib.name="Rib";rib.owner=spine
		var form:=PackedScene.new()
		var error:=form.pack(spine)
		assert(error==OK)
		root_forms.append(form)
	cup_mesh=(study.get_node("RootCup") as MeshInstance3D).mesh
	study.free()

static func root_path(slot:int)->Array[Vector3]:
	var at:=Rules.bed(slot);var direction:=at.normalized();var side:=direction.cross(Vector3.UP)
	var controls:Array[Vector3]=[direction*4.15+side*.25,at*.43+side*(.50+.25*sin(slot)),at*.58-side*.34,
		at*.72+side*.52,at*.86-side*.30,at-direction*.54]
	var result:Array[Vector3]=[]
	for i in controls.size()-1:
		for j in 8:result.append(controls[i].cubic_interpolate(controls[i+1],controls[maxi(i-1,0)],controls[mini(i+2,controls.size()-1)],float(j)/8.0))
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
	mat.set_shader_parameter("rib_width",Rules.RIB_WIDTH);mat.set_shader_parameter("rib_thickness",Rules.RIB_THICKNESS)
	mat.set_shader_parameter("hatch_offset",Rules.hatch(0,1).distance_to(Rules.bed(0)))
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
	# The bower clasps the far side, leaving the approach clear. Scatter
	# drooping bells and dark fronds in uneven drifts along its shoulders.
	var rims:Array[Transform3D]=[]
	for slot in Rules.BED_COUNT:
		var at:=Rules.bed(slot)
		rims.append(Transform3D(Basis(Vector3.UP,atan2(at.x,at.z)),at))
	Draw.batch(root,"Bowers",bower,dormant,rims)
	var pale:Array[Transform3D]=[];var muted:Array[Transform3D]=[]
	for site in growth_sites(seed_value):
		var at:Vector3=site.at;var h:float=site.height;var yaw:float=site.yaw
		var basis:=Basis(Vector3.UP,yaw)
		var base:=at+Vector3.UP*.024
		if sin(yaw*1.41+float(site.slot))>.12:
			pale.append(Transform3D(basis.scaled_local(Vector3(1.34,1.,1.34)*h),base))
		else:
			muted.append(Transform3D(basis.scaled_local(Vector3(2.18,1.59,2.18)*h),base))
	# Shelter roots frame the edge of the slope. Skip the gate axes and
	# keep the plants inside the boundary low enough to see over.
	var hedge:Array[Transform3D]=[];var drift:Array[Transform3D]=[]
	for i in 24:
		if i%12==0:continue
		var yaw:=TAU*float(i)/24.
		var scale_y:=.89+.22*sin(float(i)*2.4)
		var axis:=Vector3(sin(yaw),0,cos(yaw))
		var basis:=Basis(Vector3.UP,yaw).scaled_local(Vector3(1.12,scale_y,.78))
		hedge.append(Transform3D(basis,axis*(Rules.ARENA_RADIUS+.11)+Vector3.UP*.40))
	for i in 192:
		var phase:=float(i)*2.39996+float(posmod(seed_value,97))*.011
		var axis:=Vector3(sin(phase),0,cos(phase))
		var basis:=Basis(Vector3.UP,phase*12.3)
		var size:=.64+.25*sin(phase*1.76)
		var radius:=Rules.ARENA_RADIUS-.09-.63*absf(cos(phase*2.41))
		if absf(axis.x)*radius>1.54:
			muted.append(Transform3D(basis.scaled_local(Vector3(1.51,.94,1.51)*size),axis*radius+Vector3.UP*.03))
		if i>=156:continue
		var slot:=i%Rules.BED_COUNT
		var at:=Rules.bed(slot)+axis*(1.26+.94*cos(phase*3.76)+float(i%4)*.46)
		if at.distance_to(Rules.hatch(slot,-1))<.86 or at.distance_to(Rules.hatch(slot,1))<.86:continue
		drift.append(Transform3D(basis.scaled_local(Vector3(size,1.,size)),at+Vector3.UP*.021))
	Draw.batch(root,"Shelter",shelter,dormant,hedge)
	Draw.batch(root,"ShedScales",mulch,dormant,drift)
	Draw.batch(root,"PaleFronds",bells,dormant,pale)
	Draw.batch(root,"WitheredLeaves",underleaf,dormant,muted)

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
		mat.set_shader_parameter("bark_color",Vector3(.92,.80,.65));mat.set_shader_parameter("leaf_color",Vector3(.81,.67,.61))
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
			# The runners plait over and under one another, dipping into
			# the soil before they fork toward the two actual emergence sites.
			var points:Array[Vector3]=[]
			for j in path.size():
				var t:=float(j)/float(path.size()-1)
				var coil:=float(j)*.42+slot*1.28
				var spread:=lerpf(.13*sin(coil),.73,smoothstep(.69,1.,t))
				var height:=.009+.044*sin(coil+side*1.47)-.094*(1.-t)**3
				points.append(path[j]+tangent*side*spread+Vector3.UP*height)
			Draw.root_tube(roots,points,.034,.138)
			for j in [15,22,29,35]:
				var twig:Array[Vector3]=[]
				for k in 7:
					var t:=float(k)/6.
					twig.append(points[j]+direction*(.62*t+.11*sin(6.*t))+tangent*side*t*.53+Vector3.UP*(.07*sin(PI*t)-.12*t))
				Draw.root_tube(roots,twig,.059,.008)
		for side in [-1,1]:
			var socket:=Node3D.new();socket.name="Hatch%d"%side;bed.add_child(socket)
			socket.position=Rules.hatch(slot,side)-at
			socket.rotation.y=slot*2.4+side*.97
			Model.mesh(socket,cradle,dormant,Vector3.UP*.026).name="Socket"
			Model.mesh(socket,pith,socket_dark,Vector3.UP*.037).name="Bud"
	for slot in Rules.RIB_COUNT:
		for row in Rules.rows(slot):
			# Broken bark shows through the scuff. Only a committed warning
			# draws the full lengths and the actual gaps.
			var line:=seam_path(slot,row)
			for j in line.size():
				line[j].y-=.067+.018*sin(slot+j*2.13+line[j].x*.62)
			Draw.root_tube(seams,line,.083,.072)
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
		var unfolding:=is_awake and bed.has_meta("awake") and bed.is_inside_tree()
		bed.set_meta("awake",is_awake)
		for side in [-1,1]:
			(bed.get_node("Hatch%d/Socket"%side) as MeshInstance3D).material_override=awake if is_awake else dormant
			var bud:=bed.get_node("Hatch%d/Bud"%side) as MeshInstance3D
			bud.material_override=socket_awake if is_awake else socket_dark
			# Initial construction and rejoin set the state immediately.
			if unfolding:
				bud.create_tween().tween_property(bud,"scale",Vector3.ONE,.36).from(Vector3(.41,.26,.41)).set_trans(Tween.TRANS_SINE)

static func row_group(slot:int,pattern:=0)->Node3D:
	resources()
	var group:=Node3D.new();group.name="Strip%d"%slot
	group.set_meta("pattern",pattern)
	var bark:=ShaderMaterial.new()
	bark.shader=Model.CAMBIUM
	group.set_meta("bark",bark)
	for tooth in Rules.TEETH:
		if not Rules.enabled(pattern,tooth):continue
		var pivot:=Node3D.new();group.add_child(pivot)
		pivot.name="Socket%d"%tooth
		pivot.position=Rules.socket(slot,tooth,pattern)
		var inward:=Rules.inward(slot,tooth)
		pivot.rotation.y=atan2(inward.x,inward.z)
		# Derive variation from the committed sockets, including after a rejoin.
		var variant:=(tooth+int(tooth>=6)+slot+pattern)%root_forms.size()
		var spine:=root_forms[variant].instantiate() as Skeleton3D
		pivot.add_child(spine)
		(spine.get_node("Rib") as MeshInstance3D).material_override=bark
		spine.set_meta("phase",tooth*4.1+slot+pattern*.47)
		Model.mesh(pivot,cup_mesh,bark,Vector3.ZERO).name="RootCup"
	pose_ribs(group,1.,1.,1.)
	return group

# The skin is authored in the exact impact pose. Propagate the bend from
# heel to tip in encounter time, so a late observer sees the same gesture.
static func flex_root(spine:Skeleton3D,t:float,age:float,sink:float)->float:
	var phase:float=spine.get_meta("phase")
	var delay:=.5+.5*sin(phase)
	var growing:=age<0.
	var growth:=smoothstep(.21+.145*delay,.57+.115*delay,t)
	var withdraw:=smoothstep(.12*delay,.84+.16*delay,sink)
	var length:=growth*(1.-withdraw)
	var angle:=RAISED_ANGLE
	var clock:=t*Rules.RIB_WINDUP_MS*.001 if growing else age
	var fold:=1.-growth+withdraw
	var flex:float
	if growing:
		# Gather, then lash. The tip holds the backswing after the heel
		# starts down, but every link arrives on the committed frame.
		angle*=1.-smoothstep(.72+.045*delay,.99,t)
		flex=1.-smoothstep(.84,1.,t)
	else:
		angle*=smoothstep(.085+.09*delay,.56+.12*delay,age)
		flex=angle/RAISED_ANGLE
	var sway:=.102*sin(phase+clock*2.8)*flex
	spine.position.y=.038-.23*(1.-length)
	spine.basis=(Basis(Vector3.BACK,sway)*Basis(Vector3.RIGHT,-angle)).scaled_local(
		Vector3(.5+.5*length,.12+.88*length,.04+.96*length))

	var previous:=Quaternion.IDENTITY
	for i in spine.get_bone_count():
		var u:=float(i)/float(spine.get_bone_count()-1)
		var wave:=phase+clock*3.8-4.8*u
		var curl:=1.93*fold+.4*sin(wave)+.17*cos(phase+clock*1.5)
		var pitch:=(curl*u-.13*sin(PI*u))*flex
		if growing:
			pitch+=angle-RAISED_ANGLE*(1.-smoothstep(.72+.045*delay+.115*u,.99+.01*u,t))
			pitch+=u*(.68*(1.-smoothstep(.37,.65,t))-.32*smoothstep(.58,.79,t))*flex
		else:
			pitch+=angle-RAISED_ANGLE*smoothstep(.085+.09*delay+.16*u,.56+.12*delay+.18*u,age)
		var bend:=Quaternion(Vector3.RIGHT,pitch)*Quaternion(Vector3.UP,.29*cos(wave)*u*flex)
		# Convert absolute tangent angles to local bends along the chain.
		spine.set_bone_pose_rotation(i,previous.inverse()*bend)
		previous=bend
	return length

static func pose_ribs(group:Node3D,t:float,decay:float,age:=-1.,sink:=0.)->void:
	var bark:ShaderMaterial=group.get_meta("bark")
	bark.set_shader_parameter("charge",1.-smoothstep(.0,.65,decay) if age>=0. else smoothstep(.52,1.,t))
	for pivot:Node3D in group.get_children():
		var spine:=pivot.get_node("Spine") as Skeleton3D
		var extension:=flex_root(spine,t,age,sink)
		(pivot.get_node("RootCup") as Node3D).scale=Vector3.ONE*maxf(extension,.001)
		spine.visible=extension>.001

static func withdraw_roots(progress:float,group:Node3D)->void:
	pose_ribs(group,1.,1.,Rules.RIB_LIFE_MS*.001+progress*Rules.RIB_SINK_MS*.001,progress)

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
			var tween:=old.create_tween();tween.tween_method(withdraw_roots.bind(old),0.,1.,Rules.RIB_SINK_MS*.001)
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
		var stem:=Rules.socket(slot,tooth,pattern)+Vector3.UP*.08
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
				pose_ribs(hint.ribs,t,1.-fade,0. if active else -1.)
				for part:Node3D in hint.ribs.get_children():
					part.visible=part.position.distance_to(fx.observer)<=fx.sight+1.
				hint.ribs.show()
			if raised:
				var strip:=fx.stage.terrain.get_node_or_null("MatriarchNursery/Strip%d"%slot) as Node3D
				if strip!=null:
					var age:=maxf(0.,Rules.RIB_LIFE_MS*.001-float(event.remaining))
					pose_ribs(strip,1.,1.-fade,age)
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
