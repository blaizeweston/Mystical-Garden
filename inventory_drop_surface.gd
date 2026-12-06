extends Container
signal inventory_drop_requested(data: Dictionary)
var _inventory_panel: PanelContainer

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var room := (size - Vector2(48, 48)).max(Vector2.ONE)
	for child: Control in get_children():
		if not child.visible or child.top_level:
			continue
		# Keep authored control sizes and scale a dense panel only when it would clip.
		var natural_size := child.get_combined_minimum_size().max(Vector2.ONE)
		var zoom := minf(1.0, minf(room.x / natural_size.x, room.y / natural_size.y))
		var origin := ((size - natural_size * zoom) * 0.5).floor()
		fit_child_in_rect(child, Rect2(origin, natural_size))
		child.scale = Vector2.ONE * zoom

func bind_inventory_panel(panel: PanelContainer) -> void:
	_inventory_panel = panel

func _can_drop_data(_at: Vector2, data) -> bool:
	if not is_instance_valid(_inventory_panel) or not _inventory_panel.visible: return false
	if _inventory_panel.get_global_rect().has_point(get_global_mouse_position()): return false
	return data is Dictionary and data.get("type","")=="garden_item_stack" and data.get("source","") in ["carry","pouch","stash","shared"]

func _drop_data(_at: Vector2, data) -> void:
	inventory_drop_requested.emit({"source":str(data.source),"item":str(data.item),"quantity":int(data.quantity)})
