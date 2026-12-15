extends SceneTree
const Art=preload("res://cinderbole_presentation.gd")
const Embers=preload("res://cinderbole_embers.gd")
const Exhibit=preload("res://developer_arena/cinderbole_exhibit.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,detail:String)->void:
	if not ok:failed=true;printerr("FAIL Cinderbole art: ",detail)
	else:print("PASS ",detail)
func poses(art:Node3D)->Array:
	var ret:Array=[]
	for i in art.skeleton.get_bone_count():ret.append(art.skeleton.get_bone_pose(i))
	return ret

func check_stride(exhibit:Node3D)->void:
	var art=exhibit.rig
	var contacts:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
	var planted:=[false,false,false]
	var highest:=[0.,0.,0.]
	var drift:=0.
	var brace_count:=3
	var min_x:=INF
	var max_x:=-INF
	for frame in 241:
		exhibit.seek("walk",frame*Art.STRIDE/(120.*1.25))
		var supports:=0
		for i in 3:
			var bone:int=art.bones[Art.ROOTS[i]]
			var foot:Vector3=art.skeleton.to_global(art.skeleton.get_bone_global_pose(bone).origin)
			var lift:float=foot.y-art.skeleton.get_bone_global_rest(bone).origin.y
			highest[i]=maxf(highest[i],lift)
			if lift<.0001:
				supports+=1
				if not planted[i]:contacts[i]=foot
				drift=maxf(drift,foot.distance_to(contacts[i]))
				planted[i]=true
			else:planted[i]=false
		brace_count=mini(brace_count,supports)
		min_x=minf(min_x,art.crown_position.x)
		max_x=maxf(max_x,art.crown_position.x)
	print("CINDER_STRIDE drift=",drift," lift=",highest," crown travel=",max_x-min_x)
	check(brace_count>=2 and highest.min()>.12,"roots peel separately with at least two supports")
	check(drift<.002,"weight-bearing roots hold world position across stride wrap")
	check(max_x-min_x>.25,"crown shifts weight between the planted roots")
	exhibit.seek("walk",.64)
	var saved:=poses(art)
	exhibit.seek("sweep",2.3);exhibit.seek("walk",.64)
	check(poses(art)==saved,"distance-driven walk rewinds from sweep without stale stance")

func check_live_stride(art:Node3D)->void:
	# Straight motion in world metres, rotated and scaled as a larger enemy.
	art.scale=Vector3.ONE*1.3
	art.rotation.y=.8
	var motion:=art.global_basis*Vector3.BACK*(Art.STRIDE/60.)
	var anchor:=Vector3.ZERO
	var drift:=0.
	for frame in range(1,157):
		art.position+=motion
		art.live_pose(frame/60.,motion,1./60.,false,false,{},0,false)
		if frame>=121:
			var foot:Vector3=art.skeleton.to_global(art.skeleton.get_bone_global_pose(art.bones.RootLeft).origin)
			if frame==121:anchor=foot
			drift=maxf(drift,foot.distance_to(anchor))
	check(drift<.002,"live stance compensates for rendered scale and heading")
	var walking:=poses(art)
	art.live_pose(3.,Vector3.ZERO,.016,true,false,{"mode":"charge","remaining":1.5,"total":1.5},1,false)
	check(poses(art)==walking,"committed sweep starts from the walking pose")
	art.live_pose(4.5,Vector3.ZERO,.016,true,false,{"mode":"charge","remaining":0.,"total":1.5},1,false)
	var strike:=poses(art)
	var contact:Vector3=art.bough_position
	art.live_pose(4.5,Vector3.ZERO,.016,false,true,{"mode":"cinder_sweep_recovery","elapsed":0.,"total":2.3},1,false)
	check(poses(art)==strike,"no release snap at the live windup to recovery boundary")
	art.pose_at(4.75,0.,0.,"sweep_recovery",.11,1)
	check(art.bough_position.x<contact.x-.1 and strike[art.bones.RootLeft]==art.skeleton.get_bone_pose(art.bones.RootLeft),"bough follows through while braced")
	art.pose_at(6.8,0.,0.,"sweep_recovery",1.,1)
	var settled:=poses(art)
	art.pose_at(6.8,0.,0.,"idle",0.,1)
	check(settled==poses(art),"recovery settles back into idle")

func run()->void:
	var art=Art.new();root.add_child(art)
	var second=Art.new();root.add_child(second)
	var triangles:=0
	for surface in art.body.mesh.get_surface_count():
		var data:Array=art.body.mesh.surface_get_arrays(surface);triangles+=data[Mesh.ARRAY_INDEX].size()/3
	check(triangles==9618 and art.bones.size()==6 and art.body.skin!=null,"original triangle count and six independently weighted bones")
	check(art.material!=second.material and art.embers.motes!=second.embers.motes and art.material.get_shader_parameter("source_albedo")!=null,"source pigment and private material/particles")
	var rest:=poses(art)
	art.pose_at(.7,.57,1.,"walk",0.,0)
	check(poses(art)!=rest and art.bough_position.y<.70,"distance-driven rooted gait with low bough")
	art.pose_at(1.,0.,0.,"sweep_tell",.54,0)
	var braced:Transform3D=art.skeleton.get_bone_pose(art.bones.RootLeft)
	var start:Vector3=art.bough_position
	art.pose_at(1.5,0.,0.,"sweep_tell",1.,0)
	var end:Vector3=art.bough_position
	print("CINDER_ART_SWEEP ",start," -> ",end)
	check(start.x>.4 and end.x<-.15 and end.z>.2 and braced.is_equal_approx(art.skeleton.get_bone_pose(art.bones.RootLeft)),"root stays planted and bough crosses the front")
	var locked:=poses(art)
	art.pose_at(1.5,0.,0.,"sweep_tell",1.,1)
	check(poses(art)==locked and art.material.get_shader_parameter("crack_stage")==1.,"first persistent fissures do not reset sweep")
	art.pose_at(1.5,0.,0.,"sweep_tell",1.,2)
	check(poses(art)==locked and art.crack_stage==2,"second persistent fissures retain same contact pose")
	art.pose_at(2.,0.,0.,"rupture_tell",.8,2)
	check(art.heat>.5 and art.embers.count>9,"radial brace increases internal heat and embers")
	art.pose_at(3.,0.,0.,"rupture_recovery",1.,2)
	check(art.crack_stage==2 and is_zero_approx(art.heat),"rupture settles to persistent fissures")
	art.pose_at(0.,0.,0.,"idle",0.,0)
	check(poses(art)==rest and poses(second)==rest,"deterministic restored rig across independent instances")
	var fx=Embers.new();root.add_child(fx)
	fx.patch(Vector3.ZERO,.65,false,2.6,2.2,0.,Vector3.ZERO,10.)
	var warning:int=fx.count
	fx.patch(Vector3.ZERO,.65,true,1.2,2.2,1.,Vector3.ZERO,10.)
	check(fx.extent<.65 and fx.count>warning,"active patch adds sparks inside exact patch footprint")
	fx.patch(Vector3.ZERO,.65,true,0.,2.2,2.2,Vector3.ZERO,10.)
	check(fx.count==warning,"expired heat decays to non-glowing coals until owner removes hint")
	fx.rupture(Vector3.ZERO,3.2,.6,Vector3.ZERO,10.)
	check(fx.extent<=3.2 and fx.count>0 and fx.count<=fx.CAP,"radial receipt particles never leave actual radius")
	fx.rupture(Vector3.ZERO,3.2,.6,Vector3(20,0,0),1.)
	check(fx.count==0,"particle receipt respects current sight")
	var exhibit=Exhibit.new();root.add_child(exhibit)
	check_stride(exhibit)
	check_live_stride(second)
	exhibit.seek("sweep",1.22);var reference:=poses(exhibit.rig)
	exhibit.seek("rupture2",1.3);exhibit.seek("sweep",1.22)
	check(poses(exhibit.rig)==reference,"frame-matched rewind after rupture")
	exhibit.configure_styles({"enabled":false},{})
	check(exhibit.rig.material.get_shader_parameter("intensity")==0. and exhibit.rig.embers.count>0,"shader can be disabled independently")
	exhibit.configure_styles({}, {"enabled":false});exhibit.seek("rupture2",1.3)
	check(exhibit.rig.embers.count==0 and exhibit.burst.count==0 and exhibit.rig.material.get_shader_parameter("intensity")==1.,"particle layer can be disabled without removing fissures")
	for i in 20:exhibit.seek("walk",float(i%6))
	check(exhibit.rig.embers.motes.instance_count==fx.CAP and exhibit.patches.size()==2,"bounded repeated playback")
	art.free();second.free();fx.free();exhibit.free()
	if not failed:print("PASS: Cinderbole connected rig, two crack stages and independent ember layers")
	quit(1 if failed else 0)
