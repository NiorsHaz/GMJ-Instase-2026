extends EnemyBehavior
class_name CowardRangedBehavior

@export var retreat_distance: int = 2


func choose_action(enemy: Enemy, player: Node2D) -> String:
	var player_index: int = int(player.get("current_cell_index"))

	var target_direction: int = 1 if player_index > enemy.current_cell_index else -1

	# Face the player.
	if enemy.facing_direction != target_direction:
		return "TURN"

	var distance: int = abs(player_index - enemy.current_cell_index)

	# Retreat when the player approaches.
	if distance <= retreat_distance:
		return "RETREAT"

	# Attack if the player is within range.
	if enemy.can_attack_player(player_index):
		return "ATTACK"

	# Never approach the player.
	return "NONE"
