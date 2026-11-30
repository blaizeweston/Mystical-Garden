extends RefCounted
## Shape only the terminal rings of the existing Heart limb. Coordinates, atlas UVs,
## reveal data and all offshoots originate with the usual root builder.
static func fit(root_mesh: ArrayMesh, plan: Dictionary, exposed: bool, joint_scale: float = 1.0, under_fold: bool = false) -> ArrayMesh:
	var path: Array = plan.main
	var arrays := root_mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	var original := points.duplicate()
	var distance := 0.0
	var stride := 16 # Fifteen sides plus the original longitudinal UV seam.
	var first := path.size()
	for i in range(path.size()-1, 0, -1):
		var mix_in := 1.0 - smoothstep(0.10, 0.83, distance)
		if mix_in <= 0.0:break
		first = i
		var centre: Vector3 = path[i]
		var heading: Vector3 = (path[mini(i+1,path.size()-1)]-Vector3(path[i-1])).normalized()
		var side := heading.cross(Vector3.UP).normalized()
		if side.is_zero_approx():return root_mesh
		var up := side.cross(heading).normalized()
		var fan := 1.0-smoothstep(0.04, 0.62, distance)
		var horizontal := lerpf(0.092, 0.140, fan)
		var vertical := lerpf(0.059, 0.056, fan)
		var lift := 0.012*fan if exposed else 0.0
		if exposed or under_fold:
			var tuck := 1.0-smoothstep(.0,.27,distance)
			centre+=heading*joint_scale*(.18*tuck if under_fold else .11*(1.0-smoothstep(.0,.24,distance)))
			if under_fold:
				centre.y-=.13*joint_scale*tuck
				horizontal*=1.-.26*tuck
				vertical*=1.-.15*tuck
		for j in stride:
			var id := i*stride+j
			var angle := TAU*float(j%15)/15.0
			var ridges := 1.0+0.075*cos(angle*3.0+0.36)+0.045*cos(angle*5.0-0.32)
			var target := centre+(Vector3.UP*lift+side*(cos(angle)*horizontal*ridges)+up*(sin(angle)*vertical*ridges))*joint_scale
			points[id]=original[id].lerp(target,mix_in)
		distance+=centre.distance_to(path[i-1])/joint_scale
	for i in range(first,path.size()):
		for j in stride:
			var id:=i*stride+j
			var across:=points[i*stride+(j+1)%15]-points[i*stride+(j+14)%15]
			var along:=points[mini(i+1,path.size()-1)*stride+j]-points[(i-1)*stride+j]
			var normal:=across.cross(along).normalized()
			if normals[id].dot(normal)<0.0:normal=-normal
			normals[id]=normal
			var tangent:=across.slide(normal).normalized()
			tangents[id*4]=tangent.x;tangents[id*4+1]=tangent.y;tangents[id*4+2]=tangent.z
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TANGENT]=tangents
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result
