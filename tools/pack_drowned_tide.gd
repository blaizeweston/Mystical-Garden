extends SceneTree
## Convert the Blender samples to self-contained, indexed Godot meshes.
## Run headless from the project root after export_drowned_tide.py.
const DEST := "res://assets/enemies/drowned_congregation/"

func _initialize() -> void:
	if DirAccess.make_dir_recursive_absolute(DEST) != OK:
		quit(1)
		return
	for name in ["congregation", "shore_brood"]:
		if not pack_body(name):
			printerr("Drowned mesh packing failed ", name)
			quit(1)
			return
	quit(0)

func pack_body(name: String) -> bool:
	var input := FileAccess.open("res://.godot/living_tide/" + name + ".bin", FileAccess.READ)
	if not input:
		return false
	var count := input.get_32()
	var indices := input.get_32()
	var samples := input.get_32()
	var width := input.get_32()
	var stride := input.get_32()
	var rows := input.get_32()
	var columns := input.get_32()
	var height := samples * stride
	if height > 4096 or width * stride < count or samples < 2:
		return false
	var times := input.get_buffer(samples * 4).to_int32_array()
	var triangles := input.get_buffer(indices * 4).to_int32_array()
	var uv := input.get_buffer(count * 8).to_vector2_array()
	var pigment := input.get_buffer(count * 4)
	var skin := Image.create_from_data(columns, rows, false, Image.FORMAT_RGBA8, input.get_buffer(columns * rows * 4))
	var positions := Image.create_from_data(width, height, false, Image.FORMAT_RGBAH, input.get_buffer(width * height * 8))
	var normals := Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, input.get_buffer(width * height * 4))
	if input.get_position() != input.get_length() or not skin or not positions or not normals:
		return false
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var address := PackedVector2Array()
	var normal := PackedVector3Array()
	var rest := times.find(58 if name == "congregation" else 750)
	var bounds := AABB()
	for i in count:
		var x := i % width
		@warning_ignore("integer_division")
		var y := i / width
		address.append(Vector2(x,y))
		for k in samples:
			var p := positions.get_pixel(x,y+k*stride)
			var position := Vector3(p.r,p.g,p.b)
			bounds = bounds.expand(position)
			if k == rest:
				vertices.append(position)
				var n := normals.get_pixel(x,y+k*stride)
				normal.append((Vector3(n.r,n.g,n.b)*2.0-Vector3.ONE).normalized())
		colors.append(Color8(pigment[i*4],pigment[i*4+1],pigment[i*4+2],pigment[i*4+3]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normal
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = address
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = bounds.grow(.05)
	mesh.set_meta("frames",times)
	mesh.set_meta("stride",stride)
	mesh.set_meta("positions",ImageTexture.create_from_image(positions))
	mesh.set_meta("normals",ImageTexture.create_from_image(normals))
	skin.generate_mipmaps()
	mesh.set_meta("pigment",ImageTexture.create_from_image(skin))
	print(name," ",count," vertices, ",indices/3.0," triangles, ",samples," poses, ",width,"x",height," ",bounds)
	return ResourceSaver.save(mesh, DEST+name+".res", ResourceSaver.FLAG_COMPRESS) == OK
