class_name ActorFactory
extends RefCounted

## Creates the player, the enemies and the boss, and puts them on the grid.

const PLAYER_SCENE := preload("res://Scene/player.tscn")
const ENEMY_SCENE := preload("res://Scene/Enemy/enemy.tscn")
const BOSS_SCENE := preload("res://Scene/boss.tscn")
const DEFAULT_BOSS_SIZE := 2

static func spawn_player(
	parent: Node,
	grid: BattleGrid,
	stats: PlayersStats
) -> Node2D:
	if parent == null or grid == null or grid.size() == 0:
		return null

	if stats == null:
		push_error("No PlayersStats resource provided.")
		return null

	var player: Node2D = PLAYER_SCENE.instantiate()

	# Give the player an independent copy of the resource.
	player.set("stats", stats.duplicate(true))

	parent.add_child(player)
	player.z_index = 10
	player.call("setup_position", grid.actor_position(0), 0)

	grid.occupy(0, player)

	return player

static func spawn_enemy(
	parent: Node,
	grid: BattleGrid,
	index: int,
	stats: EnemyStats = null
) -> Node2D:
	if parent == null or grid == null or not grid.is_inside(index):
		return null

	var enemy: Node2D = ENEMY_SCENE.instantiate()

	if enemy == null:
		return null

	# Assign stats before add_child(), because add_child() triggers _ready().
	if stats != null:
		enemy.set("stats", stats.duplicate(true))

	parent.add_child(enemy)
	enemy.z_index = 10
	enemy.call("setup_position", grid.actor_position(index), index)
	grid.occupy(index, enemy)

	return enemy


static func spawn_enemies(
	parent: Node,
	grid: BattleGrid,
	count: int,
	stats: EnemyStats = null
) -> Array[Node2D]:

	## Fills the free cells from the right end of the grid.
	var spawned: Array[Node2D] = []

	if grid == null:
		return spawned

	var limit := int(grid.size() / 2.0)

	if count > limit:
		print("Attention : nombre d'ennemis trop élevé (max autorisé : ", limit, "). Ajusté.")
		count = limit

	for index in range(grid.size() - 1, -1, -1):
		if spawned.size() >= count:
			break

		if not grid.is_free(index):
			continue

		var enemy := spawn_enemy(parent, grid, index, stats)

		if enemy != null:
			spawned.append(enemy)

	return spawned


static func spawn_boss(parent: Node, grid: BattleGrid) -> Node2D:
	if parent == null or grid == null or grid.size() == 0:
		print("Erreur : impossible de placer le boss.")
		return null
	var boss: Node2D = BOSS_SCENE.instantiate()
	if boss == null:
		return null
	parent.add_child(boss)
	boss.z_index = 10
	var boss_size := DEFAULT_BOSS_SIZE
	if "boss_size" in boss:
		boss_size = maxi(1, int(boss.get("boss_size")))
	var start_index := grid.size() - boss_size
	if start_index <= 0:
		start_index = 1
	boss.call("setup_position", grid.actor_position(start_index, boss_size), start_index, grid.size())
	for i in boss_size:
		grid.occupy(start_index + i, boss)
	print("Boss apparu sur la case ", start_index, " (taille : ", boss_size, " cases).")
	return boss
