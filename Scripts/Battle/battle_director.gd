class_name BattleDirector
extends Node

## Runs the turn flow of a combat level:
## player action -> enemy answer -> enemy plans -> end check.
## It also owns the phases: enemies, then boss, then end.

signal redraw_requested
## A run level listens to this to open its shop and start the next fight.
signal encounter_cleared
## Emitted once per enemy that reaches 0 health.
signal enemy_defeated(enemy: Node2D)

enum Phase { ENEMIES, BOSS, ENDED }

const BOSS_DELAY := 1.0
const END_DELAY := 1.2

var enemy_action_locked: bool = false
var game_over_scene := ""
var victory_scene := ""
## When false, the level decides what comes after an encounter (shop, boss...).
var auto_boss := true

var _encounter_cleared := false

var grid: BattleGrid
var deck: Deck
var player: Node2D
var enemies: Array[Node2D] = []
var phase: Phase = Phase.ENEMIES
var input_locked := false


func setup(p_grid: BattleGrid, p_deck: Deck, p_player: Node2D) -> void:
	grid = p_grid
	deck = p_deck
	player = p_player


func start() -> void:
	_encounter_cleared = false

	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue

		enemy.call("plan_next_action", player)
		enemy.call("start_action_timer", grid, player)

	redraw_requested.emit()


func begin_encounter() -> void:
	## Puts the flow back to fighting, for the level to start the next fight.
	_encounter_cleared = false
	phase = Phase.ENEMIES
	input_locked = false
	start()


func register_enemy(enemy: Node2D) -> void:
	if enemy == null:
		return

	if enemies.has(enemy):
		return

	enemies.append(enemy)

	if enemy.has_method("start_action_timer"):
		enemy.call("start_action_timer", grid, player)


func can_act() -> bool:
	return not input_locked and phase != Phase.ENDED and is_instance_valid(player)


# ---------------------------------------------------------------
# PLAYER ACTIONS
# ---------------------------------------------------------------
func perform_move(target_index: int) -> void:
	if not can_act():
		return
	if not MoveResolver.resolve(grid, player, target_index):
		return
	_after_player_action()


func execute_player_turn() -> void:
	if not can_act() or deck.queue.is_empty():
		return

	if _player_is_dead():
		end_game(false)
		redraw_requested.emit()
		return

	for tile in deck.take_queue():
		_apply_tile(tile)

	_after_player_action()


func _after_player_action() -> void:
	GridOccupancy.sync(grid, player, enemies)

	deck.tick_cooldowns()
	deck.draw_hand()

	redraw_requested.emit()
	check_end_conditions()


# ---------------------------------------------------------------
# ENEMIES
# ---------------------------------------------------------------
#func _execute_enemies() -> void:
#	GridOccupancy.sync(grid, player, enemies)
#	for enemy in enemies:
#		if is_instance_valid(enemy):
#			enemy.call("execute_prepared_action", grid, player)
#	GridOccupancy.sync(grid, player, enemies)


#func _plan_enemies() -> void:
#	for enemy in enemies:
#		if is_instance_valid(enemy):
#			enemy.call("plan_next_action", player)


func _apply_tile(tile: ActionTile) -> void:
	var player_index := int(player.get("current_cell_index"))
	var facing := int(player.get("facing_direction"))
	## Collect every enemy in range, with its distance to the player.
	var candidates: Array[Node2D] = []
	var distances: Dictionary = {}
	for enemy in enemies:
		if not GridOccupancy.is_alive(enemy):
			continue
		var enemy_index := int(enemy.get("current_cell_index"))
		var enemy_size := GridOccupancy.actor_size(enemy)
		var distance := AttackResolver.nearest_distance(player_index, 1, facing, enemy_index, enemy_size, tile.range_distance)
		if distance < 0:
			continue
		candidates.append(enemy)
		distances[enemy] = distance
	if candidates.is_empty():
		print(tile.tile_name, " rate sa cible (aucun ennemi à portée).")
		deck.retire(tile)
		return
	## Pick targets by attack scope.
	var targets: Array[Node2D] = []
	if tile.is_zone_target():
		targets = candidates
	elif tile.is_single_target():
		## Single: hit the enemy on the n-th cell (distance == range).
		for enemy in candidates:
			if int(distances[enemy]) == tile.range_distance:
				targets.append(enemy)
	else:
		## Straight: hit the closest enemy in range.
		var best := candidates[0]
		for enemy in candidates:
			if int(distances[enemy]) < int(distances[best]):
				best = enemy
		targets = [best]
	if targets.is_empty():
		print(tile.tile_name, " rate sa cible (aucun ennemi à portée).")
		deck.retire(tile)
		return
	for target in targets:
		target.call("take_damage", tile.damage)
		if not GridOccupancy.is_alive(target):
			enemy_defeated.emit(target)
	print(tile.tile_name, " (portée ", tile.range_distance, ") inflige ", tile.damage, " dégâts.")
	deck.retire(tile)


# ---------------------------------------------------------------
# END OF THE FIGHT
# ---------------------------------------------------------------
func check_end_conditions() -> bool:
	## Returns true when the fight ended, or when a new phase started.
	if phase == Phase.ENDED:
		return true
	if _player_is_dead():
		end_game(false)
		return true
	if _alive_enemy_count() > 0:
		return false
	if phase == Phase.BOSS:
		end_game(true)
		return true
	if auto_boss:
		_start_boss_phase()
		return true
	if _encounter_cleared:
		return true
	_encounter_cleared = true
	input_locked = true
	encounter_cleared.emit()
	return true


func _start_boss_phase() -> void:
	phase = Phase.BOSS
	input_locked = true
	print("Tous les ennemis sont vaincus : le boss arrive !")
	await get_tree().create_timer(BOSS_DELAY).timeout
	if is_instance_valid(player):
		player.call("move_to", grid.actor_position(0), 0)
		player.set("facing_direction", 1)
	GridOccupancy.sync(grid, player, enemies)
	var boss := ActorFactory.spawn_boss(get_parent(), grid)
	if boss == null:
		push_warning("Le boss n'a pas pu apparaitre : victoire directe.")
		end_game(true)
		return
	register_enemy(boss)
	input_locked = false
	redraw_requested.emit()


func end_game(won: bool) -> void:
	if phase == Phase.ENDED:
		return
	phase = Phase.ENDED
	input_locked = true
	print("VICTOIRE !" if won else "GAME OVER")
	redraw_requested.emit()
	await get_tree().create_timer(END_DELAY).timeout
	var path := victory_scene if won else game_over_scene
	if path != "" and ResourceLoader.exists(path):
		get_tree().change_scene_to_file(path)
	else:
		EndOverlay.show_result(get_parent(), won)


# ---------------------------------------------------------------
# QUERIES
# ---------------------------------------------------------------
func _alive_enemy_count() -> int:
	var count := 0
	for enemy in enemies:
		if GridOccupancy.is_alive(enemy):
			count += 1
	return count


func _player_is_dead() -> bool:
	return is_instance_valid(player) and int(player.get("health")) <= 0

func request_enemy_action(enemy: Node2D) -> bool:
	if enemy_action_locked:
		return false

	if not is_instance_valid(enemy):
		return false

	if not GridOccupancy.is_alive(enemy):
		return false

	enemy_action_locked = true

	GridOccupancy.sync(grid, player, enemies)

	enemy.call("execute_prepared_action", grid, player)

	GridOccupancy.sync(grid, player, enemies)

	enemy.call("plan_next_action", player)

	enemy_action_locked = false

	check_end_conditions()
	redraw_requested.emit()

	return true
