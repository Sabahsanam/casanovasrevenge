extends Node

const PICKUP_RANGE := 5.0

# Shrink effect constants
const NORMAL_HEAD_Y    := 2.7
const SHRUNK_HEAD_Y    := 0.3
const NORMAL_MESH_SCALE := Vector3(1.0, 1.5, 1.0)
const SHRUNK_MESH_SCALE := Vector3(0.1, 0.15, 0.1)
const SHRINK_TWEEN_TIME := 1

var _camera:     Camera3D
var _controller: CharacterBody3D
var _is_shrunk:      bool  = false
var _shrink_timer:   float = -1.0


func _ready() -> void:
	add_to_group("interaction")
	_controller = get_parent() as CharacterBody3D
	_camera     = _controller.get_node("Head/Camera3D")


func _process(delta: float) -> void:
	if _shrink_timer > 0.0:
		_shrink_timer -= delta
		if _shrink_timer <= 0.0:
			_restore_size()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	match event.physical_keycode:
		KEY_TAB:
			_toggle_crafting()
			get_viewport().set_input_as_handled()
		KEY_E:
			var cs := get_tree().get_first_node_in_group("crafting_screen")
			if cs == null or not cs.visible:
				_try_interact()
				get_viewport().set_input_as_handled()
		KEY_F:
			var cs2 := get_tree().get_first_node_in_group("crafting_screen")
			if cs2 == null or not cs2.visible:
				_try_use_item()
				get_viewport().set_input_as_handled()
		KEY_ESCAPE:
			var cs2 := get_tree().get_first_node_in_group("crafting_screen")
			if cs2 and cs2.visible:
				close_crafting()
				get_viewport().set_input_as_handled()


func _toggle_crafting() -> void:
	var cs := get_tree().get_first_node_in_group("crafting_screen")
	if cs == null:
		return
	# Don't open crafting while the pause menu is up
	var pm := get_tree().get_first_node_in_group("pause_menu")
	if pm and pm.visible:
		return
	if cs.visible:
		close_crafting()
	else:
		cs.open(_controller)
		_controller.release_mouse()
		var ch := get_tree().get_first_node_in_group("crosshair")
		if ch:
			ch.visible = false


func close_crafting() -> void:
	var cs := get_tree().get_first_node_in_group("crafting_screen")
	if cs:
		cs.close(_controller)
	_controller.capture_mouse()
	var ch := get_tree().get_first_node_in_group("crosshair")
	if ch:
		ch.visible = true


func _try_interact() -> void:
	if _camera == null:
		return

	var vp_size    := get_viewport().get_visible_rect().size
	var ray_origin := _camera.project_ray_origin(vp_size / 2.0)
	var ray_end    := ray_origin + _camera.project_ray_normal(vp_size / 2.0) * PICKUP_RANGE

	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end)
	query.exclude = [_controller]

	var result := _camera.get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return

	# Bed interaction takes priority
	var bed_root := _find_root_with_child(result["collider"], "Bed")
	if bed_root != null:
		_open_sleep_dialog()
		return

	# Otherwise try to pick up a collectible item
	var item_root := _find_root_with_child(result["collider"], "Item")
	if item_root == null:
		return

	var item_comp := item_root.get_node("Item") as Item
	if item_comp == null or item_comp.item_id.is_empty():
		return

	if Inventory.add_item(item_comp.item_id):
		item_root.queue_free()


func _find_root_with_child(node: Node, child_name: String) -> Node:
	var current: Node = node
	var depth := 0
	while current != null and depth < 6:
		if current.has_node(child_name):
			return current
		current = current.get_parent()
		depth += 1
	return null


func _open_sleep_dialog() -> void:
	var sd := get_tree().get_first_node_in_group("sleep_dialog")
	if sd:
		sd.open()


func _try_use_item() -> void:
	var hotbar := get_tree().get_first_node_in_group("hotbar")
	if hotbar == null:
		return
	var sel: int = hotbar.get("_selected")
	if sel < 0 or sel >= Inventory.SLOT_COUNT:
		return
	var data = Inventory.slots[sel]
	if data == null:
		return

	var item_id: String = data["id"]
	if not Inventory.is_consumable(item_id):
		return

	var use_result: String = Inventory.get_use_result(item_id)
	Inventory.remove_item(sel, 1)
	if not use_result.is_empty():
		Inventory.add_item(use_result)

	if item_id == "shrinking_potion":
		_apply_shrink()


func _get_shrink_duration() -> float:
	var cycle := get_tree().get_first_node_in_group("day_night_cycle")
	if cycle:
		# 2 in-game hours = day_duration / 12
		return float(cycle.day_duration_seconds) / 12.0
	return 30.0  # fallback: 30 real seconds


func _apply_shrink() -> void:
	# Refresh duration if already shrunk
	_shrink_timer = _get_shrink_duration()
	if _is_shrunk:
		return
	_is_shrunk = true

	# Remove layer 2 from mask so the player passes through doors
	_controller.collision_mask = 1

	var head: Node3D = _controller.get_node_or_null("Head")
	var mesh: Node3D = _controller.get_node_or_null("Mesh")
	var tw := create_tween().set_parallel(true)
	if head:
		tw.tween_property(head, "position:y", SHRUNK_HEAD_Y, SHRINK_TWEEN_TIME)
	if mesh:
		tw.tween_property(mesh, "scale", SHRUNK_MESH_SCALE, SHRINK_TWEEN_TIME)


func _restore_size() -> void:
	_is_shrunk    = false
	_shrink_timer = -1.0

	# Restore door collision
	_controller.collision_mask = 3

	var head: Node3D = _controller.get_node_or_null("Head")
	var mesh: Node3D = _controller.get_node_or_null("Mesh")
	var tw := create_tween().set_parallel(true)
	if head:
		tw.tween_property(head, "position:y", NORMAL_HEAD_Y, SHRINK_TWEEN_TIME)
	if mesh:
		tw.tween_property(mesh, "scale", NORMAL_MESH_SCALE, SHRINK_TWEEN_TIME)
