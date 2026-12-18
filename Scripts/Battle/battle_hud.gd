class_name BattleHud
extends Node2D

## Draws the battle screen: grid, hearts, hand, queue and cooldowns.
## The level turns parts of it on or off. It reads data, it never changes it.

const DEFAULT_MAX_HP := 10
const ENEMY_HEART_SIZE := 10.0
const ENEMY_HEART_GAP := 2.0

const GRID_CELL_SCENE := preload("res://Scene/grid_cell.tscn")
const HEART_COLOR := Color(0.9, 0.2, 0.3)
const HEART_EMPTY := Color(0.2, 0.2, 0.2)

var grid: BattleGrid
var deck: Deck
var layout: LevelLayout
var player: Node2D
var enemies: Array[Node2D] = []

# Short flashes drawn over attacked grid cells.
var _flashes: Dictionary = {}
var _cell_nodes: Array[GridCell] = []

# Parts to draw. The tutorial turns some of them off.
var banner_text := ""
var show_hand := true
var show_hand_stats := true
var show_queue := true
var show_cooldowns := true
var show_boss_hearts := true


func _process(delta: float) -> void:
	_ensure_cells()
	if _flashes.is_empty():
		return
	var expired: Array = []
	for idx in _flashes.keys():
		var f: Dictionary = _flashes[idx]
		f["remaining"] = float(f["remaining"]) - delta
		if float(f["remaining"]) <= 0.0:
			expired.append(idx)
	for idx in expired:
		_flashes.erase(idx)
	queue_redraw()


func _draw() -> void:
	if grid == null or layout == null:
		return
	if not banner_text.is_empty():
		_draw_banner()
	_draw_grid()
	if show_boss_hearts:
		_draw_boss_hearts()
	_draw_enemy_hearts()
	_draw_player_hearts()
	if deck != null and show_hand:
		_draw_hand()
	if deck != null and show_queue:
		_draw_queue()
	if deck != null and show_cooldowns:
		_draw_cooldowns()


# ---------------------------------------------------------------
# PARTS
# ---------------------------------------------------------------
func _draw_banner() -> void:
	var vp := layout.screen
	var font := ThemeDB.fallback_font
	var title_size := clampi(int(vp.y * 0.032), 12, 22)
	var rect := Rect2(Vector2(vp.x * 0.05, vp.y * 0.03), Vector2(vp.x * 0.9, vp.y * 0.08))
	draw_rect(rect, Color(0.1, 0.1, 0.15, 0.85), true)
	draw_rect(rect, Color(0.4, 0.6, 1.0), false, 2.5)
	var text_pos := rect.position + Vector2(10, rect.size.y * 0.65)
	draw_string(font, text_pos, banner_text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 20, title_size, Color.WHITE)


func flash_cell(index: int, color: Color = Color(1, 0.3, 0.3, 0.55), duration: float = 0.35) -> void:
	if grid == null or not grid.is_inside(index):
		return
	_flashes[index] = {"color": color, "remaining": duration, "duration": duration}
	queue_redraw()


func _ensure_cells() -> void:
	## One GridCell scene instance per cell, created on demand.
	if grid == null:
		return
	if _cell_nodes.size() == grid.size():
		return
	for cell in _cell_nodes:
		if is_instance_valid(cell):
			cell.queue_free()
	_cell_nodes.clear()
	for i in grid.size():
		var cell: GridCell = GRID_CELL_SCENE.instantiate()
		cell.name = "GridCell%d" % i
		add_child(cell)
		_cell_nodes.append(cell)


func _draw_grid() -> void:
	# Faint range highlights: player chanting range and enemy attack range.
	var highlights := _collect_range_highlights()
	_ensure_cells()
	for i in _cell_nodes.size():
		var cell := _cell_nodes[i]
		if not is_instance_valid(cell):
			continue
		var rect := layout.cell_rect(i)
		cell.position = rect.position
		cell.cell_size = rect.size
		cell.cell_index = i
		cell.occupied = grid.occupant_at(i) != null
		cell.highlight_color = highlights.get(i, Color(0, 0, 0, 0))
		if _flashes.has(i):
			var f: Dictionary = _flashes[i]
			var dur := float(f["duration"])
			var alpha := 1.0
			if dur > 0.0:
				alpha = clampf(float(f["remaining"]) / dur, 0.0, 1.0)
			var c: Color = f["color"]
			cell.flash_color = Color(c.r, c.g, c.b, c.a * alpha)
		else:
			cell.flash_color = Color(0, 0, 0, 0)


func _collect_range_highlights() -> Dictionary:
	## Cells to tint faintly: blue for the player's chanting range, red for an
	## enemy's planned attack range. Built fresh each draw; never mutates state.
	var highlights: Dictionary = {}
	if grid == null:
		return highlights
	# Player chanting range.
	if is_instance_valid(player) and deck != null and not deck.queue.is_empty():
		var player_index := int(player.get("current_cell_index"))
		var facing := int(player.get("facing_direction"))
		if facing != 0:
			for tile in deck.queue:
				if tile == null:
					continue
				var range_distance := int(tile.get("range_distance"))
				if tile.is_single_target():
					## Single: show only the n-th cell (where n is the range).
					var idx := player_index + facing * range_distance
					if grid.is_inside(idx) and not highlights.has(idx):
						highlights[idx] = Color(0.3, 0.6, 1.0, 0.18)
				else:
					## Straight or zone: show the whole range line.
					_add_range_line(highlights, player_index, facing, range_distance, Color(0.3, 0.6, 1.0, 0.18))
	# Enemy planned attack ranges.
	for enemy in enemies:
		if not is_instance_valid(enemy):
			continue
		if str(enemy.get("planned_action")) != "ATTACK":
			continue
		var enemy_index := int(enemy.get("current_cell_index"))
		var facing := int(enemy.get("facing_direction"))
		if facing == 0:
			continue
		var is_boss := "boss_size" in enemy and int(enemy.get("boss_size")) > 1
		var max_range := 0
		if is_boss:
			var boss_size := maxi(1, int(enemy.get("boss_size")))
			var attack_type := str(enemy.get("planned_attack_type"))
			match attack_type:
				"ATTACK_QUICK":
					max_range = 2
				"ATTACK_HEAVY":
					max_range = 3
				"ATTACK_AREA":
					max_range = boss_size + 2
				_:
					max_range = 2
			var edge := enemy_index if facing < 0 else enemy_index + boss_size - 1
			_add_range_line(highlights, edge, facing, max_range, Color(1.0, 0.35, 0.35, 0.18))
		else:
			var stats = enemy.get("stats")
			if stats == null:
				continue
			max_range = int(stats.range_right) if facing > 0 else int(stats.range_left)
			if str(stats.get("attack_scope")) == "single":
				var idx := enemy_index + facing * max_range
				if grid.is_inside(idx) and not highlights.has(idx):
					highlights[idx] = Color(1.0, 0.35, 0.35, 0.18)
			else:
				_add_range_line(highlights, enemy_index, facing, max_range, Color(1.0, 0.35, 0.35, 0.18))
	return highlights


func _add_range_line(highlights: Dictionary, start: int, facing: int, max_range: int, color: Color) -> void:
	## Paints a straight line of cells in one direction; skips already-tinted cells.
	if max_range <= 0 or facing == 0 or grid == null:
		return
	for d in range(1, max_range + 1):
		var idx := start + (facing * d)
		if grid.is_inside(idx) and not highlights.has(idx):
			highlights[idx] = color


func _draw_boss_hearts() -> void:
	var boss := _boss()
	if boss == null:
		return
	var hp := int(boss.get("health"))
	var center_x := layout.screen.x / 2.0
	var top_y := layout.screen.y * layout.boss_hearts_y
	var size := layout.screen.y * layout.boss_heart_size
	var gap := layout.screen.y * layout.boss_heart_gap
	_draw_hearts(hp, _get_max_hp(boss, hp), center_x, top_y, size, gap, HEART_COLOR)


func _draw_enemy_hearts() -> void:
	var boss := _boss()
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy == boss:
			continue
		var hp := int(enemy.get("health"))
		var head := enemy.global_position + Vector2(0, -layout.actor_head_offset() - ENEMY_HEART_SIZE - 2.0)
		_draw_hearts(hp, _get_max_hp(enemy, hp), head.x, head.y, ENEMY_HEART_SIZE, ENEMY_HEART_GAP, HEART_COLOR)


func _draw_player_hearts() -> void:
	if not is_instance_valid(player):
		return
	var hp := int(player.get("health"))
	var center_x := layout.screen.x / 2.0
	var top_y := layout.screen.y * layout.player_hearts_y
	var size := layout.screen.y * layout.player_heart_size
	var gap := layout.screen.y * layout.player_heart_gap
	_draw_hearts(hp, _get_max_hp(player, hp), center_x, top_y, size, gap, HEART_COLOR)


func _draw_hand() -> void:
	var font := ThemeDB.fallback_font
	for i in deck.hand.size():
		var tile := deck.hand[i]
		var rect := layout.hand_rect(i)
		var font_size := _font_for(rect)
		draw_rect(rect, tile.tile_color, true)
		draw_rect(rect, Color.WHITE, false, 2.0)
		var name_y := 0.25 if show_hand_stats else 0.5
		var name_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * name_y)
		draw_string(font, name_pos, tile.tile_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.86, 16, Color.WHITE)
		if not show_hand_stats:
			continue
		var left := rect.position.x + rect.size.x * 0.08
		var width := rect.size.x * 0.84
		var small := maxi(font_size - 3, 8)
		# Type line under the name.
		#if tile.word_type != "":
			#draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.30), tile.word_type, HORIZONTAL_ALIGNMENT_LEFT, width, small, Color(0.95, 0.85, 0.5))
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.46), "Damage : " + str(tile.damage), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		var scope_text := "Zone"
		if tile.is_straight_target():
			scope_text = "Straight"
		elif tile.is_single_target():
			scope_text = "Single"
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.67), "Range : " + str(tile.range_distance) + "  (" + scope_text + ")", HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.90), "CD : " + str(tile.cooldown_max), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		# Description at the bottom, clipped to the card width.
		#if tile.word_desc != "":
			#draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.90), tile.word_desc, HORIZONTAL_ALIGNMENT_LEFT, width, small, Color(0.75, 0.75, 0.75))
	if not deck.draw_pile.is_empty():
		var text_pos := Vector2(layout.screen.x * layout.hand_x, layout.screen.y * (layout.hand_y + LevelLayout.HAND_ROWS * layout.hand_step))
		draw_string(font, text_pos, "Deck : " + str(deck.draw_pile.size()), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)


func _draw_queue() -> void:
	var font := ThemeDB.fallback_font
	for i in deck.queue.size():
		var tile := deck.queue[i]
		var rect := layout.queue_rect(i)
		draw_rect(rect, tile.tile_color, true)
		draw_rect(rect, Color.YELLOW, false, 2.0)
		var scope_letter := "ZO"
		if tile.is_straight_target():
			scope_letter = "ST"
		elif tile.is_single_target():
			scope_letter = "SI"
		var text_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.65)
		draw_string(font, text_pos, tile.tile_name + " " + scope_letter, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.84, _font_for(rect), Color.WHITE)


func _draw_cooldowns() -> void:
	var font := ThemeDB.fallback_font
	for i in deck.cooldowns.size():
		var tile := deck.cooldowns[i]
		var rect := layout.cooldown_rect(i)
		var font_size := _font_for(rect)
		draw_rect(rect, tile.tile_color.darkened(0.6), true)
		draw_rect(rect, Color.DARK_GRAY, false, 2.0)
		var text_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.4)
		draw_string(font, text_pos, tile.tile_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.84, font_size, Color.LIGHT_GRAY)
		var cd_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.85)
		draw_string(font, cd_pos, "CD: " + str(tile.current_cooldown), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size + 2, Color.YELLOW)


# ---------------------------------------------------------------
# HELPERS
# ---------------------------------------------------------------
func _draw_hearts(hp: int, max_hp: int, center_x: float, top_y: float, heart_size: float, gap: float, color: Color) -> void:
	## 1 heart = 2 PV. Full heart, half heart, or empty heart.
	var heart_count := ceili(max_hp / 2.0)
	if heart_count <= 0:
		return
	var total_width := heart_count * heart_size + (heart_count - 1) * gap
	var start_x := center_x - total_width / 2.0
	for i in heart_count:
		var pos := Vector2(start_x + i * (heart_size + gap), top_y)
		var heart_rect := Rect2(pos, Vector2(heart_size, heart_size))
		var hp_in_heart := clampi(hp - i * 2, 0, 2)
		draw_rect(heart_rect, HEART_EMPTY, true)
		if hp_in_heart == 2:
			draw_rect(heart_rect, color, true)
		elif hp_in_heart == 1:
			draw_rect(Rect2(pos, Vector2(heart_size / 2.0, heart_size)), color, true)
		draw_rect(heart_rect, Color.WHITE, false, 1.0)


func _get_max_hp(actor: Node, current_hp: int) -> int:
	var max_hp = actor.get("max_health")
	if max_hp != null:
		return maxi(1, int(max_hp))
	# No max_health property: read the max from the actor's stats.
	var stats = actor.get("stats")
	if stats != null:
		for key in ["hp", "pv_max"]:
			var value = stats.get(key)
			if value != null and int(value) > 0:
				return int(value)
	return maxi(current_hp, DEFAULT_MAX_HP)


func _boss() -> Node2D:
	for enemy in enemies:
		if is_instance_valid(enemy) and "boss_size" in enemy and int(enemy.get("boss_size")) > 1:
			return enemy
	return null


func _font_for(tile: Rect2) -> int:
	return clampi(int(tile.size.y * 0.2), 8, 16)
