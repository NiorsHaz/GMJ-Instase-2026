class_name LevelLayout
extends RefCounted

## Screen-ratio geometry of a combat level.
## Every position and size here is a ratio of the screen, so the layout
## scales with the window. Change the values to move a part of the screen.

# Grid
var grid_y: float = 0.805
var cell_count: int = 6
var cell_width: float = 82.0
var cell_height: float = 32.0

# Hand: columns on the right. A card beyond HAND_ROWS starts a new column.
const HAND_ROWS := 5
var hand_x: float = 0.82
var hand_y: float = 0.221
var hand_tile: float = 0.105
var hand_step: float = 0.131
var hand_w: float = 0.16
var hand_square: bool = false
var hand_margin: float = 0.01

# Queue: small column above the first cell
var queue_x: float = 0.26
var queue_y: float = 0.422
var queue_tile: float = 0.045
var queue_step: float = 0.05

# Cooldown: column on the left
var cooldown_x: float = 0.022
var cooldown_y: float = 0.275
var cooldown_tile: float = 0.088
var cooldown_step: float = 0.099

# Boss hearts: top center
var boss_hearts_y: float = 0.115
var boss_heart_size: float = 0.032
var boss_heart_gap: float = 0.008

# Player hearts: bottom center
var player_hearts_y: float = 0.92
var player_heart_size: float = 0.062
var player_heart_gap: float = 0.007

# Actors
var actor_height: float = 100.0

var screen: Vector2 = Vector2(1152, 648)


func update_screen(new_size: Vector2) -> Vector2:
	## Resizes the layout and returns how far the grid origin moved.
	var old_origin := grid_origin()
	screen = new_size
	return grid_origin() - old_origin


func grid_origin() -> Vector2:
	return Vector2((screen.x - cell_count * cell_width) / 2.0, screen.y * grid_y)


func cell_rect(index: int) -> Rect2:
	var pos := Vector2(grid_origin().x + index * cell_width, grid_origin().y)
	return Rect2(pos, Vector2(cell_width, cell_height))


func actor_offset(cells_wide: int = 1) -> Vector2:
	return Vector2(cell_width * cells_wide / 2.0, -actor_height / 2.0)


func actor_head_offset() -> float:
	return actor_height / 2.0


func actor_position(index: int, cells_wide: int = 1) -> Vector2:
	return grid_origin() + Vector2(index * cell_width, 0.0) + actor_offset(cells_wide)


func column_rect(i: int, x_ratio: float, y_ratio: float, tile_ratio: float, step_ratio: float) -> Rect2:
	var tile := screen.y * tile_ratio
	var pos := Vector2(screen.x * x_ratio, screen.y * y_ratio + i * screen.y * step_ratio)
	return Rect2(pos, Vector2(tile, tile))


func hand_rect(i: int) -> Rect2:
	## The card columns always stay inside the screen, whatever the window size.
	var row := i % HAND_ROWS
	var column := int(i / HAND_ROWS)
	var rect: Rect2
	if hand_square:
		var x_ratio := hand_x - column * (hand_tile + hand_margin)
		rect = column_rect(row, x_ratio, hand_y, hand_tile, hand_step)
	else:
		var pos := Vector2(screen.x * (hand_x - column * (hand_w + hand_margin * 2.0)), screen.y * hand_y + row * screen.y * hand_step)
		rect = Rect2(pos, Vector2(screen.x * hand_w, screen.y * hand_tile))
	return _keep_on_screen(rect)


func _keep_on_screen(rect: Rect2) -> Rect2:
	var margin := screen.y * hand_margin
	var max_x := maxf(margin, screen.x - rect.size.x - margin)
	rect.position.x = clampf(rect.position.x, margin, max_x)
	return rect


func queue_rect(i: int) -> Rect2:
	return column_rect(i, queue_x, queue_y, queue_tile, queue_step)


func cooldown_rect(i: int) -> Rect2:
	return column_rect(i, cooldown_x, cooldown_y, cooldown_tile, cooldown_step)
