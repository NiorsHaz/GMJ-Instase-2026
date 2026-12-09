class_name GridOccupancy
extends RefCounted

## Rebuilds who stands on which cell, from the actor positions.
## Call it after any move, because several code paths move actors.


static func sync(grid: BattleGrid, player: Node2D, enemies: Array[Node2D]) -> void:
	if grid == null:
		return
	for i in grid.size():
		grid.vacate(i)
	for i in range(enemies.size() - 1, -1, -1):
		if not is_alive(enemies[i]):
			enemies.remove_at(i)
	if is_instance_valid(player):
		grid.occupy(int(player.get("current_cell_index")), player)
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		var start_index := int(enemy.get("current_cell_index"))
		for i in actor_size(enemy):
			grid.occupy(start_index + i, enemy)


# The parameter is untyped on purpose: a freed actor can still reach these
# helpers, and a typed parameter would reject it before the validity check.
static func actor_size(actor) -> int:
	## A normal actor takes one cell. The boss takes several.
	if not is_instance_valid(actor) or not "boss_size" in actor:
		return 1
	return maxi(1, int(actor.get("boss_size")))


static func is_alive(actor) -> bool:
	if not is_instance_valid(actor) or actor.is_queued_for_deletion():
		return false
	var hp = actor.get("health")
	return hp != null and int(hp) > 0
