extends Node2D

signal health_changed(current: int, max_hp: int)

@export var stats: EnemyStats
@export var boss_size: int = 2
@onready var animation: AnimatedSprite2D = get_node_or_null("animation")
var current_cell_index: int = -1
var health: int = 10
var max_health: int = 20
var current_stun: int = 0
var _turn_counter: int = 0
var facing_direction: int = -1:
	set(value):
		facing_direction = value
		update_facing_visual()
var planned_action: String = "NONE"
var planned_attack_type: String = "ATTACK_QUICK"

func _ready() -> void:
	if stats == null:
		push_warning("BossStats n'est pas assigné. Utilisation des stats par défaut.")
		health = 20
	else:
		health = stats.hp
		max_health = stats.hp
		current_stun = stats.stun
		if stats.animations != null and animation != null:
			animation.sprite_frames = stats.animations
			if animation.sprite_frames.has_animation("idle"):
				animation.play("idle")
	update_facing_visual()
	print(stats.name if stats else "Boss", " initialisé avec ", health, " PV.")

func update_facing_visual() -> void:
	if animation:
		animation.flip_h = (facing_direction < 0)

func setup_position(target_position: Vector2, start_cell_index: int, grid_cells_count: int) -> void:
	current_cell_index = start_cell_index
	if current_cell_index + boss_size > grid_cells_count:
		current_cell_index = grid_cells_count - boss_size
	global_position = Vector2(target_position.x, target_position.y)
	print("Boss positionné à l'index : ", current_cell_index)

func execute_prepared_action(grid: BattleGrid, player: Node2D) -> void:
	if health <= 0 or not is_instance_valid(player):
		print("Boss : Action ignorée (mort ou joueur invalide).")
		return
	if current_stun > 0:
		current_stun -= 1
		print(stats.name if stats else "Boss", " est étourdi !")
		return
	print("Boss exécute l'action préparée : ", planned_action)
	match planned_action:
		"TURN":
			facing_direction = -facing_direction
			print("Le Boss se retourne ! Nouvelle direction : ", facing_direction)
		"ATTACK":
			execute_boss_attack(player, planned_attack_type)
		"MOVE":
			var player_index = int(player.get("current_cell_index"))
			move_toward_player(grid, player_index)

func plan_next_action(player: Node2D) -> void:
	HitFlash.stop_blink(animation)
	if health <= 0 or not is_instance_valid(player):
		planned_action = "NONE"
		return
	_turn_counter += 1
	var player_index = int(player.get("current_cell_index"))
	var target_facing = 1 if player_index > current_cell_index else -1
	if facing_direction != target_facing and not is_player_in_boss_range(player_index):
		planned_action = "TURN"
		print("Boss planifie : TURN")
		return
	# A fixed, less aggressive pattern: attack only every other turn.
	if can_attack_player(player_index) and (_turn_counter % 2 == 0):
		planned_action = "ATTACK"
		HitFlash.start_blink(animation)
		var attacks = ["ATTACK_QUICK", "ATTACK_QUICK", "ATTACK_HEAVY"]
		planned_attack_type = attacks[int(_turn_counter / 2) % attacks.size()]
		print("Boss planifie : ATTACK (", planned_attack_type, ")")
		return
	planned_action = "MOVE"
	print("Boss planifie : MOVE")

func execute_boss_attack(player: Node2D, attack_type: String) -> void:
	HitFlash.stop_blink(animation)
	var player_index = int(player.get("current_cell_index"))
	var base_dmg := 2
	if stats != null and stats.damage > 0:
		base_dmg = stats.damage
	match attack_type:
		"ATTACK_QUICK":
			print("Boss utilise Tir Rapide (Portée 1-2) !")
			if is_player_in_range(player_index, 2):
				player.call("take_damage", base_dmg)
				print("-> Le joueur subit ", base_dmg, " dégâts.")
		"ATTACK_HEAVY":
			print("Boss utilise Canon Lourd (Portée 3) !")
			if is_player_in_range(player_index, 3):
				player.call("take_damage", base_dmg + 1)
				print("-> Le joueur subit ", base_dmg + 1, " dégâts lourds !")
		"ATTACK_AREA":
			print("Boss utilise Onde de Choc Globale !")
			if abs(player_index - current_cell_index) <= boss_size + 2:
				player.call("take_damage", base_dmg)
				print("-> Le joueur est touché par l'onde de choc à distance.")

func is_player_in_range(player_index: int, max_range: int) -> bool:
	var boss_left = current_cell_index
	var boss_right = current_cell_index + boss_size - 1
	var distance_left = boss_left - player_index
	var distance_right = player_index - boss_right
	if facing_direction == -1 and distance_left > 0 and distance_left <= max_range:
		return true
	if facing_direction == 1 and distance_right > 0 and distance_right <= max_range:
		return true
	return false

func can_attack_player(player_cell_index: int) -> bool:
	return is_player_in_range(player_cell_index, 2)

func is_player_in_boss_range(player_index: int) -> bool:
	return player_index >= current_cell_index and player_index < current_cell_index + boss_size

func move_toward_player(grid: BattleGrid, _player_index: int) -> void:
	var next_index := current_cell_index + facing_direction
	if next_index < 0 or next_index + boss_size > grid.size():
		print("Boss bloqué : bord de grille atteint.")
		return
	var edge_index := next_index if facing_direction < 0 else next_index + boss_size - 1
	var edge_occupant := grid.occupant_at(edge_index)
	if edge_occupant != null and edge_occupant != self:
		print("Boss bloqué par un occupant sur la case : ", edge_index)
		return
	for i in boss_size:
		grid.vacate(current_cell_index + i)
	current_cell_index = next_index
	for i in boss_size:
		grid.occupy(current_cell_index + i, self)
	global_position = grid.actor_position(current_cell_index, boss_size)
	print("Boss s'est déplacé vers la case index : ", current_cell_index)

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health < 0:
		health = 0
	health_changed.emit(health, max_health)
	HitFlash.flash(animation, Color.WHITE)
	Vfx.hit(get_parent(), global_position, Color(1.0, 0.75, 0.3), 1.8)
	Vfx.damage_number(get_parent(), global_position + Vector2(0, -185), amount, Color(1.0, 0.85, 0.4), 24)
	print("Boss subit ", amount, " dégâts. PV restants : ", health)
	if health <= 0:
		die()

func die() -> void:
	Vfx.death(get_parent(), global_position, Color(1.0, 0.6, 0.2), 2.6)
	print("Boss vaincu ! VICTOIRE !")
	queue_free()
