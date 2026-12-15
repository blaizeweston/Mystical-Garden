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

# Artist-approved tip coordinates in the imported meshes. Test the geometry
# independently of the animation's pivot and yaw calculations.
func tips(piece:MeshInstance3D,i:int)->Array:
	var theta:float=[1.722196,1.799819][i]
	var mid:Vector3=[Vector3(-.186799,.327587,.000894),Vector3(.253223,-.308202,.000213)][i]
	var axis:=Basis(Vector3.BACK,-theta)
	return [piece.global_transform*(axis*(mid+Vector3.UP*.963)),piece.global_transform*(axis*(mid-Vector3.UP*.963))]

func flight(art:Node3D)->void:
	var initial:=Vector3.ZERO
	var upright:=true
	for j in 25:
		art.hover(j/30.,Vector3.ZERO,.73)
		for i in 2:
			var pair:=tips(art.shells[i],i)
			var mid:Vector3=(pair[0]+pair[1])*.5
			var blade:Vector3=pair[0]-pair[1]
			upright=upright and absf(blade.normalized().y)>.90 and absf(mid.y-art.seed.global_position.y)<.001
			if i==0 and j==0:initial=mid
			if i==0 and j==12:upright=upright and initial.distance_to(mid)>.49
	check(upright,"upright tip pairs travel around a vertical axis at seed height")
	check(art.strands.surface_get_array_len(0)==110 and art.strands.surface_get_array_index_len(0)==600,"shared strand rings stream 110 positions for 200 faces")

func sweep(art:Node3D,size:float)->void:
	var outward:=true
	var previous:=Vector3.ZERO
	for j in 22:
		var age:float=j*.02
		var warning:=j==0
		var cue:={"mode":"husk_ring" if warning else "husk_ring_recover","remaining":0.,"elapsed":age,"total":.85 if warning else 1.4,"husk_heading":.52}
		art.live_pose(4.+age,Vector3.ZERO,size,warning,true,cue,.02,false)
		for i in 2:
			var shell:MeshInstance3D=art.shells[i]
			var pair:=tips(shell,i)
			var mid:Vector3=(pair[0]+pair[1])*.5
			var outward_axis:=Vector2(mid.x,mid.z).normalized()
			var inside:Vector3=shell.global_basis*(Vector3.LEFT.rotated(Vector3.BACK,-[1.722196,1.799819][i])*(1. if i==0 else -1.))
			outward=outward and Vector2(inside.x,inside.z).normalized().dot(outward_axis)>.98
			if i==0:
				if j==0:previous=mid
				if j==6:outward=outward and previous.distance_to(mid)>1.7
	check(outward,"live tell rolls both cutting edges out before the accepted spin at %.2f"%size)

func lift_clearance(art:Node3D,size:float)->void:
	var pieces:=[art.seed,art.shells[0],art.shells[1]]
	var geometry:=[]
	for piece in pieces:geometry.append(piece.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	var lowest:=INF
	for j in 51:
		art.live_pose(7.2+j/60.,Vector3.ZERO,size,false,false,{},1./60.,false)
		for i in pieces.size():
			var pose:Transform3D=pieces[i].global_transform
			for v:Vector3 in geometry[i]:lowest=minf(lowest,(pose*v).y)
	check(lowest>=0.,"seed and both blades clear the floor through return to flight at %.2f"%size)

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
	check(sampled(a)!=rest and a.shells[0].transform!=a.shells[1].transform and a.seed.position.y>1.,"vertical flight orbit and independent tilt")
	a.scale=Vector3.ONE*.73
	flight(a)
	for size in [.73,1.,1.5]:
		a.scale=Vector3.ONE*size
		sweep(a,size)
		a.ring(.9,size,.52,false,.2,1.4)
		var inner:=INF;var outer:=0.
		for piece in a.shells:
			for surface in piece.mesh.get_surface_count():
				for vertex:Vector3 in piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
					var actual:Vector3=piece.global_transform*vertex
					var r:=Vector2(actual.x,actual.z).length();inner=minf(inner,r);outer=maxf(outer,r)
		check(inner>=1.05 and inner<1.1 and outer>1.87 and outer<=1.91,"full extension stays within continuous damage band at scale %.2f (%.3f–%.3f)"%[size,inner,outer])
		check(a.starts.size()==2 and a.ends.size()==2 and a.starts[0].is_equal_approx(a.to_local(a.seed_sockets[0].global_position)) and a.ends[1].is_equal_approx(a.to_local(a.shell_sockets[1].global_position)),"teal strands connect actual moving sockets")
		check(a.strands.get_surface_count()==1,"one bounded strand mesh")
		lift_clearance(a,size)
	var exhibit=Exhibit.new();root.add_child(exhibit)
	exhibit.seek("cycle",1.95);var dropping:=sampled(exhibit.rig)
	exhibit.seek("cycle",4.30)
	var spinning:=sampled(exhibit.rig)
	check(exhibit.rig.mode=="ring_recovery","ring is a distinct low spin")
	exhibit.seek("cycle",1.95)
	check(sampled(exhibit.rig)==dropping,"backward seek reconstructs landing and sockets")
	exhibit.configure_styles({"enabled":false},{})
	exhibit.seek("cycle",1.95)
	check(not exhibit.rig.tendrils.visible and exhibit.rig.strands.get_surface_count()==0 and a.tendrils.visible,"shader off local to exhibit")
	exhibit.configure_styles({},{});exhibit.seek("cycle",1.95)
	check(sampled(exhibit.rig)==dropping,"reset restores same presentation frame")
	exhibit.seek("cycle",4.30)
	check(sampled(exhibit.rig)==spinning,"outward spin also scrubs deterministically")
	for i in 30:exhibit.seek("cycle",float(i%6)*.9)
	check(exhibit.rig.strands.get_surface_count()==1 and exhibit.rig.find_children("*","MeshInstance3D",true,false).size()==4,"repeated seek retains four mesh instances")
	a.free();b.free();exhibit.free()
	if not failed:print("PASS: Huskwhorl private motion and true-band geometry")
	quit(1 if failed else 0)
