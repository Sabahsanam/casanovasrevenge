extends Node

const SLOT_COUNT := 9

const ITEM_DATA: Dictionary = {
	"mushroom":         {"name": "Mushroom",         "scene": "res://scenes/mushroom.tscn",  "max_stack": 5, "consumable": true},
	"spoon":            {"name": "Spoon",             "scene": "res://scenes/spoon.tscn",   "max_stack": 1, "consumable": false},
	"bowl":             {"name": "Bowl",              "scene": "res://scenes/bowl.tscn",    "max_stack": 1, "consumable": true},
	"candle":           {"name": "Candle",            "scene": "res://scenes/candle.tscn",  "max_stack": 3, "consumable": false},
	"mashed_mushroom":  {"name": "Mashed Mushroom",   "scene": "res://scenes/crushed_mushroom.tscn", "max_stack": 3, "consumable": true},
	"mushroom_extract": {"name": "Mushroom Extract",  "scene": "res://scenes/mushroom_extract.tscn",                          "max_stack": 3, "consumable": true},
	"shrinking_potion": {"name": "Shrinking Potion",  "scene": "res://scenes/mushroom_potion.tscn",                          "max_stack": 3, "consumable": true,  "use_result": "bowl"},
}

signal inventory_changed(slot_index: int)
signal inventory_full

# Each element: { "id": String, "count": int }  or  null
var slots: Array = []

func _ready() -> void:
	slots.resize(SLOT_COUNT)
	for i in SLOT_COUNT:
		slots[i] = null


func add_item(id: String) -> bool:
	# Try to stack onto an existing slot
	for i in SLOT_COUNT:
		if slots[i] != null and slots[i]["id"] == id:
			var max_s: int = ITEM_DATA.get(id, {}).get("max_stack", 99)
			if slots[i]["count"] < max_s:
				slots[i]["count"] += 1
				inventory_changed.emit(i)
				return true

	# Find an empty slot
	for i in SLOT_COUNT:
		if slots[i] == null:
			slots[i] = {"id": id, "count": 1}
			inventory_changed.emit(i)
			return true

	inventory_full.emit()
	return false


func remove_item(slot_index: int, count: int = 1) -> void:
	if slots[slot_index] == null:
		return
	slots[slot_index]["count"] -= count
	if slots[slot_index]["count"] <= 0:
		slots[slot_index] = null
	inventory_changed.emit(slot_index)


func is_full() -> bool:
	for s in slots:
		if s == null:
			return false
	return true


func get_item_name(id: String) -> String:
	return ITEM_DATA.get(id, {}).get("name", id)


func get_item_scene(id: String) -> String:
	return ITEM_DATA.get(id, {}).get("scene", "")


func find_slot_by_id(id: String) -> int:
	for i in SLOT_COUNT:
		if slots[i] != null and slots[i]["id"] == id:
			return i
	return -1


func is_consumable(id: String) -> bool:
	return ITEM_DATA.get(id, {}).get("consumable", true)


## Returns the item id left behind when this item is used, or "" if nothing.
func get_use_result(id: String) -> String:
	return ITEM_DATA.get(id, {}).get("use_result", "")
