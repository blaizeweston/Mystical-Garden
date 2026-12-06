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
