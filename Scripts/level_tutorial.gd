extends Node2D

## Tutorial level root. It runs five scripted steps and reuses the same
## parts as the combat level: grid, layout, deck, factory and hud.

@export var cell_count: int = 6
@export var cell_width: int = 82
@export var cell_height: int = 32

enum Step {
	MOVE_RIGHT_LEFT,
	ATTACK_CAC,
	SWAP,
	ATTACK_DIST,
	ATTACK_SINGLE,
	KILL_ENEMY,
	COMPLETED,
}

var grid := BattleGrid.new()
var layout := LevelLayout.new()
var deck := Deck.new()
var player: Node2D = null
var enemies: Array[Node2D] = []
var hud: BattleHud

var current_step: Step = Step.MOVE_RIGHT_LEFT
var move_right_done := false


func _ready() -> void:
	_build_grid()
	get_viewport().size_changed.connect(_on_viewport_resized)

	var selected_stats: PlayersStats = GameManager.selected_player

	if selected_stats == null:
		push_error("No character selected!")
		return

	player = ActorFactory.spawn_player(self, grid, selected_stats)

	if player == null:
		push_error("Failed to spawn selected player!")
		return

	deck.queue_changed.connect(_on_deck_queue_changed)

	hud = BattleHud.new()
	hud.name = "BattleHud"
	hud.grid = grid
	hud.deck = deck
	hud.layout = layout
	hud.player = player
	hud.enemies = enemies
	hud.show_cooldowns = false
	hud.show_boss_hearts = false
	hud.show_hand_stats = false
	add_child(hud)

	setup_step(Step.MOVE_RIGHT_LEFT)

func _build_grid() -> void:
	layout.grid_y = 0.705
	layout.hand_square = true
	layout.cell_count = cell_count
	layout.cell_width = float(cell_width)
	layout.cell_height = float(cell_height)
	layout.update_screen(_screen())
	grid.layout = layout
	grid.build(cell_count)


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _on_viewport_resized() -> void:
	var delta := layout.update_screen(_screen())
	if delta == Vector2.ZERO:
		return
	if is_instance_valid(player):
		player.global_position += delta
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.global_position += delta
	_redraw()


func _redraw() -> void:
	if is_instance_valid(hud):
		hud.queue_redraw()


func _on_deck_queue_changed() -> void:
	## Picking cards: the player chants while a card is selected, and idles otherwise.
	if not is_instance_valid(player):
		return
	var resting := "idle" if deck.queue.is_empty() else "chant"
	player.call("set_rest_animation", resting)
	player.call("play_animation", resting)


# ---------------------------------------------------------------
# STEPS
# ---------------------------------------------------------------
func setup_step(step: Step) -> void:
	current_step = step
	clear_enemies()
	deck.clear()
	hud.show_hand = false
	match step:
		Step.MOVE_RIGHT_LEFT:
			_set_message("TUTO (1/6) : Appuyez sur [DROITE] pour avancer, puis sur [GAUCHE] pour reculer.")
			move_player_to(0)
			move_right_done = false
		Step.ATTACK_CAC:
			_set_message("TUTO (2/6) : Attaque de mêlée (portée 1, droit). Cliquez la carte, puis Clic Droit ou E.")
			move_player_to(1)
			spawn_enemy_at(2, 5)
			deck.add_tile(ActionTile.new("Attaque CAC", Color.DODGER_BLUE, 1, 1, 1, "", "Portée 1 : touche l'ennemi le plus proche", "straight"))
			hud.show_hand = true
		Step.SWAP:
			_set_message("TUTO (3/6) : Avancez sur l'ennemi [DROITE] pour Swapper et passer derrière lui !")
			move_player_to(1)
			spawn_enemy_at(2, 5)
		Step.ATTACK_DIST:
			_set_message("TUTO (4/6) : Attaque de zone (portée 3). Touche tous les ennemis à portée.")
			move_player_to(0)
			spawn_enemy_at(2, 5)
			spawn_enemy_at(3, 5)
			deck.add_tile(ActionTile.new("Tir Distant", Color.ORANGE, 1, 3, 1, "", "Portée 3 : zone, touche tous les ennemis", "zone"))
			hud.show_hand = true
		Step.ATTACK_SINGLE:
			_set_message("TUTO (5/6) : Attaque ciblée (portée 3). Touche l'ennemi exactement à portée 3.")
			move_player_to(0)
			spawn_enemy_at(2, 5)
			spawn_enemy_at(3, 5)
			deck.add_tile(ActionTile.new("Tir Ciblé", Color.MEDIUM_PURPLE, 1, 3, 1, "", "Portée 3 : ciblé, touche l'ennemi à portée 3", "single"))
			hud.show_hand = true
		Step.KILL_ENEMY:
			_set_message("TUTO (6/6) : Coup final (portée 2, droit). Achevez l'ennemi.")
			move_player_to(0)
			spawn_enemy_at(2, 1)
			deck.add_tile(ActionTile.new("Coup Final", Color.RED, 1, 2, 1, "", "Portée 2 : droit, ennemi le plus proche", "straight"))
			hud.show_hand = true
		Step.COMPLETED:
			_set_message("TUTORIEL TERMINÉ ! Appuyez sur [ENTRÉE] pour lancer le jeu.")
			GameManager.finish_tutorial()
	_redraw()


func _set_message(text: String) -> void:
	if is_instance_valid(hud):
		hud.banner_text = text


# ---------------------------------------------------------------
# ACTORS
# ---------------------------------------------------------------
func move_player_to(index: int) -> void:
	if not is_instance_valid(player) or not grid.is_inside(index):
		return
	player.call("setup_position", grid.actor_position(index), index)
	_sync_occupancy()


func spawn_enemy_at(index: int, hp: int) -> void:
	var enemy := ActorFactory.spawn_enemy(self, grid, index)
	if enemy == null:
		return
	enemy.set("health", hp)
	enemies.append(enemy)
	enemy.call("plan_next_action", player)
	_sync_occupancy()


func clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	_sync_occupancy()


func _sync_occupancy() -> void:
	GridOccupancy.sync(grid, player, enemies)


# ---------------------------------------------------------------
# TURNS
# ---------------------------------------------------------------
func try_move_player(target_index: int) -> void:
	if MoveResolver.resolve(grid, player, target_index):
		_sync_occupancy()
	_redraw()


func execute_queue_tutorial() -> void:
	if deck.queue.is_empty():
		print("Action bloquée : sélectionnez une carte d'abord !")
		return
	var enemy_hit := false
	for tile in deck.take_queue():
		var player_index := int(player.get("current_cell_index"))
		if tile.is_zone_target():
			for enemy in enemies:
				if not GridOccupancy.is_alive(enemy):
					continue
				var enemy_index := int(enemy.get("current_cell_index"))
				var distance := absi(enemy_index - player_index)
				if distance > 0 and distance <= tile.range_distance:
					enemy.call("take_damage", tile.damage)
					enemy_hit = true
					print("Tuto : ennemi touché !")
		elif tile.is_single_target():
			for enemy in enemies:
				if not GridOccupancy.is_alive(enemy):
					continue
				var enemy_index := int(enemy.get("current_cell_index"))
				var distance := absi(enemy_index - player_index)
				if distance == tile.range_distance:
					enemy.call("take_damage", tile.damage)
					enemy_hit = true
					print("Tuto : ennemi touché !")
		else:
			var best_enemy: Node2D = null
			var best_distance := -1
			for enemy in enemies:
				if not GridOccupancy.is_alive(enemy):
					continue
				var enemy_index := int(enemy.get("current_cell_index"))
				var distance := absi(enemy_index - player_index)
				if distance == 0 or distance > tile.range_distance:
					continue
				if best_distance == -1 or distance < best_distance:
					best_distance = distance
					best_enemy = enemy
			if best_enemy != null:
				best_enemy.call("take_damage", tile.damage)
				enemy_hit = true
				print("Tuto : ennemi touché !")
	_sync_occupancy()
	# Remove defeated enemies so the tutorial can progress.
	var i := enemies.size() - 1
	while i >= 0:
		if not is_instance_valid(enemies[i]) or int(enemies[i].get("health")) <= 0:
			enemies.remove_at(i)
		i -= 1
	if current_step == Step.ATTACK_CAC and enemy_hit:
		setup_step(Step.SWAP)
	elif current_step == Step.ATTACK_DIST and enemy_hit:
		setup_step(Step.ATTACK_SINGLE)
	elif current_step == Step.ATTACK_SINGLE and enemy_hit:
		setup_step(Step.KILL_ENEMY)
	elif current_step == Step.KILL_ENEMY:
		if enemies.is_empty():
			setup_step(Step.COMPLETED)
		else:
			deck.add_tile(ActionTile.new("Coup Final", Color.RED, 1, 2, 1))
	_redraw()


# ---------------------------------------------------------------
# INPUT
# ---------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if not is_instance_valid(player):
		return
	if current_step == Step.COMPLETED:
		if event.is_action_pressed("ui_accept"):
			get_tree().change_scene_to_file("res://Scene/level_run.tscn")
		return

	var current_index := int(player.get("current_cell_index"))
	if current_step == Step.MOVE_RIGHT_LEFT:
		_handle_move_step(event, current_index)
	elif current_step in [Step.ATTACK_CAC, Step.ATTACK_DIST, Step.ATTACK_SINGLE, Step.KILL_ENEMY]:
		_handle_attack_step(event)
	elif current_step == Step.SWAP:
		_handle_swap_step(event, current_index)


func _handle_move_step(event: InputEvent, current_index: int) -> void:
	if not move_right_done:
		if event.is_action_pressed("ui_right"):
			try_move_player(current_index + 1)
			if int(player.get("current_cell_index")) == 1:
				move_right_done = true
		elif event.is_action_pressed("ui_left"):
			print("Action bloquée : avancez d'abord avec [DROITE] !")
		return
	if event.is_action_pressed("ui_left"):
		try_move_player(current_index - 1)
		if int(player.get("current_cell_index")) == 0:
			setup_step(Step.ATTACK_CAC)
	elif event.is_action_pressed("ui_right"):
		print("Action bloquée : reculez maintenant avec [GAUCHE] !")


func _handle_attack_step(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		print("Action bloquée : pas de déplacement ! Utilisez vos cartes.")
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		execute_queue_tutorial()
	elif event is InputEventMouseButton and event.pressed:
		_handle_mouse(event)


func _handle_swap_step(event: InputEvent, current_index: int) -> void:
	if event.is_action_pressed("ui_right"):
		try_move_player(current_index + 1)
		if int(player.get("current_cell_index")) >= 2:
			setup_step(Step.ATTACK_DIST)
	else:
		print("Action bloquée : avancez sur l'ennemi avec [DROITE] pour faire un Swap !")


func _handle_mouse(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_RIGHT:
		execute_queue_tutorial()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in range(deck.hand.size() - 1, -1, -1):
		if layout.hand_rect(i).has_point(event.position):
			deck.queue_tile(i)
			_redraw()
			return
	for i in range(deck.queue.size() - 1, -1, -1):
		if layout.queue_rect(i).has_point(event.position):
			deck.unqueue_tile(i)
			_redraw()
			return
