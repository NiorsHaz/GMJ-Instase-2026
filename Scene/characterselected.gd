@tool
extends TextureRect

## One character box in the showcase.
## Give it a PlayersStats resource and it shows the character art with the darken shader.
## No resource: the box removes itself. resource.unlock = false: the box stays, but is locked.

signal chosen(player: PlayersStats)

const DARKEN_SHADER := preload("res://Scripts/Shader/darken.gdshader")
const REST_DARKNESS := 0.5
const HOVER_TIME := 0.4
const LOCKED_MODULATE := Color(1, 1, 1, 0.45)

@export var resource : PlayersStats

var _shader : ShaderMaterial
var _rest_offset_scale : Vector2
var _rest_position_ratio : Vector2
var _darkness : float = REST_DARKNESS
var _tween : Tween
var _locked := false


func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("character_box")

	if resource == null:
		# No resource: the box does not exist.
		if not Engine.is_editor_hint():
			queue_free()
		return

	_locked = not resource.unlock

	# Art: the icon, else the first frame of the idle animation.
	if texture == null:
		if resource.icon != null:
			texture = resource.icon
		elif resource.animations != null and resource.animations.has_animation("idle"):
			texture = resource.animations.get_frame_texture("idle", 0)

	if not Engine.is_editor_hint() and not resource.name.is_empty():
		name = resource.name

	_rest_offset_scale = offset_transform_scale
	_rest_position_ratio = offset_transform_position_ratio

	_shader = material as ShaderMaterial
	if _shader == null:
		_shader = ShaderMaterial.new()
		_shader.shader = DARKEN_SHADER
		material = _shader
	_shader.set_shader_parameter("darkness", REST_DARKNESS)
	_darkness = REST_DARKNESS

	if _locked:
		modulate = LOCKED_MODULATE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return

	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	if Engine.is_editor_hint():
		return
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _gui_input(event: InputEvent) -> void:
	if _locked or resource == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		chosen.emit(resource)


func _on_mouse_entered() -> void:
	if _locked or resource == null:
		return
	_animate_to(0.0, Vector2.ZERO, Vector2.ONE)


func _on_mouse_exited() -> void:
	if _locked or resource == null:
		return
	_animate_to(REST_DARKNESS, _rest_position_ratio, _rest_offset_scale)


func _animate_to(target_darkness: float, target_ratio: Vector2, target_scale: Vector2) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "offset_transform_position_ratio", target_ratio, HOVER_TIME)
	_tween.parallel().tween_property(self, "offset_transform_scale", target_scale, HOVER_TIME)
	if _shader != null:
		_tween.parallel().tween_method(_set_darkness, _darkness, target_darkness, HOVER_TIME)
	_darkness = target_darkness


func _set_darkness(value: float) -> void:
	if _shader != null:
		_shader.set_shader_parameter("darkness", value)
