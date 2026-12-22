extends Control

## Showcase of the characters.
## Click a box to see a small detail of that character, then confirm to start.
## The confirm step uses the same logic as Scripts/UI/player_list.gd.

@export_file("*.tscn") var combat_scene: String = "res://Scene/level_tutorial.tscn"

@onready var _detail: Control = $Detail
@onready var _card: TextureRect = $Detail/Center/Panel/Margin/Content/Card
@onready var _name_label: Label = $Detail/Center/Panel/Margin/Content/Info/Name
@onready var _stats_label: Label = $Detail/Center/Panel/Margin/Content/Info/Stats
@onready var _confirm_button: Button = $Detail/Center/Panel/Margin/Content/Info/Buttons/Confirm
@onready var _back_button: Button = $Detail/Center/Panel/Margin/Content/Info/Buttons/Back

var _selected_player: PlayersStats = null


func _ready() -> void:
	for box in get_tree().get_nodes_in_group("character_box"):
		if box.is_queued_for_deletion():
			continue
		if box.has_signal("chosen"):
			box.chosen.connect(_on_box_chosen)
	_confirm_button.pressed.connect(_confirm_selection)
	_back_button.pressed.connect(_close_detail)
	_detail.visible = false


func _on_box_chosen(player: PlayersStats) -> void:
	if player == null:
		return
	_selected_player = player
	_card.texture = player.card if player.card != null else player.icon
	_name_label.text = player.name
	_stats_label.text = _describe(player)
	_detail.visible = true


func _close_detail() -> void:
	_detail.visible = false
	_selected_player = null


func _confirm_selection() -> void:
	if _selected_player == null:
		return

	# Same steps as Scripts/UI/player_list.gd.
	GameManager.selected_player = _selected_player
	GameManager.begin_run(_selected_player.book)
	get_tree().change_scene_to_file(combat_scene)


func _unhandled_input(event: InputEvent) -> void:
	if _detail.visible and event.is_action_pressed("ui_cancel"):
		_close_detail()
		get_viewport().set_input_as_handled()


func _describe(player: PlayersStats) -> String:
	var lines: PackedStringArray = []
	lines.append("HP  %d" % player.pv_max)
	lines.append("Stamina  %d" % player.stunt)
	lines.append("Range  %d left / %d right" % [player.left_range, player.right_range])
	lines.append("Resist  fire %d, water %d, light %d" % [player.res_fire, player.res_water, player.res_light])
	if player.book != null:
		lines.append("Book  %s" % player.book.name)
	return "\n".join(lines)
