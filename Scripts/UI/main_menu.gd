extends Node2D

## The play button continues the run, and only a new player sees the tutorial.

const TUTORIAL_SCENE := "res://Scene/level_tutorial.tscn"
const RUN_SCENE := "res://Scene/level_run.tscn"


func _ready() -> void:
	pass


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(RUN_SCENE if GameManager.tutorial_done else TUTORIAL_SCENE)


func _on_options_pressed() -> void:
	#get_tree().change_scene_to_file("res://Scenes/UI/Options.tscn")
	pass

func _on_quit_pressed() -> void:
	#get_tree().quit()
	pass