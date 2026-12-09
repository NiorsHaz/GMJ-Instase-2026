class_name EndOverlay
extends CanvasLayer

## Fallback result screen, used when no result scene is set in the Inspector.

const RESTART_HINT := "R : restart"


static func show_result(parent: Node, player_won: bool) -> void:
	if parent == null:
		return
	var overlay := EndOverlay.new()
	overlay.layer = 100
	overlay._build(player_won)
	parent.add_child(overlay)


func _build(player_won: bool) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var label := Label.new()
	label.text = ("VICTORY" if player_won else "GAME OVER") + "\n\n" + RESTART_HINT
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 48)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
