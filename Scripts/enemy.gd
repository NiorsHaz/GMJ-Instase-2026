
extends Node2D
class_name Enemy

signal dialogue_requested(line: String, event: String)

@export var stats: EnemyStats

@onready var animation: AnimatedSprite2D = $animation
@onready var action_timer: Timer = $ActionTimer

@export var action_interval: float = 2.0

var target_grid: BattleGrid
var target_player: Node2D

var ai: EnemyAI

var current_cell_index: int = -1
var health: int = 0
var max_health: int = 0
var current_stun: int = 0

var attack_cooldown_remaining: int = 0

var facing_direction: int = 1:
	set(value):
		facing_direction = value
		update_facing_visual()

var planned_action: String = "NONE"


func _ready() -> void:
	action_timer.wait_time = action_interval
	action_timer.one_shot = false
	action_timer.timeout.connect(_on_action_timer_timeout)

	if stats == null:
		push_warning("EnemyStats has not been assigned.")
		return

	ai = EnemyAI.new()

	max_health = maxi(1, stats.hp)
	health = max_health
	current_stun = stats.stun

	if stats.animations != null:
		animation.sprite_frames = stats.animations

		if animation.sprite_frames.has_animation("idle"):
			animation.play("idle")

	update_facing_visual()

# --------------------------------------------------
# INITIALIZATION
# --------------------------------------------------

func setup_position(target_position: Vector2, cell_index: int, _grid_size: int = 0) -> void:
	global_position = target_position
	current_cell_index = cell_index


func begin_encounter() -> void:
	speak("before_combat")


# --------------------------------------------------
# VISUALS
# --------------------------------------------------

func update_facing_visual() -> void:
	if animation:
		animation.flip_h = facing_direction > 0


# --------------------------------------------------
# AI PLANNING
# --------------------------------------------------

func plan_next_action(player: Node2D) -> void:
	HitFlash.stop_blink(animation)

	if health <= 0 or not is_instance_valid(player):
		planned_action = "NONE"
		return

	if current_stun > 0:
		planned_action = "NONE"
		return

	# Attack cooldown: skip this enemy turn.
	if attack_cooldown_remaining > 0:
		attack_cooldown_remaining -= 1
		planned_action = "NONE"
		return

	if ai == null:
		planned_action = "NONE"
		return

	planned_action = ai.choose_action(self, player)

	if planned_action == "ATTACK":
		HitFlash.start_blink(animation)


# --------------------------------------------------
# ACTION EXECUTION
# --------------------------------------------------

func execute_prepared_action(grid: BattleGrid, player: Node2D) -> void:
	HitFlash.stop_blink(animation)

	if health <= 0 or not is_instance_valid(player):
		return

	if current_stun > 0:
		current_stun -= 1
		print(stats.name, " est étourdi !")
		return

	match planned_action:

		"TURN":
			facing_direction = -facing_direction
			print(stats.name, " se retourne !")

		"MOVE":
			move_toward_player(grid)
			speak("move")

		"RETREAT":
			move_away_from_player(grid)
			speak("move")

		"ATTACK":
			attack_player(player)

		"NONE":
			pass

	planned_action = "NONE"


# --------------------------------------------------
# MOVEMENT
# --------------------------------------------------

func move_toward_player(grid: BattleGrid) -> void:
	move_in_direction(grid, facing_direction)


func move_away_from_player(grid: BattleGrid) -> void:
	move_in_direction(grid, -facing_direction)


func move_in_direction(grid: BattleGrid, direction: int) -> void:
	var target_index := current_cell_index + direction

	if not grid.can_actor_occupy(target_index, 1, self):
		print(stats.name, " ne peut pas bouger (case occupée ou limite).")
		return

	grid.vacate(current_cell_index)

	current_cell_index = target_index

	grid.occupy(current_cell_index, self)

	global_position = grid.actor_position(current_cell_index)


# --------------------------------------------------
# ATTACK
# --------------------------------------------------

func attack_player(player: Node2D) -> void:
	speak("attack")

	var player_index: int = int(player.get("current_cell_index"))

	if not can_attack_player(player_index):
		print(stats.name, " attaque dans le vide.")
		return

	var damage: int = attack_damage()

	if player.has_method("take_damage"):
		player.call("take_damage", damage)

		print(stats.name, " inflige ", damage, " dégâts.")

		# Start cooldown after attacking.
		attack_cooldown_remaining = stats.attack_cooldown


func attack_damage() -> int:
	if stats == null:
		return 1

	return maxi(1, stats.damage)


func can_attack_player(player_cell_index: int) -> bool:
	if stats == null:
		return false

	var max_range: int = stats.range_right if facing_direction == 1 else stats.range_left

	return AttackResolver.in_range(
		current_cell_index,
		GridOccupancy.actor_size(self),
		facing_direction,
		player_cell_index,
		1,
		max_range
	)


# --------------------------------------------------
# DAMAGE
# --------------------------------------------------

func take_damage(amount: int) -> void:
	if health <= 0:
		return

	health -= amount
	health = maxi(0, health)

	print(stats.name, " HP: ", health, "/", max_health)

	Vfx.hit(get_parent(), global_position, Color.WHITE)

	Vfx.damage_number(
		get_parent(),
		global_position + Vector2(0, -88),
		amount,
		Color.YELLOW
	)

	var parent = get_parent()
	var hud = parent.get("hud") if parent != null else null

	if is_instance_valid(hud):
		hud.flash_cell(current_cell_index, Color(1.0, 0.8, 0.3, 0.5))

	if health <= 0:
		die()
		return

	HitFlash.flash(animation, Color.WHITE)

	if animation.sprite_frames.has_animation("hurt"):
		animation.play("hurt")
		await animation.animation_finished

	if health > 0 and animation.sprite_frames.has_animation("idle"):
		animation.play("idle")


# --------------------------------------------------
# DIALOGUE
# --------------------------------------------------

func speak(event: String) -> void:
	if stats == null or stats.dialogue == null:
		return

	var line: String = stats.dialogue.get_line(event)

	if line.is_empty():
		return

	dialogue_requested.emit(line, event)


# --------------------------------------------------
# DEATH
# --------------------------------------------------

func die() -> void:
	stop_action_timer()

	speak("death")

	Vfx.death(
		get_parent(),
		global_position,
		Color(0.9, 0.25, 0.3),
		1.4
	)

	print(stats.name, " est vaincu !")

	queue_free()
# --------------------------------------------------
# REAL-TIME ACTION TIMER
# --------------------------------------------------

func start_action_timer(grid: BattleGrid, player: Node2D) -> void:
	target_grid = grid
	target_player = player

	action_timer.wait_time = action_interval
	action_timer.start()


func stop_action_timer() -> void:
	action_timer.stop()


func _on_action_timer_timeout() -> void:
	if health <= 0:
		stop_action_timer()
		return

	if not is_instance_valid(target_player):
		stop_action_timer()
		return

	var director = get_parent().get_node_or_null("BattleDirector")

	if director == null:
		return

	director.request_enemy_action(self)
