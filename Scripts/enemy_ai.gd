extends RefCounted
class_name EnemyAI


func choose_action(enemy: Enemy, player: Node2D) -> String:
	if enemy.stats == null:
		return "NONE"

	if enemy.stats.behavior == null:
		return "NONE"

	return enemy.stats.behavior.choose_action(enemy, player)
