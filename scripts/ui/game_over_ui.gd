extends CanvasLayer

func show_game_over():
	layer = 5
	preload("res://scripts/ui/temple.gd").modal(self,get_parent(),false,_restart,_leave)

func _restart():
	get_tree().change_scene_to_file("res://scenes/mire.tscn")

func _leave():
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
