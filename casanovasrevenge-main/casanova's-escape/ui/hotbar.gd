extends CanvasLayer

const SLOT_SIZE  := 72.0
const GAP        := 4
const BORDER     := 2

const C_BG          := Color(0.08, 0.08, 0.08, 0.85)
const C_EMPTY       := Color(0.28, 0.28, 0.28, 1.0)
const C_FILLED      := Color(0.55, 0.55, 0.55, 1.0)
const C_SELECTED    := Color(0.95, 0.74, 0.10, 1.0)
const C_PLACEHOLDER := Color(0.55, 0.32, 0.12, 1.0)

var _selected       : int = 0
var _panels         : Array[Panel]      = []
var _viewports      : Array[SubViewport] = []
var _preview_roots  : Array[Node3D]     = []
var _count_labels   : Array[Label]      = []

signal selection_changed(index: int)


func _ready() -> void:
	add_to_group("hotbar")
	_build_hotbar()
	Inventory.inventory_changed.connect(_on_slot_changed)
	Inventory.inventory_full.connect(_on_inventory_full)


func _build_hotbar() -> void:
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.anchor_top    = 1.0
	hbox.anchor_bottom = 1.0
	hbox.anchor_left   = 0.0
	hbox.anchor_right  = 1.0
	hbox.offset_top    = -(SLOT_SIZE + 15.0)
	hbox.offset_bottom = -10.0
	hbox.add_theme_constant_override("separation", GAP)
	add_child(hbox)

	for i in 9:
		_build_slot(hbox, i)

	_update_all_styles()


func _build_slot(parent: Control, idx: int) -> void:
	# --- Panel (the slot background) ---
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	parent.add_child(panel)
	_panels.append(panel)

	# --- 3-D preview via SubViewport ---
	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch      = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d              = true
	vp.size                      = Vector2i(int(SLOT_SIZE), int(SLOT_SIZE))
	vp.transparent_bg            = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vpc.add_child(vp)
	_viewports.append(vp)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 45.0, 0.0)
	light.light_energy     = 1.8
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.position        = Vector3(0.0, 0.15, 0.65)
	cam.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	vp.add_child(cam)

	var preview_root := Node3D.new()
	vp.add_child(preview_root)
	_preview_roots.append(preview_root)

	# --- Slot number label (top-left) ---
	var num_lbl := Label.new()
	num_lbl.text         = str(idx + 1)
	num_lbl.position     = Vector2(4.0, 2.0)
	num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	num_lbl.add_theme_font_size_override("font_size", 10)
	num_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6, 1.0))
	panel.add_child(num_lbl)

	# --- Stack count label (bottom-right) ---
	var count_lbl := Label.new()
	count_lbl.position     = Vector2(SLOT_SIZE - 24.0, SLOT_SIZE - 20.0)
	count_lbl.visible      = false
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_lbl.add_theme_font_size_override("font_size", 13)
	count_lbl.add_theme_color_override("font_color",        Color.WHITE)
	count_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	count_lbl.add_theme_constant_override("shadow_offset_x", 1)
	count_lbl.add_theme_constant_override("shadow_offset_y", 1)
	panel.add_child(count_lbl)
	_count_labels.append(count_lbl)


# ── Inventory signals ────────────────────────────────────────────────────────

func _on_slot_changed(slot_idx: int) -> void:
	_refresh_slot(slot_idx)


func _on_inventory_full() -> void:
	# TODO: show a brief toast notification in the HUD
	print("[Hotbar] Inventory is full!")


# ── Slot refresh ─────────────────────────────────────────────────────────────

func _refresh_slot(i: int) -> void:
	# Remove old preview nodes immediately
	for child in _preview_roots[i].get_children():
		child.free()

	var data = Inventory.slots[i]
	if data == null:
		_count_labels[i].visible = false
	else:
		var count: int = data["count"]
		_count_labels[i].text    = str(count)
		_count_labels[i].visible = count > 1
		_load_preview(i, data["id"])

	_update_slot_style(i)


func _load_preview(slot_idx: int, item_id: String) -> void:
	var scene_path: String = Inventory.get_item_scene(item_id)
	var root := _preview_roots[slot_idx]

	if scene_path != "" and ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			_strip_non_visual(inst)
			# Reset first-level children to origin so every item is centred
			for child in inst.get_children():
				if child is Node3D:
					child.position = Vector3.ZERO
			root.add_child(inst)
			return

	# Fallback: coloured placeholder box
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.28, 0.28, 0.28)
	mi.mesh  = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color   = C_PLACEHOLDER
	mi.material_override = mat
	root.add_child(mi)


# Remove physics and light nodes from an unattached scene instance.
func _strip_non_visual(node: Node) -> void:
	var to_free: Array[Node] = []
	for child in node.get_children():
		if child is PhysicsBody3D or child is CollisionShape3D or child is Light3D:
			to_free.append(child)
		else:
			_strip_non_visual(child)
	for n in to_free:
		n.free()


# ── Style helpers ─────────────────────────────────────────────────────────────

func _update_slot_style(i: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = C_BG
	style.set_corner_radius_all(4)
	if i == _selected:
		style.set_border_width_all(3)
		style.border_color = C_SELECTED
	elif Inventory.slots[i] != null:
		style.set_border_width_all(BORDER)
		style.border_color = C_FILLED
	else:
		style.set_border_width_all(BORDER)
		style.border_color = C_EMPTY
	_panels[i].add_theme_stylebox_override("panel", style)


func _update_all_styles() -> void:
	for i in 9:
		_update_slot_style(i)


# ── Input: scroll-wheel and 1–9 keys to change selected slot ─────────────────

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_selected = (_selected - 1 + 9) % 9
			_update_all_styles()
			selection_changed.emit(_selected)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_selected = (_selected + 1) % 9
			_update_all_styles()
			selection_changed.emit(_selected)
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: int = event.physical_keycode
		if kc >= KEY_1 and kc <= KEY_9:
			_selected = kc - KEY_1
			_update_all_styles()
			selection_changed.emit(_selected)
			get_viewport().set_input_as_handled()
