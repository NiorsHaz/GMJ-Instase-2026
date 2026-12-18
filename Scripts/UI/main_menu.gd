extends Node2D

## The play button continues the run, and only a new player sees the tutorial.

const TUTORIAL_SCENE := "res://Scene/level_tutorial.tscn"
const RUN_SCENE := "res://Scene/level_run.tscn"
const LEXICON_SCENE := "res://Scenes/UI/lexicon.tscn"
const CHARACTER_SELECT := "res://Scripts/UI/player_list.tscn"


func _ready() -> void:
	var btn := Button.new()
	btn.text = "Lexicon"
	btn.position = Vector2(20, 20)
	btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(LEXICON_SCENE)
	)
	add_child(btn)


func _on_start_pressed() -> void:
	#get_tree().change_scene_to_file(RUN_SCENE if GameManager.tutorial_done else TUTORIAL_SCENE)
	get_tree().change_scene_to_file(CHARACTER_SELECT)

func _on_options_pressed() -> void:
	#get_tree().change_scene_to_file("res://Scenes/UI/Options.tscn")
	pass

func _on_quit_pressed() -> void:
	#get_tree().quit()
	pass
