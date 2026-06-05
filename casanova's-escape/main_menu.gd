extends Control

func _on_button_pressed():
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_button_2_pressed():
	$OptionsPanel.visible = true

func _on_back_button_pressed():
	$OptionsPanel.visible = false

func _on_button_3_pressed():
	get_tree().quit()
	
func _on_check_box_toggled(button_pressed):
	if button_pressed:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
