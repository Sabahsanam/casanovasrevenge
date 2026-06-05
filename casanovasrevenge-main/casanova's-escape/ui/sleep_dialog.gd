## SleepDialog — shown when the player interacts with the bed.
## Attach to a CanvasLayer node. Registered in group "sleep_dialog".
extends CanvasLayer

var _fade_rect:  ColorRect
var _panel:      Panel
var _is_fading:  bool = false


func _ready() -> void:
	layer = 20
	add_to_group("sleep_dialog")
	_build_ui()
	hide()


func open() -> void:
	show()
	_panel.show()
	_fade_rect.modulate.a = 0.0
	_is_fading = false
	var c := _get_controller()
	if c:
		c.release_mouse()
		c.set("can_move", false)


func close() -> void:
	_is_fading = false
	hide()
	var c := _get_controller()
	if c:
		c.capture_mouse()
		c.set("can_move", true)


func _on_sleep_pressed() -> void:
	if _is_fading:
		return
	_is_fading = true
	_panel.hide()
	_fade_rect.show()
	_fade_rect.modulate.a = 0.0

	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 1.0)
	tw.tween_callback(_change_time)
	tw.tween_interval(0.5)
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 1.5)
	tw.tween_callback(close)


func _on_cancel_pressed() -> void:
	close()


func _change_time() -> void:
	var cycle: Node = get_tree().get_first_node_in_group("day_night_cycle")
	if cycle == null:
		return
	var t: float = cycle.get_time_of_day()
	# Day → jump to deep night; any other time → jump to noon
	if t >= 0.3 and t < 0.7:
		cycle.jump_to_time(0.85)
	else:
		cycle.jump_to_time(0.5)


func _get_controller() -> Node:
	return get_tree().get_first_node_in_group("player_controller")


func _build_ui() -> void:
	# Full-screen black overlay (behind the panel)
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color.BLACK
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	# Centered dialog panel
	_panel = Panel.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.offset_left   = -165.0
	_panel.offset_top    =  -90.0
	_panel.offset_right  =  165.0
	_panel.offset_bottom =   90.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.13, 0.94)
	style.set_corner_radius_all(10)
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)

	# Margin container for padding
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left",   24)
	margin.add_theme_constant_override("margin_right",  24)
	margin.add_theme_constant_override("margin_top",    24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)

	# Prompt label
	var lbl := Label.new()
	lbl.text = "You feel tired.\nSleep until the next period?"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(lbl)

	# Button row
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 16)
	vbox.add_child(hbox)

	var sleep_btn := Button.new()
	sleep_btn.text = "Sleep"
	sleep_btn.custom_minimum_size = Vector2(110, 38)
	sleep_btn.pressed.connect(_on_sleep_pressed)
	hbox.add_child(sleep_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "Stay Awake"
	cancel_btn.custom_minimum_size = Vector2(110, 38)
	cancel_btn.pressed.connect(_on_cancel_pressed)
	hbox.add_child(cancel_btn)
