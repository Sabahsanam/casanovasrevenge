extends Panel

## "a" or "b" — which crafting input slot this is
var which: String = "a"

const C_HOVER := Color(0.35, 0.55, 0.25, 1.0)
const C_IDLE  := Color(0.18, 0.16, 0.14, 1.0)
const C_BORDER := Color(0.55, 0.50, 0.45, 1.0)


func _can_drop_data(_pos: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("slot_index") and data.has("item_id")


func _drop_data(_pos: Vector2, data: Variant) -> void:
	var screen = get_tree().get_first_node_in_group("crafting_screen")
	if screen:
		screen.receive_drop(which, data["slot_index"])


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		_set_highlight(true)
	elif what == NOTIFICATION_DRAG_END:
		_set_highlight(false)


func _set_highlight(on: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = C_HOVER if on else C_IDLE
	style.set_border_width_all(2)
	style.border_color = C_BORDER
	style.set_corner_radius_all(6)
	add_theme_stylebox_override("panel", style)
