class_name GridOccupancy
extends RefCounted

## Rebuilds who stands on which cell, from the actor positions.
## Call it after any move, because several code paths move actors.


static func sync(grid: BattleGrid, player: Node2D, enemies: Array[Node2D]) -> void:
	if grid == null:
		return

	for i in range(grid.size()):
		grid.vacate(i)

	# Remove dead or invalid enemies.
	for i in range(enemies.size() - 1, -1, -1):
		if not is_alive(enemies[i]):
			enemies.remove_at(i)

	# Register player.
	if is_alive(player):
		occupy_actor(grid, player)

	# Register enemies and boss.
	for enemy in enemies:
		if not is_alive(enemy):
			continue

		if not occupy_actor(grid, enemy):
			push_warning(
				"Collision détectée : %s ne peut pas occuper ses cases."
				% enemy.name
			)


static func occupy_actor(grid: BattleGrid, actor: Node2D) -> bool:
	var start_index := int(actor.get("current_cell_index"))
	var size := actor_size(actor)

	# Validate all cells before occupying any.
	for i in range(size):
		var index := start_index + i

		if not grid.is_inside(index):
			return false

		if not grid.is_free(index):
			return false

	# Occupy all cells.
	for i in range(size):
		grid.occupy(start_index + i, actor)

	return true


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
