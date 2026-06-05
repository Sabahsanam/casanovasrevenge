extends CanvasLayer

const SLOT_SIZE     := Vector2(90.0, 90.0)
const CARD_SIZE     := Vector2(90.0, 90.0)
const C_OVERLAY     := Color(0.0,  0.0,  0.0,  0.60)
const C_PANEL       := Color(0.12, 0.10, 0.08, 0.97)
const C_SLOT_RESULT := Color(0.10, 0.16, 0.09, 1.0)
const C_BORDER      := Color(0.55, 0.50, 0.45, 1.0)

var _slot_a_idx:     int    = -1
var _slot_b_idx:     int    = -1
var _result_id:      String = ""

var _slot_a_panel:   Panel
var _slot_b_panel:   Panel
var _slot_a_label:   Label
var _slot_b_label:   Label
var _result_label:   Label
var _craft_btn:      Button
var _feedback_label: Label
var _inv_grid:       HFlowContainer
var _tween:          Tween


func _ready() -> void:
	add_to_group("crafting_screen")
	layer   = 15
	visible = false
	_build_ui()
	Inventory.inventory_changed.connect(_on_inventory_changed)


# ── Open / Close ──────────────────────────────────────────────────────────────

func open(controller) -> void:
	if controller:
		controller.set("can_move", false)
	_slot_a_idx = -1
	_slot_b_idx = -1
	_result_id  = ""
	visible     = true
	_refresh_slots()
	_rebuild_inventory()


func close(controller) -> void:
	visible = false
	if controller:
		controller.set("can_move", true)


# ── Feedback flash ────────────────────────────────────────────────────────────

func show_feedback(msg: String) -> void:
	_feedback_label.text       = msg
	_feedback_label.modulate.a = 1.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(1.5)
	_tween.tween_property(_feedback_label, "modulate:a", 0.0, 0.5)


# ── Build UI ──────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color        = C_OVERLAY
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(center)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = C_PANEL
	panel_style.set_corner_radius_all(10)
	panel_style.set_expand_margin_all(12.0)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(520.0, 400.0)
	box.add_theme_stylebox_override("panel", panel_style)
	center.add_child(box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	box.add_child(vbox)

	# Title
	var title := Label.new()
	title.text                 = "Crafting Table"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	vbox.add_child(title)

	# Hint
	var hint := Label.new()
	hint.text                 = "Drag items from your inventory into the slots."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate             = Color(0.75, 0.75, 0.75, 1.0)
	vbox.add_child(hint)

	# ── [A] + [B] = [Result] ──────────────────────────────────────────────────
	var craft_row := HBoxContainer.new()
	craft_row.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_row.add_theme_constant_override("separation", 12)
	vbox.add_child(craft_row)

	# Slot A — drop target
	_slot_a_panel = _make_craft_slot("a")
	_slot_a_label = _slot_a_panel.get_child(0)
	craft_row.add_child(_slot_a_panel)

	var plus_lbl := Label.new()
	plus_lbl.text                 = "+"
	plus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	plus_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	plus_lbl.add_theme_font_size_override("font_size", 28)
	plus_lbl.custom_minimum_size  = Vector2(32.0, SLOT_SIZE.y)
	plus_lbl.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	craft_row.add_child(plus_lbl)

	# Slot B — drop target
	_slot_b_panel = _make_craft_slot("b")
	_slot_b_label = _slot_b_panel.get_child(0)
	craft_row.add_child(_slot_b_panel)

	var eq_lbl := Label.new()
	eq_lbl.text                 = "="
	eq_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eq_lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	eq_lbl.add_theme_font_size_override("font_size", 28)
	eq_lbl.custom_minimum_size  = Vector2(32.0, SLOT_SIZE.y)
	eq_lbl.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	craft_row.add_child(eq_lbl)

	# Result slot — read-only display
	var result_slot := Panel.new()
	result_slot.custom_minimum_size = SLOT_SIZE
	result_slot.mouse_filter        = Control.MOUSE_FILTER_IGNORE
	var rs := StyleBoxFlat.new()
	rs.bg_color = C_SLOT_RESULT
	rs.set_border_width_all(2)
	rs.border_color = C_BORDER
	rs.set_corner_radius_all(6)
	result_slot.add_theme_stylebox_override("panel", rs)
	_result_label = Label.new()
	_result_label.text                 = "?"
	_result_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_label.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	_result_label.autowrap_mode        = TextServer.AUTOWRAP_WORD_SMART
	_result_label.add_theme_font_size_override("font_size", 12)
	_result_label.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	result_slot.add_child(_result_label)
	craft_row.add_child(result_slot)

	# Craft button
	_craft_btn          = Button.new()
	_craft_btn.text     = "Craft!"
	_craft_btn.disabled = true
	_craft_btn.pressed.connect(_on_craft_pressed)
	vbox.add_child(_craft_btn)

	# Separator label
	var sep_lbl := Label.new()
	sep_lbl.text                 = "── Your Inventory ──"
	sep_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sep_lbl.add_theme_font_size_override("font_size", 12)
	sep_lbl.modulate             = Color(0.65, 0.65, 0.65, 1.0)
	vbox.add_child(sep_lbl)

	# Inventory card grid
	_inv_grid = HFlowContainer.new()
	_inv_grid.custom_minimum_size = Vector2(490.0, 100.0)
	_inv_grid.add_theme_constant_override("h_separation", 8)
	_inv_grid.add_theme_constant_override("v_separation", 8)
	vbox.add_child(_inv_grid)

	# Feedback label
	_feedback_label = Label.new()
	_feedback_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_label.add_theme_font_size_override("font_size", 14)
	_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.6, 0.2, 1.0))
	_feedback_label.modulate.a = 0.0
	vbox.add_child(_feedback_label)

	# Close button
	var close_btn := Button.new()
	close_btn.text = "Close  [Tab]"
	close_btn.pressed.connect(_on_close_pressed)
	vbox.add_child(close_btn)


func _make_craft_slot(which: String) -> Panel:
	var panel := Panel.new()
	panel.set_script(load("res://ui/crafting_slot.gd"))
	panel.custom_minimum_size = SLOT_SIZE
	panel.set("which", which)

	var lbl := Label.new()
	lbl.text                 = "?"
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode        = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)

	return panel


# ── Drop receiver (called by crafting_slot.gd) ────────────────────────────────

func receive_drop(which: String, inv_index: int) -> void:
	# Reject if this slot already holds the same inventory index
	if which == "a" and _slot_a_idx == inv_index:
		return
	if which == "b" and _slot_b_idx == inv_index:
		return
	# Reject if both slots would have the same inv index
	if which == "a" and _slot_b_idx == inv_index:
		return
	if which == "b" and _slot_a_idx == inv_index:
		return

	if which == "a":
		_slot_a_idx = inv_index
	else:
		_slot_b_idx = inv_index

	_update_result()
	_refresh_slots()


# ── Slot state ────────────────────────────────────────────────────────────────

func _refresh_slots() -> void:
	if _slot_a_idx >= 0 and Inventory.slots[_slot_a_idx] != null:
		_slot_a_label.text = Inventory.get_item_name(Inventory.slots[_slot_a_idx]["id"])
	else:
		_slot_a_idx        = -1
		_slot_a_label.text = "?"

	if _slot_b_idx >= 0 and Inventory.slots[_slot_b_idx] != null:
		_slot_b_label.text = Inventory.get_item_name(Inventory.slots[_slot_b_idx]["id"])
	else:
		_slot_b_idx        = -1
		_slot_b_label.text = "?"

	if not _result_id.is_empty():
		_result_label.text  = Inventory.get_item_name(_result_id)
		_craft_btn.disabled = false
	else:
		_result_label.text  = "?"
		_craft_btn.disabled = true


func _update_result() -> void:
	if _slot_a_idx >= 0 and _slot_b_idx >= 0:
		var id_a: String = Inventory.slots[_slot_a_idx]["id"]
		var id_b: String = Inventory.slots[_slot_b_idx]["id"]
		_result_id = Recipes.try_craft(id_a, id_b)
	else:
		_result_id = ""


# ── Inventory card grid ───────────────────────────────────────────────────────

func _rebuild_inventory() -> void:
	for child in _inv_grid.get_children():
		child.queue_free()
	for i in Inventory.SLOT_COUNT:
		if Inventory.slots[i] != null:
			_inv_grid.add_child(_make_card(i))


func _make_card(slot_index: int) -> Panel:
	var panel := Panel.new()
	panel.set_script(load("res://ui/item_card.gd"))
	panel.custom_minimum_size = CARD_SIZE
	panel.set_meta("slot_index", slot_index)
	panel.set_meta("item_id",    Inventory.slots[slot_index]["id"])
	return panel


# ── Craft ─────────────────────────────────────────────────────────────────────

func _on_craft_pressed() -> void:
	if _result_id.is_empty():
		return
	var id_a: String = Inventory.slots[_slot_a_idx]["id"]
	var id_b: String = Inventory.slots[_slot_b_idx]["id"]
	var result: String = _result_id

	# Remove higher index first so the lower index stays valid
	# But skip removal for non-consumable items (e.g. spoon)
	# We must handle the case where both slots exist before removing either.
	var remove_a: bool = Inventory.is_consumable(id_a)
	var remove_b: bool = Inventory.is_consumable(id_b)

	# Remove in reverse slot order so indices don't shift
	var hi: int = max(_slot_a_idx, _slot_b_idx)
	var lo: int = min(_slot_a_idx, _slot_b_idx)
	var hi_id: String = Inventory.slots[hi]["id"]
	var lo_id: String = Inventory.slots[lo]["id"]

	if Inventory.is_consumable(hi_id):
		Inventory.remove_item(hi)
	if Inventory.is_consumable(lo_id):
		Inventory.remove_item(lo)

	Inventory.add_item(result)
	_slot_a_idx = -1
	_slot_b_idx = -1
	_result_id  = ""
	show_feedback("Created: " + Inventory.get_item_name(result) + "!")
	_refresh_slots()
	_rebuild_inventory()


# ── Signals ───────────────────────────────────────────────────────────────────

func _on_close_pressed() -> void:
	var interaction := get_tree().get_first_node_in_group("interaction")
	if interaction:
		interaction.close_crafting()


func _on_inventory_changed(_idx: int) -> void:
	if visible:
		_refresh_slots()
		_rebuild_inventory()
