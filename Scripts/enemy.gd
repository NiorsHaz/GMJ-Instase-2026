extends Node2D
@export var stats: EnemyStats
@onready var animation: AnimatedSprite2D = $animation
var current_cell_index: int = -1
var health: int = 0
var current_stun: int = 0
var facing_direction: int = 1:
	set(value):
		facing_direction = value
		update_facing_visual()
var planned_action: String = "NONE"

func _ready() -> void:
	if stats == null:
		push_warning("EnemyStats has not been assigned to this enemy.")
		return
	health = stats.hp
	current_stun = stats.stun
	if stats.animations != null:
		animation.sprite_frames = stats.animations
		if animation.sprite_frames.has_animation("idle"):
			animation.play("idle")
	update_facing_visual()

func update_facing_visual() -> void:
	if animation:
		animation.flip_h = (facing_direction > 0)

func setup_position(target_position: Vector2, cell_index: int, _grid_size: int = 0) -> void:
	global_position = Vector2(target_position.x, target_position.y)
	current_cell_index = cell_index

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
		"ATTACK":
			print(stats.name, " attaque à distance !")
			if player.has_method("take_damage"):
				var player_index = int(player.get("current_cell_index"))
				var max_range = stats.range_right if facing_direction == 1 else stats.range_left
				var in_range := AttackResolver.in_range(current_cell_index, GridOccupancy.actor_size(self), facing_direction, player_index, 1, max_range)
				if in_range:
					var dmg := attack_damage()
					player.call("take_damage", dmg)
					print("Touché ! Le joueur subit ", dmg, " dégâts à distance.")
				else:
					print("L'ennemi a frappé dans le vide (joueur hors de portée).")
		"MOVE":
			var player_index = int(player.get("current_cell_index"))
			move_toward_player(grid, player_index)

func plan_next_action(player: Node2D) -> void:
	HitFlash.stop_blink(animation)
	if health <= 0 or not is_instance_valid(player):
		planned_action = "NONE"
		return
	var player_index = int(player.get("current_cell_index"))
	var target_facing = 1 if player_index > current_cell_index else -1
	if facing_direction != target_facing:
		planned_action = "TURN"
		print(stats.name, " prépare de se retourner au prochain tour.")
		return
	if can_attack_player(player_index):
		planned_action = "ATTACK"
		HitFlash.start_blink(animation)
		print(stats.name, " prépare une attaque !")
		return
	planned_action = "MOVE"
	print(stats.name, " prépare d'avancer.")

func move_toward_player(grid: BattleGrid, _player_index: int) -> void:
	var target_index := current_cell_index + facing_direction
	if not grid.is_inside(target_index):
		return
	if not grid.is_free(target_index):
		print(stats.name, " ne peut pas avancer (case occupée).")
		return
	grid.vacate(current_cell_index)
	grid.occupy(target_index, self)
	current_cell_index = target_index
	global_position = grid.actor_position(target_index)

func attack_damage() -> int:
	## Damage used by the prepared ATTACK action.
	if stats == null:
		return 1
	return maxi(1, stats.damage)


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health < 0:
		health = 0
	print(stats.name, " HP: ", health, "/", stats.hp)
	Vfx.hit(get_parent(), global_position, Color.WHITE)
	Vfx.damage_number(get_parent(), global_position + Vector2(0, -88), amount, Color.YELLOW)
	var p := get_parent()
	var hud = p.get("hud") if p != null else null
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

func can_attack_player(player_cell_index: int) -> bool:
	var max_range = stats.range_right if facing_direction == 1 else stats.range_left
	return AttackResolver.in_range(current_cell_index, GridOccupancy.actor_size(self), facing_direction, player_cell_index, 1, max_range)

func die() -> void:
	Vfx.death(get_parent(), global_position, Color(0.9, 0.25, 0.3), 1.4)
	print(stats.name, " est vaincu !")
	queue_free()
