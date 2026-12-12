
extends ItemList

@export_file("*.tscn") var combat_scene: String = "res://Scene/level_tutorial.tscn"

var players: Array[PlayersStats] = []


func _ready() -> void:
	load_players()
	item_selected.connect(_on_item_selected)


func load_players() -> void:
	players = [
		preload("res://Resources/Players/Anjara.tres"),
	]

	clear()

	for player in players:
		add_item(player.name, player.icon)


func _on_item_selected(index: int) -> void:
	if index < 0 or index >= players.size():
		return

	var selected_player: PlayersStats = players[index]

	GameManager.selected_player = selected_player

	print("Selected: ", selected_player.name)
	print("HP: ", selected_player.pv)

	# Start a new run
	GameManager.begin_run(selected_player.book)

	# Enter combat
	get_tree().change_scene_to_file(combat_scene)
