class_name FloatingText
extends Label

## Number that rises and fades, then frees itself.

const LIFETIME := 0.7
const RISE := 28.0


static func spawn(parent: Node, at: Vector2, text: String, text_color: Color, font_size: int = 20) -> FloatingText:
	if parent == null:
		return null
	var label := FloatingText.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 40
	parent.add_child(label)
	label.size = Vector2(90, 30)
	label.global_position = at - label.size / 2.0
	label.play()
	return label


func play() -> void:
	var start := global_position
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "global_position", start + Vector2(0, -RISE), LIFETIME)
	tween.tween_property(self, "modulate:a", 0.0, LIFETIME).set_delay(LIFETIME * 0.35)
	tween.chain().tween_callback(queue_free)
