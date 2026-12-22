extends TextureRect

@onready var shader : Material = get_material()
@onready var darkness : float = shader.get_shader_parameter("darkness")
@onready var initial_offset_scale : Vector2 = offset_transform_scale
@onready var initial_offset_position_ratio : Vector2 = offset_transform_position_ratio

@export var resource : PlayersStats

func _ready() -> void:
	if resource == null:
		push_warning("No PlayerStats assigned to %s" % name)
		return
	print(resource.name, " - ", resource.pv_max)
	self.name = resource.name

func _on_mouse_entered() -> void:
	darkness = 0
	shader.set_shader_parameter("darkness", darkness)
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "offset_transform_position_ratio", Vector2(0.0,0.0), 0.4)
	tween.parallel().tween_property(self, "offset_transform_scale", Vector2(1,1), 0.4)
	

func _on_mouse_exited() -> void:
	darkness = 0.5
	shader.set_shader_parameter("darkness", darkness)
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "offset_transform_position_ratio", initial_offset_position_ratio, 0.4)
	tween.parallel().tween_property(self, "offset_transform_scale", initial_offset_scale, 0.4)
