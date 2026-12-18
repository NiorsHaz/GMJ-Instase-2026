extends Node2D

## The play button continues the run, and only a new player sees the tutorial.

const TUTORIAL_SCENE := "res://Scene/level_tutorial.tscn"
const RUN_SCENE := "res://Scene/level_run.tscn"
const LEXICON_SCENE := "res://Scenes/UI/lexicon.tscn"
const CHARACTER_SELECT := "res://Scripts/UI/player_list.tscn"


func _ready() -> void:
	_update_background()
	get_viewport().size_changed.connect(_on_viewport_resized)
	var btn := Button.new()
	btn.text = "Lexicon"
	btn.position = Vector2(20, 20)
	btn.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(LEXICON_SCENE)
	)
	add_child(btn)


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _update_background() -> void:
	var bg := get_node_or_null("Image")
	if bg == null or not (bg is Sprite2D):
		return
	if bg.texture == null:
		return
	var vp := _screen()
	var tex_size: Vector2 = bg.texture.get_size()
	bg.position = vp / 2.0
	var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
	bg.scale = Vector2(s, s)


func _on_viewport_resized() -> void:
	_update_background()


func _on_start_pressed() -> void:
	#get_tree().change_scene_to_file(RUN_SCENE if GameManager.tutorial_done else TUTORIAL_SCENE)
	get_tree().change_scene_to_file(CHARACTER_SELECT)

func _on_options_pressed() -> void:
	#get_tree().change_scene_to_file("res://Scenes/UI/Options.tscn")
	pass

func _on_quit_pressed() -> void:
	#get_tree().quit()
	pass
