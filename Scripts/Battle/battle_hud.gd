class_name BattleHud
extends Node2D

## Draws the battle screen: grid, hearts, hand, queue and cooldowns.
## The level turns parts of it on or off. It reads data, it never changes it.

const DEFAULT_MAX_HP := 10
const ENEMY_HEART_SIZE := 10.0
const ENEMY_HEART_GAP := 2.0

const GRID_FILL := Color(0.15, 0.15, 0.2)
const GRID_BORDER := Color(0.4, 0.4, 0.5)
const HEART_COLOR := Color(0.9, 0.2, 0.3)
const HEART_EMPTY := Color(0.2, 0.2, 0.2)

var grid: BattleGrid
var deck: Deck
var layout: LevelLayout
var player: Node2D
var enemies: Array[Node2D] = []

# Parts to draw. The tutorial turns some of them off.
var banner_text := ""
var show_hand := true
var show_hand_stats := true
var show_queue := true
var show_cooldowns := true
var show_boss_hearts := true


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


func _draw_grid() -> void:
	var font := ThemeDB.fallback_font
	for i in grid.size():
		var rect := layout.cell_rect(i)
		var border_thickness := 2.0
		if grid.occupant_at(i) != null:
			border_thickness = 3.5
		draw_rect(rect, GRID_FILL, true)
		draw_rect(rect, GRID_BORDER, false, border_thickness)
		var number_pos := rect.position + Vector2(5, 18)
		draw_string(font, number_pos, str(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.3))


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
		var name_y := 0.12 if show_hand_stats else 0.5
		var name_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * name_y)
		draw_string(font, name_pos, tile.tile_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.84, font_size, Color.WHITE)
		if not show_hand_stats:
			continue
		var left := rect.position.x + rect.size.x * 0.08
		var width := rect.size.x * 0.84
		var small := maxi(font_size - 3, 8)
		# Type line under the name.
		if tile.word_type != "":
			draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.28), tile.word_type, HORIZONTAL_ALIGNMENT_LEFT, width, small, Color(0.95, 0.85, 0.5))
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.40), "Damage : " + str(tile.damage), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.56), "Range : " + str(tile.range_distance), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.72), "CD : " + str(tile.cooldown_max), HORIZONTAL_ALIGNMENT_LEFT, width, font_size, Color.WHITE)
		# Description at the bottom, clipped to the card width.
		if tile.word_desc != "":
			draw_string(font, Vector2(left, rect.position.y + rect.size.y * 0.90), tile.word_desc, HORIZONTAL_ALIGNMENT_LEFT, width, small, Color(0.75, 0.75, 0.75))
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
		var text_pos := rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.65)
		draw_string(font, text_pos, tile.tile_name, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x * 0.84, _font_for(rect), Color.WHITE)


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
		return int(max_hp)
	return maxi(current_hp, DEFAULT_MAX_HP)


func _boss() -> Node2D:
	for enemy in enemies:
		if is_instance_valid(enemy) and "boss_size" in enemy and int(enemy.get("boss_size")) > 1:
			return enemy
	return null


func _font_for(tile: Rect2) -> int:
	return clampi(int(tile.size.y * 0.2), 8, 16)
