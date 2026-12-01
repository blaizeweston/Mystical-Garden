extends RefCounted
## Upload the logical axial labels as a compact, unfiltered lookup texture.

const Catalog = preload("res://assets/terrain_m02/terrain_catalog.gd")
const NO_CELL := 255

static func bake(cells: Dictionary) -> Dictionary:
	assert(not cells.is_empty())
	var first: Vector2i = cells.keys()[0]
	var origin := first
	var end := first
	for cell: Vector2i in cells:
		origin = origin.min(cell)
		end = end.max(cell)
	var size := end - origin + Vector2i.ONE
	var labels := PackedByteArray()
	labels.resize(size.x * size.y)
	labels.fill(NO_CELL)
	for cell: Vector2i in cells:
		var offset := cell - origin
		var label := Catalog.IDS.find(cells[cell])
		assert(label != -1)
		labels[offset.y * size.x + offset.x] = label
	return {"origin": origin, "size": size, "labels": labels}

static func material(field: Dictionary, spacing: float, seed_value: int, catalog: Catalog) -> ShaderMaterial:
	var image := Image.create_from_data(field.size.x, field.size.y, false, Image.FORMAT_R8, field.labels)
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://assets/terrain_m02/terrain_natural.gdshader")
	ground.set_shader_parameter("cell_labels", ImageTexture.create_from_image(image))
	ground.set_shader_parameter("label_origin", field.origin)
	ground.set_shader_parameter("center_spacing", spacing)
	# The integer seed offsets cosmetic detail, independently of the generator.
	ground.set_shader_parameter("seed_offset", Vector2(seed_value & 1023, (seed_value >> 10) & 1023) * 0.618)
	ground.set_shader_parameter("leafy_ground", preload("res://assets/garden/field/leafy_grass.jpg"))
	ground.set_shader_parameter("forest_ground", preload("res://assets/garden/field/forest_soil.jpg"))
	ground.set_shader_parameter("tile_A", preload("res://assets/terrain_m02/revised/ground/A.png"))
	ground.set_shader_parameter("mean_A", Color(0.10811244, 0.09713022, 0.00842899).linear_to_srgb())
	ground.set_shader_parameter("tile_B", preload("res://assets/terrain_m02/revised/ground/B.png"))
	ground.set_shader_parameter("mean_B", Color(0.16785443, 0.08787581, 0.02160148).linear_to_srgb())
	ground.set_shader_parameter("tile_C", preload("res://assets/terrain_m02/revised/ground/C.png"))
	ground.set_shader_parameter("mean_C", Color(0.12991560, 0.04067643, 0.01046372).linear_to_srgb())
	ground.set_shader_parameter("tile_D", preload("res://assets/terrain_m02/revised/ground/D.png"))
	ground.set_shader_parameter("mean_D", Color(0.06546393, 0.03339319, 0.00997365).linear_to_srgb())
	ground.set_shader_parameter("tile_E", preload("res://assets/terrain_m02/revised/ground/E.png"))
	ground.set_shader_parameter("mean_E", Color(0.12780534, 0.06473164, 0.01834593).linear_to_srgb())
	ground.set_shader_parameter("tile_F", preload("res://assets/terrain_m02/revised/ground/F.png"))
	ground.set_shader_parameter("mean_F", Color(0.08803318, 0.05333188, 0.00854387).linear_to_srgb())
	ground.set_shader_parameter("tile_G", preload("res://assets/terrain_m02/revised/ground/G.png"))
	ground.set_shader_parameter("mean_G", Color(0.11542268, 0.06414533, 0.01935109).linear_to_srgb())
	ground.set_shader_parameter("tile_H", preload("res://assets/terrain_m02/revised/ground/H.png"))
	ground.set_shader_parameter("mean_H", Color(0.11388033, 0.07457195, 0.01179886).linear_to_srgb())
	for id in Catalog.IDS:
		var terrain := catalog.definition(id)
		ground.set_shader_parameter(str(id) + "_color", terrain.color)
		ground.set_shader_parameter(str(id) + "_shade", terrain.shade)
	return ground
