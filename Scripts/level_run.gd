
extends Node2D

## The complete run: 7 levels (5 fights and 2 shops), then the boss.

const ENEMY_LOL: EnemyStats = preload(
	"res://Resources/Enemies/LOL.tres"
)
const ENEMY_IDK: EnemyStats = preload(
	"res://Resources/Enemies/IDK.tres"
)
const ENEMY_LMAO: EnemyStats = preload(
	"res://Resources/Enemies/LMAO.tres"
)

const LEVELS := [
	{
		"type": "fight",
		"enemies": 2,
		"enemy_types": [ENEMY_LOL],
		"place": "The Forgotten Library",
		"reward": 3
	},
	{
		"type": "fight",
		"enemies": 3,
		"enemy_types": [ENEMY_LOL, ENEMY_IDK],
		"place": "The Thread District",
		"reward": 5
	},
	{
		"type": "shop",
		"place": "The Lantern Market"
	},
	{
		"type": "fight",
		"enemies": 3,
		"enemy_types": [ENEMY_IDK, ENEMY_LMAO],
		"place": "The White Zones",
		"reward": 7
	},
	{
		"type": "fight",
		"enemies": 4,
		"enemy_types": [ENEMY_LOL, ENEMY_IDK, ENEMY_LMAO],
		"place": "The Inkwell",
		"reward": 9
	},
	{
		"type": "shop",
		"place": "The Quiet Shelf"
	},
	{
		"type": "fight",
		"enemies": 4,
		"enemy_types": [ENEMY_IDK, ENEMY_LMAO],
		"place": "The Final Chapter",
		"reward": 10
	}
]

const BOSS_LINES := ["Words are heavy.", "Words are.", "Words.", "Wbhsds"]
const GOLD_PER_KILL := 10
const GOLD_PER_CLEAR := 15
const WORD_FALLBACK_GOLD := 30
const HEAL_PER_CLEAR := 2
const SHOP_DELAY := 0.7
const BOSS_DELAY := 1.2
const GOLD_COLOR := Color(0.95, 0.79, 0.35)

@export var cell_count: int = 6
@export var cell_width: int = 82
@export var cell_height: int = 32

var grid := BattleGrid.new()
var layout := LevelLayout.new()
var deck := Deck.new()
var director: BattleDirector
var hud: BattleHud
var player: Node2D = null
var shop: ShopOverlay = null
var gold_label: Label = null

var encounter_index := 0
var _advancing := false
var _boss_started := false
var _run_ended := false


func _ready() -> void:
	_build_grid()
	_update_background()
	get_viewport().size_changed.connect(_on_viewport_resized)

	# Retrieve selected character.
	var selected_stats: PlayersStats = GameManager.selected_player

	if selected_stats == null:
		push_error("No character selected!")
		return

	# Spawn selected character.
	player = ActorFactory.spawn_player(self, grid, selected_stats)

	if player == null:
		push_error("Failed to spawn selected player!")
		return

	# Resume existing run or initialize a new one.
	_resume_or_begin_run()

	deck.queue_changed.connect(_on_deck_queue_changed)
	_build_gold_label()

	# Initialize director.
	director = BattleDirector.new()
	director.name = "BattleDirector"
	director.auto_boss = false
	director.game_over_scene = ""
	director.victory_scene = ""
	add_child(director)

	director.setup(grid, deck, player)
	director.redraw_requested.connect(_redraw)
	director.encounter_cleared.connect(_on_encounter_cleared)
	director.enemy_defeated.connect(_on_enemy_defeated)

	# Initialize HUD.
	hud = BattleHud.new()
	hud.name = "BattleHud"
	hud.grid = grid
	hud.deck = deck
	hud.layout = layout
	hud.player = player
	hud.enemies = director.enemies
	add_child(hud)

	# Start at the saved encounter or the boss.
	if GameManager.run_encounter >= LEVELS.size():
		_start_boss()
	else:
		_start_level(GameManager.run_encounter)


func _resume_or_begin_run() -> void:
	## A saved run continues at its fight, with its gold and its words.
	if not GameManager.continue_run(_player_book()):
		GameManager.begin_run(_player_book())
		return

	if GameManager.run_health > 0 and is_instance_valid(player):
		player.set("health", GameManager.run_health)


func _save_run() -> void:
	if is_instance_valid(player):
		GameManager.run_health = int(player.get("health"))

	GameManager.save_progress()


# ---------------------------------------------------------------
# LEVELS
# ---------------------------------------------------------------

func _start_level(index: int) -> void:
	encounter_index = index

	for enemy in director.enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()

	director.enemies.clear()
	_refill_hand()

	if is_instance_valid(player):
		player.call("move_to", grid.actor_position(0), 0)
		player.set("facing_direction", 1)

	GridOccupancy.sync(grid, player, director.enemies)

	var level = LEVELS[index]

	if level.get("type", "fight") == "shop":
		hud.banner_text = "SHOP - %s" % level["place"]
		_redraw()
		GameManager.run_encounter = index
		_save_run()

		shop = ShopOverlay.open(self, _catalog(), _player_book())
		shop.closed.connect(_on_shop_closed, CONNECT_ONE_SHOT)
		return

	# Spawn the configured enemy composition.
	_spawn_level_enemies(level)

	hud.banner_text = "FIGHT %d/%d - %s" % [
		_fight_number(index),
		_total_fights(),
		level["place"]
	]

	_redraw()
	GameManager.run_encounter = index
	_save_run()
	director.begin_encounter()
	_advancing = false


func _spawn_level_enemies(level: Dictionary) -> void:
	var count := int(level["enemies"])
	var enemy_types: Array = level.get("enemy_types", [])

	if enemy_types.is_empty():
		push_error("No enemy types configured for: %s" % level["place"])
		return

	for i in range(count):
		# Cycle through the configured enemy types.
		var type_index := i % enemy_types.size()
		var enemy_stats: EnemyStats = enemy_types[type_index]

		var cell_index := _find_free_enemy_cell()

		if cell_index == -1:
			push_warning("Not enough free cells to spawn all enemies.")
			break

		var enemy := ActorFactory.spawn_enemy(
			self,
			grid,
			cell_index,
			enemy_stats
		)

		if enemy != null:
			director.register_enemy(enemy)


func _find_free_enemy_cell() -> int:
	for index in range(grid.size() - 1, -1, -1):
		if grid.is_free(index):
			return index

	return -1


func _on_shop_closed() -> void:
	shop = null
	await _advance_to_next()


func _advance_to_next() -> void:
	encounter_index += 1

	if encounter_index >= LEVELS.size():
		await _start_boss()
		_advancing = false
		return

	_start_level(encounter_index)


func _on_encounter_cleared() -> void:
	if _advancing or _boss_started:
		return

	_advancing = true
	director.input_locked = true

	GameManager.add_gold(GOLD_PER_CLEAR)
	_heal_player(HEAL_PER_CLEAR)

	var word := _grant_word()
	_save_run()

	var banner := "FIGHT WON  +%d gold" % GOLD_PER_CLEAR

	if word != null:
		banner += "  +%s" % word.name

	hud.banner_text = banner
	_redraw()

	await get_tree().create_timer(SHOP_DELAY).timeout

	if not is_inside_tree():
		return

	await _advance_to_next()


func _start_boss() -> void:
	if _boss_started:
		return

	_boss_started = true
	hud.banner_text = "THE CONCISE"
	_redraw()

	await get_tree().create_timer(BOSS_DELAY).timeout

	if not is_inside_tree():
		return

	if is_instance_valid(player):
		player.call("move_to", grid.actor_position(0), 0)
		player.set("facing_direction", 1)

	GridOccupancy.sync(grid, player, director.enemies)
	_refill_hand()

	var boss := ActorFactory.spawn_boss(self, grid)

	if boss == null:
		director.end_game(true)
		return

	director.register_enemy(boss)
	encounter_index = LEVELS.size()

	if boss.has_signal("health_changed"):
		boss.health_changed.connect(_on_boss_health_changed)

	_on_boss_health_changed(
		int(boss.get("health")),
		int(boss.get("max_health"))
	)

	director.phase = BattleDirector.Phase.BOSS
	director.input_locked = false
	_redraw()

	GameManager.run_encounter = LEVELS.size()
	_save_run()
	_advancing = false


func _on_boss_health_changed(current: int, max_hp: int) -> void:
	## The boss's line shortens as it loses health.
	if max_hp <= 0:
		return

	var ratio := float(current) / float(max_hp)
	var index := 0

	if ratio <= 0.25:
		index = 3
	elif ratio <= 0.5:
		index = 2
	elif ratio <= 0.75:
		index = 1

	if is_instance_valid(hud):
		hud.banner_text = BOSS_LINES[index]
		_redraw()


# ---------------------------------------------------------------
# REWARDS
# ---------------------------------------------------------------

func _grant_word() -> WordStats:
	## One fixed word per cleared fight. Gold if none is left.
	var catalog := _catalog()
	var book := _player_book()

	if catalog == null or book == null:
		return null

	# Fixed reward for this place.
	var reward_id := 0

	if encounter_index >= 0 and encounter_index < LEVELS.size():
		var level = LEVELS[encounter_index]

		if level.get("type", "fight") == "fight":
			reward_id = int(level.get("reward", 0))

	var word: WordStats = null

	if reward_id > 0:
		word = catalog.find_by_id(reward_id)

	if word != null and not GameManager.owns(word.id):
		GameManager.own(word, book)
		return word

	# Fallback: any word the player does not own yet.
	var pool: Array[WordStats] = []

	for w in catalog.find_all():
		if not GameManager.owns(w.id):
			pool.append(w)

	if pool.is_empty():
		GameManager.add_gold(WORD_FALLBACK_GOLD)
		return null

	var found: WordStats = pool.pick_random()
	GameManager.own(found, book)
	return found


func _fight_number(index: int) -> int:
	## Which level this is, counting only fight levels.
	var n := 0

	for i in range(index + 1):
		if LEVELS[i].get("type", "fight") == "fight":
			n += 1

	return n


func _total_fights() -> int:
	var n := 0

	for level in LEVELS:
		if level.get("type", "fight") == "fight":
			n += 1

	return n


func _refill_hand() -> void:
	## Every word the player owns is in the deck.
	var book := _player_book()
	deck.setup(book)


func _on_enemy_defeated(enemy: Node2D) -> void:
	GameManager.add_gold(GOLD_PER_KILL)

	if is_instance_valid(enemy):
		FloatingText.spawn(
			self,
			enemy.global_position + Vector2(0, -110),
			"+%d" % GOLD_PER_KILL,
			GOLD_COLOR,
			18
		)


func _heal_player(amount: int) -> void:
	if not is_instance_valid(player):
		return

	var stats = player.get("stats")
	var max_hp := int(player.get("health"))

	if stats != null:
		max_hp = int(stats.get("pv_max"))

	player.set(
		"health",
		mini(int(player.get("health")) + amount, max_hp)
	)


# ---------------------------------------------------------------
# PARTS
# ---------------------------------------------------------------

func _build_grid() -> void:
	layout.cell_count = cell_count
	layout.cell_width = float(cell_width)
	layout.cell_height = float(cell_height)
	layout.update_screen(_screen())
	grid.layout = layout
	grid.build(cell_count)


func _update_background() -> void:
	## Make the background cover the whole window at any resolution.
	var bg := get_node_or_null("FinalRendu")
	if bg == null:
		return
	var vp := _screen()
	if bg is TextureRect:
		bg.position = Vector2.ZERO
		bg.size = vp
	elif bg is Sprite2D:
		if bg.texture == null:
			return
		var tex_size: Vector2 = bg.texture.get_size()
		bg.position = vp / 2.0
		var s := maxf(vp.x / tex_size.x, vp.y / tex_size.y)
		bg.scale = Vector2(s, s)


func _build_gold_label() -> void:
	gold_label = Label.new()
	gold_label.position = Vector2(_screen().x * 0.02, _screen().y * 0.13)
	gold_label.add_theme_font_size_override("font_size", 20)
	gold_label.add_theme_color_override("font_color", GOLD_COLOR)
	gold_label.z_index = 30
	add_child(gold_label)

	GameManager.gold_changed.connect(_on_gold_changed)
	_on_gold_changed(GameManager.gold)


func _on_gold_changed(gold: int) -> void:
	if is_instance_valid(gold_label):
		gold_label.text = "Gold : %d" % gold


func _player_book() -> Bookstats:
	if not is_instance_valid(player):
		return null

	var stats = player.get("stats")

	if stats == null:
		return null

	var book = stats.get("book")
	return book if book is Bookstats else null


func _catalog() -> WordDatabases:
	var book := _player_book()
	return book.word_database if book != null else null


func _screen() -> Vector2:
	return get_viewport().get_visible_rect().size


func _on_viewport_resized() -> void:
	var delta := layout.update_screen(_screen())
	_update_background()
	if is_instance_valid(player):
		player.global_position += delta
	if is_instance_valid(director):
		for enemy in director.enemies:
			if is_instance_valid(enemy):
				enemy.global_position += delta
	if is_instance_valid(gold_label):
		gold_label.position = Vector2(_screen().x * 0.02, _screen().y * 0.13)
	_redraw()


func _redraw() -> void:
	if is_instance_valid(hud):
		hud.queue_redraw()


func _on_deck_queue_changed() -> void:
	## Picking cards: the player chants while a card is selected.
	if not is_instance_valid(player):
		return

	var resting := "idle" if deck.queue.is_empty() else "chant"
	player.call("set_rest_animation", resting)
	player.call("play_animation", resting)


# ---------------------------------------------------------------
# INPUT
# ---------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if director == null:
		return

	if director.phase == BattleDirector.Phase.ENDED:
		if _is_key_press(event, KEY_R):
			get_tree().reload_current_scene()
		return

	if shop != null or not director.can_act():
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


func _process(_delta: float) -> void:
	## The run is over: a new run starts from the first fight.
	if (
		director != null
		and not _run_ended
		and director.phase == BattleDirector.Phase.ENDED
	):
		_run_ended = true
		GameManager.end_run()


func _is_key_press(event: InputEvent, keycode: Key) -> bool:
	return (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == keycode
	)
