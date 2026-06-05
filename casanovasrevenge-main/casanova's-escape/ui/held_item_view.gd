## HeldItemView — shows the currently selected inventory item as if held in hand.
## Attach to a CanvasLayer node. Sits in the bottom-right of the screen.
extends CanvasLayer

const C_PLACEHOLDER := Color(0.55, 0.32, 0.12, 1.0)

# Viewport size — wide enough to frame the item off-center (simulates holding)
const VP_W := 280
const VP_H := 220

var _viewport     : SubViewport
var _preview_root : Node3D
var _current_slot : int = 0


func _ready() -> void:
	layer = 9   # just below hotbar (10)
	_build_view()
	_connect_signals()


func _connect_signals() -> void:
	Inventory.inventory_changed.connect(_on_inventory_changed)
	# Find hotbar via group or wait one frame
	call_deferred("_late_connect")


func _late_connect() -> void:
	var hotbar := get_tree().get_first_node_in_group("hotbar")
	if hotbar and hotbar.has_signal("selection_changed"):
		hotbar.selection_changed.connect(_on_slot_selected)
	_refresh()


func _on_slot_selected(index: int) -> void:
	_current_slot = index
	_refresh()


func _on_inventory_changed(slot_idx: int) -> void:
	if slot_idx == _current_slot:
		_refresh()


func _refresh() -> void:
	for child in _preview_root.get_children():
		child.free()

	var data = Inventory.slots[_current_slot]
	if data == null:
		return

	var scene_path: String = Inventory.get_item_scene(data["id"])
	if scene_path != "" and ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			_strip_non_visual(inst)
			_preview_root.add_child(inst)
			return

	# Fallback placeholder box
	var mi  := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.35, 0.35, 0.35)
	mi.mesh  = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color     = C_PLACEHOLDER
	mi.material_override = mat
	_preview_root.add_child(mi)


func _build_view() -> void:
	# Anchor the container to the bottom-right
	var vpc := SubViewportContainer.new()
	vpc.stretch              = true
	vpc.mouse_filter         = Control.MOUSE_FILTER_IGNORE
	vpc.anchor_left          = 1.0
	vpc.anchor_right         = 1.0
	vpc.anchor_top           = 1.0
	vpc.anchor_bottom        = 1.0
	vpc.offset_left          = -float(VP_W) - 10.0
	vpc.offset_right         = -10.0
	vpc.offset_top           = -float(VP_H) - 90.0   # above the hotbar
	vpc.offset_bottom        = -90.0
	add_child(vpc)

	_viewport = SubViewport.new()
	_viewport.own_world_3d              = true
	_viewport.size                      = Vector2i(VP_W, VP_H)
	_viewport.transparent_bg            = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	vpc.add_child(_viewport)

	# Soft fill light from above-front
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	fill.light_energy     = 1.6
	_viewport.add_child(fill)

	# Subtle rim light from behind-left
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(20.0, -150.0, 0.0)
	rim.light_energy     = 0.4
	_viewport.add_child(rim)

	# Camera — slightly above and back, looking at the item
	var cam := Camera3D.new()
	cam.position         = Vector3(0.0, 0.2, 1.1)
	cam.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
	_viewport.add_child(cam)

	# Preview root — offset right and down to mimic a held position
	_preview_root = Node3D.new()
	_preview_root.position         = Vector3(0.32, -0.28, 0.0)
	_preview_root.rotation_degrees = Vector3(10.0, -30.0, -8.0)
	_preview_root.scale            = Vector3(1.4, 1.4, 1.4)
	_viewport.add_child(_preview_root)


func _strip_non_visual(node: Node) -> void:
	var to_free: Array[Node] = []
	for child in node.get_children():
		if child is PhysicsBody3D or child is CollisionShape3D or child is Light3D:
			to_free.append(child)
		else:
			_strip_non_visual(child)
	for n in to_free:
		n.free()
