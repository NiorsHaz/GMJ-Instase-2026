extends Node2D
@export var stats: PlayersStats 
@onready var animation: AnimatedSprite2D = $animation

## Breathing is a small scale pulse, added in code on top of the sprite.
const BREATH_SCALE := Vector2(1.01, 1.03)
const BREATH_TIME := 1.2
const DOWNED_ANIMATIONS := ["hurt", "die"]

var current_cell_index: int = 0
var health : int = 10
var max_health : int = 10
var facing_direction: int = 1:
	set(value):
		facing_direction = value
		update_facing_visual()
var is_invulnerable_this_turn: bool = false
## Animation played when no other animation is needed, for example after a hit.
var rest_animation := "idle"

var _base_scale := Vector2.ONE
var _breath_tween: Tween = null
var _current_animation := ""


func _ready() -> void:
	if stats != null:
		max_health = maxi(1, stats.pv_max)
		health = max_health
	if animation.sprite_frames == null and stats != null:
		animation.sprite_frames = stats.animations
	_base_scale = animation.scale
	play_animation("idle")
	update_facing_visual()


# ---------------------------------------------------------------
# ANIMATIONS
# ---------------------------------------------------------------
func play_animation(anim_name: String) -> void:
	## Plays a scene animation and keeps the breathing pulse, except on hurt and die.
	if not has_animation(anim_name):
		return
	if anim_name == _current_animation and animation.is_playing():
		return
	if _current_animation == "die":
		return
	if _current_animation == "hurt" and animation.is_playing() and not is_downed_animation(anim_name):
		return
	_current_animation = anim_name
	animation.play(anim_name)
	if is_downed_animation(anim_name):
		_stop_breathing()
	else:
		_start_breathing()


func current_animation() -> String:
	return _current_animation


func set_rest_animation(anim_name: String) -> void:
	## The animation the player goes back to after hurt, for example chant.
	rest_animation = anim_name


func has_animation(anim_name: String) -> bool:
	return animation.sprite_frames != null and animation.sprite_frames.has_animation(anim_name)


func is_downed_animation(anim_name: String) -> bool:
	return DOWNED_ANIMATIONS.has(anim_name)


func _start_breathing() -> void:
	if _breath_tween != null and _breath_tween.is_valid():
		return
	animation.scale = _base_scale
	_breath_tween = create_tween().set_loops()
	_breath_tween.tween_property(animation, "scale", _base_scale * BREATH_SCALE, BREATH_TIME)
	_breath_tween.tween_property(animation, "scale", _base_scale, BREATH_TIME)
	_breath_tween.set_trans(Tween.TRANS_SINE)
	_breath_tween.set_ease(Tween.EASE_IN_OUT)


func _stop_breathing() -> void:
	if _breath_tween != null and _breath_tween.is_valid():
		_breath_tween.kill()
	_breath_tween = null
	animation.scale = _base_scale


func flip_direction() -> void:
	facing_direction = -facing_direction


func update_facing_visual() -> void:
	if animation:
		animation.flip_h = (facing_direction < 0)


func setup_position(target_position: Vector2, new_index: int = -1) -> void:
	global_position = Vector2(target_position.x, target_position.y)
	if new_index >= 0:
		current_cell_index = new_index


func move_to(target_position: Vector2, new_index: int) -> void:
	current_cell_index = new_index
	global_position = target_position


func take_damage(amount: int) -> void:
	health -= amount
	if health < 0:
		health = 0
	HitFlash.flash(animation, Color.RED)
	Vfx.hit(get_parent(), global_position + Vector2(0, -30), Color(0.95, 0.35, 0.35), 1.2)
	Vfx.damage_number(get_parent(), global_position + Vector2(0, -88), amount, Color(1.0, 0.5, 0.5))
	var p := get_parent()
	var hud = p.get("hud") if p != null else null
	if is_instance_valid(hud):
		hud.flash_cell(current_cell_index, Color(0.95, 0.3, 0.3, 0.55))
	print("Player HP: ", health)
	if health <= 0:
		print("Player defeated!")
		play_animation("die")
		return
	play_animation("hurt")
	await animation.animation_finished
	if is_instance_valid(animation) and health > 0:
		play_animation(rest_animation if has_animation(rest_animation) else "idle")
