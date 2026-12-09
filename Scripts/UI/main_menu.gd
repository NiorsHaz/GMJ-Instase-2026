extends Node2D

## The play button continues the run, and only a new player sees the tutorial.
## "New run" throws away the saved run and starts again from the first fight.

const TUTORIAL_SCENE := "res://Scene/level_tutorial.tscn"
const RUN_SCENE := "res://Scene/level_run.tscn"

var new_run_button: Button = null


func _ready() -> void:
	# The button only makes sense when a run is saved.
	if GameManager.run_active:
		_build_new_run_button()


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file(RUN_SCENE if GameManager.tutorial_done else TUTORIAL_SCENE)


func _on_new_run_pressed() -> void:
	## Gold, words and fight go back to the start, then the run opens.
	GameManager.begin_run(null)
	get_tree().change_scene_to_file(RUN_SCENE if GameManager.tutorial_done else TUTORIAL_SCENE)


func _on_options_pressed() -> void:
	#get_tree().change_scene_to_file("res://Scenes/UI/Options.tscn")
	pass

func _on_quit_pressed() -> void:
	#get_tree().quit()
	pass


func _build_new_run_button() -> void:
	## A paper button under the drawn ones, so it matches the menu art.
	new_run_button = Button.new()
	new_run_button.name = "NewRun"
	new_run_button.text = "New run"
	new_run_button.offset_left = 245.0
	new_run_button.offset_top = 440.0
	new_run_button.offset_right = 505.0
	new_run_button.offset_bottom = 505.0
	new_run_button.rotation = 0.32
	new_run_button.add_theme_font_size_override("font_size", 32)
	new_run_button.add_theme_color_override("font_color", Color(0.12, 0.09, 0.07))
	new_run_button.add_theme_color_override("font_color_hover", Color(0.45, 0.1, 0.08))
	new_run_button.add_theme_stylebox_override("normal", _paper(Color(0.96, 0.93, 0.84, 0.94)))
	new_run_button.add_theme_stylebox_override("hover", _paper(Color(1.0, 0.98, 0.92, 0.98)))
	new_run_button.add_theme_stylebox_override("pressed", _paper(Color(0.88, 0.85, 0.76, 0.98)))
	new_run_button.pressed.connect(_on_new_run_pressed)
	add_child(new_run_button)


func _paper(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	box.set_border_width_all(2)
	box.border_color = Color(0.25, 0.2, 0.15)
	return box
