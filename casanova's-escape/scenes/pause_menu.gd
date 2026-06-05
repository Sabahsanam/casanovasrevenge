extends CanvasLayer

func _ready() -> void:
	add_to_group("pause_menu")

func _get_controller():
	return get_tree().get_first_node_in_group("player_controller")

func open_pause_menu():
	print("Opening pause menu")
	visible = true
	get_tree().paused = true
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	var c = _get_controller()
	if c:
		c.release_mouse()
		c.set("can_move", false)

func close_pause_menu():
	visible = false
	get_tree().paused = false
	var c = _get_controller()
	if c:
		c.capture_mouse()
		c.set("can_move", true)

func _on_resume_button_pressed():
	close_pause_menu()

func _on_menu_button_pressed():
	var c = _get_controller()
	if c:
		c.release_mouse()
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _on_exit_button_pressed():
	get_tree().quit()
