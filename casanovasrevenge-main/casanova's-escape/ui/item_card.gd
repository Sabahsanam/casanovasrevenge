extends Panel

const C_BG          := Color(0.22, 0.20, 0.18, 1.0)
const C_BORDER      := Color(0.55, 0.50, 0.45, 1.0)
const C_HOVER       := Color(0.80, 0.65, 0.20, 1.0)
const C_PLACEHOLDER := Color(0.55, 0.32, 0.12, 1.0)

var slot_index: int    = -1
var item_id:    String = ""


func _ready() -> void:
	if has_meta("slot_index"):
		slot_index = get_meta("slot_index")
	if has_meta("item_id"):
		item_id = get_meta("item_id")

	_apply_style(false)
	_build_preview()
	_build_labels()

	mouse_entered.connect(func(): _apply_style(true))
	mouse_exited.connect(func():  _apply_style(false))


# ── 3-D SubViewport preview ───────────────────────────────────────────────────

func _build_preview() -> void:
	var sz := custom_minimum_size
	if sz == Vector2.ZERO:
		sz = Vector2(90.0, 90.0)

	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch      = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vpc)

	var vp := SubViewport.new()
	vp.own_world_3d              = true
	vp.size                      = Vector2i(int(sz.x), int(sz.y))
	vp.transparent_bg            = true
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vpc.add_child(vp)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45.0, 45.0, 0.0)
	light.light_energy     = 1.8
	vp.add_child(light)

	var cam := Camera3D.new()
	cam.position         = Vector3(0.0, 0.15, 0.65)
	cam.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	vp.add_child(cam)

	var preview_root := Node3D.new()
	vp.add_child(preview_root)

	_load_preview(preview_root, item_id)


func _load_preview(root: Node3D, id: String) -> void:
	var scene_path: String = Inventory.get_item_scene(id)

	if scene_path != "" and ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			_strip_non_visual(inst)
			for child in inst.get_children():
				if child is Node3D:
					child.position = Vector3.ZERO
			root.add_child(inst)
			return

	# Fallback: brown placeholder box
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.28, 0.28, 0.28)
	mi.mesh  = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color     = C_PLACEHOLDER
	mi.material_override = mat
	root.add_child(mi)


func _strip_non_visual(node: Node) -> void:
	var to_free: Array[Node] = []
	for child in node.get_children():
		if child is PhysicsBody3D or child is CollisionShape3D or child is Light3D:
			to_free.append(child)
		else:
			_strip_non_visual(child)
	for n in to_free:
		n.free()


# ── Labels ────────────────────────────────────────────────────────────────────

func _build_labels() -> void:
	# Item name pinned to the bottom
	var lbl := Label.new()
	lbl.text = Inventory.get_item_name(item_id)
	lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	lbl.offset_top = -20.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment   = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode        = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color",        Color.WHITE)
	lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)

	# Stack count in the top-right corner
	var data: Dictionary = Inventory.slots[slot_index]
	if data != null and data["count"] > 1:
		var count_lbl := Label.new()
		count_lbl.text     = "x" + str(data["count"])
		count_lbl.position = Vector2(custom_minimum_size.x - 28.0, 4.0)
		count_lbl.add_theme_font_size_override("font_size", 11)
		count_lbl.add_theme_color_override("font_color",        Color.WHITE)
		count_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
		count_lbl.add_theme_constant_override("shadow_offset_x", 1)
		count_lbl.add_theme_constant_override("shadow_offset_y", 1)
		count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(count_lbl)


# ── Style ─────────────────────────────────────────────────────────────────────

func _apply_style(hovered: bool) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = C_BG
	style.set_corner_radius_all(6)
	style.set_border_width_all(2)
	style.border_color = C_HOVER if hovered else C_BORDER
	add_theme_stylebox_override("panel", style)


# ── Drag ──────────────────────────────────────────────────────────────────────

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := Label.new()
	preview.text = Inventory.get_item_name(item_id)
	preview.add_theme_font_size_override("font_size", 14)
	preview.add_theme_color_override("font_color", Color.WHITE)
	set_drag_preview(preview)
	return {"slot_index": slot_index, "item_id": item_id}
