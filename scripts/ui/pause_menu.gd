extends CanvasLayer

func _ready():
	layer = 5
	get_tree().paused = true
	preload("res://scripts/ui/temple.gd").modal(self,get_parent(),true,_resume,_leave)

func _input(event):
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_resume()

func _resume():
	get_tree().paused = false
	queue_free()

func _leave():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
