extends EnemyBehavior
class_name StationaryBehavior


func choose_action(enemy: Enemy, player: Node2D) -> String:
	var player_index: int = int(player.get("current_cell_index"))

	var target_direction: int = 1 if player_index > enemy.current_cell_index else -1

	# Turn toward the player if necessary.
	if enemy.facing_direction != target_direction:
		return "TURN"

	# Attack only when the player is adjacent.
	if enemy.can_attack_player(player_index):
		return "ATTACK"

	# Never move.
	return "NONE"
