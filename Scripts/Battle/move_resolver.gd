class_name MoveResolver
extends RefCounted

## Moves the player one cell. Three cases:
## - the cell is free: a normal move,
## - an enemy stands there: slip behind it, or swap places,
## - the boss stands there: swap around its body.
## Returns true when the player moved.


static func resolve(grid: BattleGrid, player: Node2D, target_index: int) -> bool:
	if grid == null or not is_instance_valid(player):
		return false
	if not grid.is_inside(target_index):
		return false
	var current_index := int(player.get("current_cell_index"))
	if not grid.is_inside(current_index):
		return false
	var occupant := grid.occupant_at(target_index)
	if occupant != null and occupant != player:
		return _swap_with(grid, player, occupant, current_index, target_index)
	grid.vacate(current_index)
	grid.occupy(target_index, player)
	player.call("move_to", grid.actor_position(target_index), target_index)
	return true


static func _swap_with(grid: BattleGrid, player: Node2D, occupant: Node, current_index: int, target_index: int) -> bool:
	var movement_dir := target_index - current_index
	var occupant_index := int(occupant.get("current_cell_index"))
	var occupant_size := GridOccupancy.actor_size(occupant)
	if occupant_size <= 1:
		return _swap_with_enemy(grid, player, occupant, current_index, occupant_index, movement_dir)
	return _swap_with_boss(grid, player, occupant, current_index, occupant_index, movement_dir, occupant_size)


# Slip behind the enemy if that cell is free. Otherwise exchange places.
static func _swap_with_enemy(grid: BattleGrid, player: Node2D, enemy: Node, current_index: int, enemy_index: int, movement_dir: int) -> bool:
	var behind_index := enemy_index + movement_dir
	if grid.is_free(behind_index):
		grid.vacate(current_index)
		grid.occupy(behind_index, player)
		player.call("move_to", grid.actor_position(behind_index), behind_index)
		print("Faufilage : le joueur passe derrière l'ennemi.")
		return true

	grid.vacate(current_index)
	enemy.call("setup_position", grid.actor_position(current_index), current_index, grid.size())
	grid.occupy(enemy_index, player)
	player.call("move_to", grid.actor_position(enemy_index), enemy_index)
	print("Swap : échange de position avec l'ennemi.")
	return true


static func _swap_with_boss(grid: BattleGrid, player: Node2D, boss: Node, current_index: int, boss_index: int, movement_dir: int, boss_size: int) -> bool:
	var new_boss_index := boss_index - movement_dir
	var player_new_index := boss_index + boss_size - 1 if movement_dir > 0 else boss_index
	var boss_reaches_to := new_boss_index + boss_size
	if new_boss_index < 0 or boss_reaches_to > grid.size() or not grid.is_inside(player_new_index):
		print("Swap du boss impossible : le boss ou le joueur sortirait de la grille.")
		return false

	grid.vacate(current_index)
	boss.call("setup_position", grid.actor_position(new_boss_index, boss_size), new_boss_index, grid.size())
	grid.occupy(player_new_index, player)
	player.call("move_to", grid.actor_position(player_new_index), player_new_index)
	print("Swap du boss : le joueur passe de l'autre côté.")
	return true
