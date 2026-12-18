@tool
class_name GridCell
extends Node2D

## One cell of the battle grid. Every cell uses this scene.
## Change the export variables in res://Scene/grid_cell.tscn to change
## how all cells look: number text, texture, colors and sizes.
## When number_text is empty, the cell shows its index.
## The cell is a parallelogram: the top edge moves right by `cell_skew`.

@export var number_text: String = "":
	set(value):
		number_text = value
		queue_redraw()
@export var texture: Texture2D = null:
	set(value):
		texture = value
		queue_redraw()
@export var texture_color: Color = Color(0.72, 0.75, 0.82, 0.85):
	set(value):
		texture_color = value
		queue_redraw()
@export var fill_color: Color = Color(0.45, 0.5, 0.62, 0.18):
	set(value):
		fill_color = value
		queue_redraw()
@export var border_color: Color = Color(0.4, 0.4, 0.5, 0):
	set(value):
		border_color = value
		queue_redraw()
@export var border_width: float = 2.0:
	set(value):
		border_width = value
		queue_redraw()
@export var occupied_border_width: float = 3.5:
	set(value):
		occupied_border_width = value
		queue_redraw()
@export var number_color: Color = Color(1, 1, 1, 0.88):
	set(value):
		number_color = value
		queue_redraw()
@export var number_font_size: int = 26:
	set(value):
		number_font_size = value
		queue_redraw()
@export var number_offset: Vector2 = Vector2.ZERO:
	set(value):
		number_offset = value
		queue_redraw()
@export var cell_skew: float = 20.0:
	set(value):
		cell_skew = value
		queue_redraw()
@export var cell_gap: float = 10.0:
	set(value):
		cell_gap = value
		queue_redraw()

# State set by the battle HUD.
var cell_index: int = 0:
	set(value):
		cell_index = value
		queue_redraw()
var cell_size: Vector2 = Vector2(82, 32):
	set(value):
		cell_size = value
		queue_redraw()
var occupied: bool = false:
	set(value):
		occupied = value
		queue_redraw()
var highlight_color: Color = Color(0, 0, 0, 0):
	set(value):
		highlight_color = value
		queue_redraw()
var flash_color: Color = Color(0, 0, 0, 0):
	set(value):
		flash_color = value
		queue_redraw()


func _draw() -> void:
	var w := maxf(cell_size.x - cell_gap, 1.0)
	var h := maxf(cell_size.y, 1.0)
	# Clockwise: top edge shifted right by cell_skew, bottom edge at zero.
	var points := PackedVector2Array([
		Vector2(cell_skew, 0.0),
		Vector2(w + cell_skew, 0.0),
		Vector2(w, h),
		Vector2(0.0, h),
	])
	if fill_color.a > 0.0:
		draw_colored_polygon(points, fill_color)
	if texture != null:
		var uvs := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(1.0, 0.0),
			Vector2(1.0, 1.0),
			Vector2(0.0, 1.0),
		])
		var colors := PackedColorArray([texture_color, texture_color, texture_color, texture_color])
		draw_polygon(points, colors, uvs, texture)
	if highlight_color.a > 0.0:
		draw_colored_polygon(points, highlight_color)
	if border_color.a > 0.0:
		var width := occupied_border_width if occupied else border_width
		var outline := PackedVector2Array([points[0], points[1], points[2], points[3], points[0]])
		draw_polyline(outline, border_color, width, true)
	var text := number_text if not number_text.is_empty() else str(cell_index)
	if not text.is_empty():
		_draw_number(text, w, h)
	if flash_color.a > 0.0:
		draw_colored_polygon(points, flash_color)


func _draw_number(text: String, w: float, h: float) -> void:
	## Big number in the middle of the cell. It slants with the cell.
	var font := ThemeDB.fallback_font
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, number_font_size)
	var center := Vector2(w / 2.0 + cell_skew / 2.0, h / 2.0)
	var baseline := center.y + (font.get_ascent(number_font_size) - font.get_descent(number_font_size)) / 2.0
	var pos := Vector2(center.x - text_size.x / 2.0, baseline) + number_offset
	var shear := cell_skew / h
	draw_set_transform_matrix(
		Transform2D(Vector2(1, 0), Vector2(-shear, 1), Vector2(shear * center.y, 0))
	)
	draw_string(
		font,
		pos,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		number_font_size,
		number_color
	)
	draw_set_transform_matrix(Transform2D.IDENTITY)
