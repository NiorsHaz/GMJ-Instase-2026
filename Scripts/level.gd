
extends Node2D

## Combat level root. It builds the battle parts, connects them,
## and forwards the player's input to them.

const DEFAULT_ENEMY_STATS: EnemyStats = preload(
	"res://Resources/Enemies/LOL.tres"
)

@export var enemy_count: int = 3
@export var enemy_stats: EnemyStats = DEFAULT_ENEMY_STATS

@export var cell_count: int = 6
@export var cell_width: int = 82
@export var cell_height: int = 32
@export_file("*.tscn") var game_over_scene: String = ""
@export_file("*.tscn") var victory_scene: String = ""

var grid := BattleGrid.new()
var layout := LevelLayout.new()
var deck := Deck.new()
var director: BattleDirector
var hud: BattleHud
var player: Node2D = null


func _ready() -> void:
	_build_grid()
	_update_background()
	get_viewport().size_changed.connect(_on_viewport_resized)

	# Get selected character.
	var selected_stats: PlayersStats = GameManager.selected_player

	if selected_stats == null:
		push_error("No character selected!")
		return

	# Spawn selected character.
	player = ActorFactory.spawn_player(self, grid, selected_stats)

	if player == null:
		push_error("Unable to spawn selected player!")
		return

	# Setup deck.
	deck.setup(_player_book())
	deck.queue_changed.connect(_on_deck_queue_changed)

	# Setup battle director.
	director = BattleDirector.new()
	director.name = "BattleDirector"
	director.game_over_scene = game_over_scene
	director.victory_scene = victory_scene
	add_child(director)

	director.setup(grid, deck, player)
	director.redraw_requested.connect(_redraw)

	# Setup HUD.
	hud = BattleHud.new()
	hud.name = "BattleHud"
	hud.grid = grid
	hud.deck = deck
	hud.layout = layout
	hud.player = player
	hud.enemies = director.enemies
	add_child(hud)

	# Spawn enemies.
	_spawn_enemies()

	_redraw()
	director.start()


func _spawn_enemies() -> void:
	if enemy_stats == null:
		push_error("No EnemyStats resource assigned!")
		return

	var spawned := ActorFactory.spawn_enemies(
		self,
		grid,
		enemy_count,
		enemy_stats
	)

	for enemy in spawned:
		director.register_enemy(enemy)


func _build_grid() -> void:
	layout.cell_count = cell_count
	layout.cell_width = float(cell_width)
	layout.cell_height = float(cell_height)
	layout.update_screen(_screen())
	grid.layout = layout
	grid.build(cell_count)


func _update_background() -> void:
	var bg := get_node_or_null("FinalRendu")
	if bg == null:
		return
	var vp := _screen()
	if bg is Sprite2D:
		if bg.texture == null:
			return
		var tex_size: Vector2 = bg.texture.get_size()
		bg.position = vp / 2.0
		var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
		bg.scale = Vector2(s, s)


func _player_book() -> Bookstats:
	if not is_instance_valid(player):
		return null

	var stats = player.get("stats")

	if stats == null:
		return null

	var book = stats.get("book")
	return book if book is Bookstats else null


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _on_viewport_resized() -> void:
	var delta := layout.update_screen(_screen())
	_update_background()

	if delta == Vector2.ZERO:
		return

	if is_instance_valid(player):
		player.global_position += delta

	if is_instance_valid(director):
		for enemy in director.enemies:
			if is_instance_valid(enemy):
				enemy.global_position += delta

	_redraw()


func _redraw() -> void:
	if is_instance_valid(hud):
		hud.queue_redraw()


func _on_deck_queue_changed() -> void:
	if not is_instance_valid(player):
		return

	var resting := "idle" if deck.queue.is_empty() else "chant"
	player.call("set_rest_animation", resting)
	player.call("play_animation", resting)


# ---------------------------------------------------------------
# INPUT
# ---------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_instance_valid(director):
		return

	if director.phase == BattleDirector.Phase.ENDED:
		if _is_key_press(event, KEY_R):
			get_tree().reload_current_scene()
		return

	if not director.can_act():
		return

	if event.is_action_pressed("ui_left"):
		director.perform_move(int(player.get("current_cell_index")) - 1)

	elif event.is_action_pressed("ui_right"):
		director.perform_move(int(player.get("current_cell_index")) + 1)

	elif event.is_action_pressed("ui_accept"):
		player.call("flip_direction")
		_redraw()

	elif _is_key_press(event, KEY_E):
		director.execute_player_turn()

	elif event is InputEventMouseButton and event.pressed:
		_handle_mouse(event)


func _handle_mouse(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_RIGHT:
		director.execute_player_turn()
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


func _is_key_press(event: InputEvent, keycode: Key) -> bool:
	return (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == keycode
	)
