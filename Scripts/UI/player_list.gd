extends ItemList

var players: Array[PlayersStats] = []

func _ready() -> void:
	load_players()


func load_players() -> void:
	players = [
		preload("res://Resources/Players/Warrior.tres"),
	]

	clear()

	for player in players:
		add_item(player.player_name, player.icon)


func _on_item_selected(index: int) -> void:
	var selected_player: PlayersStats = players[index]

	print("Selected: ", selected_player.player_name)
	print("HP: ", selected_player.pv)
