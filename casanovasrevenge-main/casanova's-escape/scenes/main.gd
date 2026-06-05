extends Node3D

func _ready():
	$PauseMenu.visible = false

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		# Only handle ESC for pause if the crafting screen and sleep dialog are not open
		var cs = get_tree().get_first_node_in_group("crafting_screen")
		if cs and cs.visible:
			return
		var sd = get_tree().get_first_node_in_group("sleep_dialog")
		if sd and sd.visible:
			return
		if $PauseMenu.visible:
			$PauseMenu.close_pause_menu()
		else:
			$PauseMenu.open_pause_menu()
		get_viewport().set_input_as_handled()


func _on_resume_button_pressed() -> void:
	print("Resume button pressed")
	$PauseMenu.close_pause_menu()


func _on_menu_button_pressed() -> void:
	print("Menu button pressed")
	$PauseMenu._on_menu_button_pressed()


func _on_exit_button_pressed() -> void:
	print("Exit button pressed")
	get_tree().quit()
