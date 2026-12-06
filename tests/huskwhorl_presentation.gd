extends SceneTree
const Art=preload("res://huskwhorl_presentation.gd")
const Exhibit=preload("res://developer_arena/huskwhorl_exhibit.gd")
var failed:=false

func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	if not ok:failed=true;printerr("FAIL Huskwhorl art: ",what)
	else:print("PASS ",what)

func sampled(art:Node3D)->Array:
	return [art.seed.transform,art.shells[0].transform,art.shells[1].transform,art.starts.duplicate(),art.ends.duplicate()]

func run()->void:
	var a=Art.new();root.add_child(a)
	var b=Art.new();root.add_child(b)
	var triangles:=0
	for piece in [a.seed]+a.shells:
		for surface in piece.mesh.get_surface_count():
			var data:Array=piece.mesh.surface_get_arrays(surface)
			triangles+=data[Mesh.ARRAY_INDEX].size()/3 if not data[Mesh.ARRAY_INDEX].is_empty() else data[Mesh.ARRAY_VERTEX].size()/3
	check(triangles==3674 and a.shells.size()==2 and a.seed_material!=b.seed_material and a.shell_material!=b.shell_material,"exact three-piece imported geometry and private materials")
	check(a.seed_material.get_shader_parameter("source_albedo")!=null,"original texture sampled by seed shader")
	var rest:=sampled(a)
	a.hover(.72,Vector3(.2,0,.1),1.)
	check(sampled(a)!=rest and a.shells[0].transform!=a.shells[1].transform and a.seed.position.y>1.,"staggered flight orbit and independent tilt")
	for size in [.73,1.,1.5]:
		a.scale=Vector3.ONE*size
		a.ring(.9,size,.52,false,.2,1.4)
		var inner:=INF;var outer:=0.
		for piece in a.shells:
			for surface in piece.mesh.get_surface_count():
				for vertex:Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var actual:Vector3=piece.global_transform*vertex
					var r:=Vector2(actual.x,actual.z).length();inner=minf(inner,r);outer=maxf(outer,r)
		check(inner>=1.05 and outer<=1.92,"full extension stays within continuous damage band at scale %.2f (%.3f–%.3f)"%[size,inner,outer])
		check(a.starts.size()==2 and a.ends.size()==2 and a.starts[0].is_equal_approx(a.to_local(a.seed_sockets[0].global_position)) and a.ends[1].is_equal_approx(a.to_local(a.shell_sockets[1].global_position)),"teal strands connect actual moving sockets")
		check(a.strands.get_surface_count()==1,"one bounded strand mesh")
	var exhibit=Exhibit.new();root.add_child(exhibit)
	exhibit.seek("cycle",1.95);var dropping:=sampled(exhibit.rig)
	exhibit.seek("cycle",4.30)
	check(exhibit.rig.mode=="ring_recovery","ring is a distinct low spin")
	exhibit.seek("cycle",1.95)
	check(sampled(exhibit.rig)==dropping,"backward seek reconstructs landing and sockets")
	exhibit.configure_styles({"enabled":false},{})
	exhibit.seek("cycle",1.95)
	check(not exhibit.rig.tendrils.visible and exhibit.rig.strands.get_surface_count()==0 and a.tendrils.visible,"shader off local to exhibit")
	exhibit.configure_styles({},{});exhibit.seek("cycle",1.95)
	check(sampled(exhibit.rig)==dropping,"reset restores same presentation frame")
	for i in 30:exhibit.seek("cycle",float(i%6)*.9)
	check(exhibit.rig.strands.get_surface_count()==1 and exhibit.rig.find_children("*","MeshInstance3D",true,false).size()==4,"repeated seek retains four mesh instances")
	a.free();b.free();exhibit.free()
	if not failed:print("PASS: Huskwhorl private motion and true-band geometry")
	quit(1 if failed else 0)
