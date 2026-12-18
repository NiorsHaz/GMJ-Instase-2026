extends EnemyBehavior
class_name AggressiveBehavior


func choose_action(enemy: Enemy, player: Node2D) -> String:
	var player_index: int = int(player.get("current_cell_index"))

	# Always face the player first.
	var target_direction: int = 1 if player_index > enemy.current_cell_index else -1

	if enemy.facing_direction != target_direction:
		return "TURN"

	# Attack if the player is in range.
	if enemy.can_attack_player(player_index):
		return "ATTACK"

	# Otherwise approach the player.
	return "MOVE"
