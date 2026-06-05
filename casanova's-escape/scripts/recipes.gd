extends Node

# Keys are the two item IDs sorted alphabetically, joined with "|"
const RECIPES: Dictionary = {
	"mushroom|spoon":             "mashed_mushroom",
	"candle|mashed_mushroom":     "mushroom_extract",
	"bowl|mushroom_extract":      "shrinking_potion",
}


func try_craft(id_a: String, id_b: String) -> String:
	var arr := [id_a, id_b]
	arr.sort()
	return RECIPES.get(arr[0] + "|" + arr[1], "")
