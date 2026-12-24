
extends Node2D

signal health_changed(current: int, max_hp: int)
signal phase_changed(phase: int)

@export var stats: BossStats

@onready var animation: AnimatedSprite2D = get_node_or_null("animation")
@onready var action_timer: Timer = $ActionTimer

@export var action_interval: float = 2.0

var target_grid: BattleGrid
var target_player: Node2D

var boss_size: int = 2
var current_cell_index: int = -1

var health: int = 10
var max_health: int = 10
var current_stun: int = 0

var current_phase: int = 0
var current_phase_stats: BossPhaseStats

var _turn_counter: int = 0
var _turns_since_attack: int = 0

var facing_direction: int = -1:
	set(value):
		facing_direction = value
		update_facing_visual()

var planned_action: String = "NONE"
var planned_attack_type: String = "ATTACK_QUICK"


# --------------------------------------------------
# INITIALIZATION
# --------------------------------------------------

func _ready() -> void:
	action_timer.wait_time = action_interval
	action_timer.one_shot = false
	action_timer.timeout.connect(_on_action_timer_timeout)
	if stats == null:
		push_error("BossStats n'est pas assigné.")
		return

	if stats.phases.is_empty():
		push_error("BossStats ne contient aucune phase.")
		return

	boss_size = stats.boss_size

	update_facing_visual()
	load_phase(0)

	print(stats.name, " initialisé.")

# --------------------------------------------------
# PHASE MANAGEMENT
# --------------------------------------------------

func load_phase(phase_index: int) -> void:
	if stats == null:
		return

	if phase_index < 0 or phase_index >= stats.phases.size():
		return

	current_phase = phase_index
	current_phase_stats = stats.phases[current_phase]

	if current_phase_stats == null:
		push_error("BossPhaseStats invalide.")
		return

	health = current_phase_stats.hp
	max_health = current_phase_stats.hp
	current_stun = current_phase_stats.stun

	_turn_counter = 0
	_turns_since_attack = 0
	planned_action = "NONE"

	HitFlash.stop_blink(animation)

	# Change the spritesheet for this phase.
	if animation != null and current_phase_stats.animations != null:
		animation.sprite_frames = current_phase_stats.animations

		if animation.sprite_frames.has_animation("idle"):
			animation.play("idle")

	health_changed.emit(health, max_health)
	phase_changed.emit(current_phase)

	print(
		stats.name,
		" - Phase ",
		current_phase + 1,
		" : ",
		health,
		" PV"
	)

	print(get_dialogue_before_combat())


func change_phase() -> void:
	var next_phase := current_phase + 1

	if next_phase >= stats.phases.size():
		die()
		return

	print(get_dialogue_death())

	load_phase(next_phase)


# --------------------------------------------------
# PHASE DATA
# --------------------------------------------------

func get_dialogue_before_combat() -> String:
	return current_phase_stats.before_combat


func get_dialogue_movement() -> String:
	return current_phase_stats.on_move


func get_dialogue_attack() -> String:
	return current_phase_stats.on_attack


func get_dialogue_death() -> String:
	return current_phase_stats.on_death


func get_phase_damage() -> int:
	return current_phase_stats.damage


func get_movement_distance() -> int:
	return current_phase_stats.move_distance


func get_attack_range() -> int:
	if facing_direction < 0:
		return current_phase_stats.range_left

	return current_phase_stats.range_right


# --------------------------------------------------
# POSITION
# --------------------------------------------------

func update_facing_visual() -> void:
	if animation:
		animation.flip_h = facing_direction < 0


func setup_position(
	target_position: Vector2,
	start_cell_index: int,
	grid_cells_count: int
) -> void:
	current_cell_index = start_cell_index

	if current_cell_index + boss_size > grid_cells_count:
		current_cell_index = grid_cells_count - boss_size

	global_position = target_position

	print("Boss positionné à l'index : ", current_cell_index)


# --------------------------------------------------
# ACTION PLANNING
# --------------------------------------------------

func plan_next_action(player: Node2D) -> void:
	HitFlash.stop_blink(animation)

	if health <= 0 or current_phase_stats == null:
		planned_action = "NONE"
		return

	if not is_instance_valid(player):
		planned_action = "NONE"
		return

	_turn_counter += 1
	_turns_since_attack += 1

	var player_index := int(player.get("current_cell_index"))

	var target_facing := 1

	if player_index < current_cell_index:
		target_facing = -1

	# Turn toward the player.
	if facing_direction != target_facing:
		if not is_player_in_boss_range(player_index):
			planned_action = "TURN"
			return

	# Attack when the player is in range and cooldown is ready.
	if can_attack_player(player_index):
		var cooldown := current_phase_stats.attack_cooldown + 1

		if _turns_since_attack >= cooldown:
			planned_action = "ATTACK"
			planned_attack_type = "ATTACK_QUICK"

			HitFlash.start_blink(animation)

			print("Boss planifie : ATTACK")
			return

	planned_action = "MOVE"

	print("Boss planifie : MOVE")


# --------------------------------------------------
# ACTION EXECUTION
# --------------------------------------------------

func execute_prepared_action(
	grid: BattleGrid,
	player: Node2D
) -> void:
	if health <= 0 or current_phase_stats == null:
		return

	if not is_instance_valid(player):
		return

	if current_stun > 0:
		current_stun -= 1
		print(stats.name, " est étourdi !")
		return

	match planned_action:
		"TURN":
			facing_direction = -facing_direction
			print("Boss se retourne.")

		"ATTACK":
			execute_boss_attack(player, planned_attack_type)

		"MOVE":
			move_toward_player(grid)

		_:
			pass

	planned_action = "NONE"


# --------------------------------------------------
# ATTACK
# --------------------------------------------------

func execute_boss_attack(
	player: Node2D,
	_attack_type: String
) -> void:
	HitFlash.stop_blink(animation)

	if not is_instance_valid(player):
		return

	var player_index := int(player.get("current_cell_index"))

	if not can_attack_player(player_index):
		print("Joueur hors de portée.")
		return

	var damage := get_phase_damage()

	print(get_dialogue_attack())

	player.call("take_damage", damage)

	_turns_since_attack = 0

	print("Boss inflige ", damage, " dégâts.")


func is_player_in_range(
	player_index: int,
	max_range: int
) -> bool:
	return AttackResolver.in_range(
		current_cell_index,
		boss_size,
		facing_direction,
		player_index,
		1,
		max_range
	)


func can_attack_player(player_cell_index: int) -> bool:
	return is_player_in_range(
		player_cell_index,
		get_attack_range()
	)


func is_player_in_boss_range(player_index: int) -> bool:
	return (
		player_index >= current_cell_index
		and player_index < current_cell_index + boss_size
	)


# --------------------------------------------------
# MOVEMENT
# --------------------------------------------------

func move_toward_player(grid: BattleGrid) -> void:
	var movement_distance := get_movement_distance()

	for step in range(movement_distance):
		var next_index := current_cell_index + facing_direction

		if not grid.can_actor_occupy(next_index, boss_size, self):
			print("Boss bloqué par un occupant.")
			break

		# Release old cells.
		for i in range(boss_size):
			grid.vacate(current_cell_index + i)

		current_cell_index = next_index

		# Occupy new cells.
		for i in range(boss_size):
			grid.occupy(current_cell_index + i, self)

		global_position = grid.actor_position(current_cell_index, boss_size)

		print(get_dialogue_movement())

	print("Boss position finale : ", current_cell_index)
# --------------------------------------------------
# DAMAGE
# --------------------------------------------------

func take_damage(amount: int) -> void:
	if health <= 0:
		return

	health -= amount

	if health < 0:
		health = 0

	health_changed.emit(health, max_health)

	HitFlash.flash(animation, Color.WHITE)

	Vfx.hit(
		get_parent(),
		global_position,
		Color(1.0, 0.75, 0.3),
		1.8
	)

	Vfx.damage_number(
		get_parent(),
		global_position + Vector2(0, -185),
		amount,
		Color(1.0, 0.85, 0.4),
		24
	)

	var parent := get_parent()
	var hud = parent.get("hud") if parent != null else null

	if is_instance_valid(hud):
		for i in range(boss_size):
			hud.flash_cell(
				current_cell_index + i,
				Color(1.0, 0.8, 0.3, 0.5)
			)

	print(
		stats.name,
		" subit ",
		amount,
		" dégâts. PV restants : ",
		health
	)

	if health <= 0:
		change_phase()


# --------------------------------------------------
# FINAL DEATH
# --------------------------------------------------

func die() -> void:
	stop_action_timer()

	print(get_dialogue_death())

	Vfx.death(
		get_parent(),
		global_position,
		Color(1.0, 0.6, 0.2),
		2.6
	)

	print(stats.name, " vaincu ! VICTOIRE !")

	queue_free()

func start_action_timer(grid: BattleGrid, player: Node2D) -> void:
	target_grid = grid
	target_player = player

	plan_next_action(target_player)

	action_timer.wait_time = action_interval
	action_timer.start()


func stop_action_timer() -> void:
	action_timer.stop()


func _on_action_timer_timeout() -> void:
	if health <= 0:
		stop_action_timer()
		return

	if not is_instance_valid(target_grid):
		stop_action_timer()
		return

	if not is_instance_valid(target_player):
		stop_action_timer()
		return

	execute_prepared_action(target_grid, target_player)

	if health > 0:
		plan_next_action(target_player)
