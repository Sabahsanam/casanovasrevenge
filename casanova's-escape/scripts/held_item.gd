## HeldItem — manages the 3D item visible in the player's hand.
## Attach to a Node3D that is a child of Camera3D.
## Position/rotation of that node controls the "holding" pose.
extends Node3D

# Items that should emit light when held, and their light properties
const LIGHT_ITEMS := {
	"candle": {"energy": 1.2, "range": 8.0, "color": Color(1.0, 0.75, 0.35)},
}

var _current_item_id : String = ""
var _light           : OmniLight3D = null


func _ready() -> void:
	add_to_group("held_item")
	Inventory.inventory_changed.connect(_on_inventory_changed)
	call_deferred("_late_connect")


func _late_connect() -> void:
	var hotbar := get_tree().get_first_node_in_group("hotbar")
	if hotbar and hotbar.has_signal("selection_changed"):
		hotbar.selection_changed.connect(_on_slot_selected)
	_refresh(0)


func _on_slot_selected(index: int) -> void:
	_refresh(index)


func _on_inventory_changed(slot_idx: int) -> void:
	# Find current selected slot index from hotbar
	var hotbar := get_tree().get_first_node_in_group("hotbar")
	if hotbar == null:
		return
	var sel: int = hotbar.get("_selected") if hotbar.get("_selected") != null else 0
	if slot_idx == sel:
		_refresh(sel)


func _refresh(slot_idx: int) -> void:
	_clear()
	var data = Inventory.slots[slot_idx]
	if data == null:
		return

	var item_id: String = data["id"]
	_current_item_id = item_id

	var scene_path: String = Inventory.get_item_scene(item_id)
	if scene_path != "" and ResourceLoader.exists(scene_path):
		var packed := load(scene_path) as PackedScene
		if packed != null:
			var inst := packed.instantiate()
			_strip_non_visual(inst)
			add_child(inst)

	# Spawn light for light-emitting items
	if item_id in LIGHT_ITEMS:
		var props: Dictionary = LIGHT_ITEMS[item_id]
		_light = OmniLight3D.new()
		_light.light_energy    = props["energy"]
		_light.omni_range      = props["range"]
		_light.light_color     = props["color"]
		_light.shadow_enabled  = true
		add_child(_light)


func _clear() -> void:
	for child in get_children():
		child.free()
	_light = null
	_current_item_id = ""


func _strip_non_visual(node: Node) -> void:
	var to_free: Array[Node] = []
	for child in node.get_children():
		if child is PhysicsBody3D or child is CollisionShape3D or child is Light3D:
			to_free.append(child)
		else:
			_strip_non_visual(child)
	for n in to_free:
		n.free()
