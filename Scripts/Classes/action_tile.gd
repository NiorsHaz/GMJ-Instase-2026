class_name ActionTile extends RefCounted
var tile_name: String
var tile_color: Color
var damage: int
var range_distance: int
var attack_scope: String = "zone"
var cooldown_max: int
var current_cooldown: int = 0
var word_type: String = ""
var word_desc: String = ""

func _init(p_name: String,p_color: Color,p_damage: int,p_range: int,p_cooldown: int,p_type: String = "",p_desc: String = "",p_scope: String = "zone") -> void:
	tile_name = p_name
	tile_color = p_color
	damage = p_damage
	range_distance = p_range
	if p_range <= 1:
		attack_scope = "straight"
	else:
		attack_scope = p_scope
	cooldown_max = p_cooldown
	current_cooldown = 0
	word_type = p_type
	word_desc = p_desc

func start_cooldown() -> void:
	current_cooldown = cooldown_max

func is_straight_target() -> bool:
	## Hits the closest enemy in front of the range line.
	## Range 1 is always a straight attack.
	return range_distance <= 1 or attack_scope == "straight"

func is_single_target() -> bool:
	## Hits the enemy on the n-th cell, where n is the range.
	## Range 1 is always straight, so single is not allowed.
	return range_distance > 1 and attack_scope == "single"

func is_zone_target() -> bool:
	## Range 1 is always straight, so zone is not allowed.
	return range_distance > 1 and attack_scope == "zone"

func tick_cooldown() -> bool:
	if current_cooldown > 0:
		current_cooldown -= 1
		if current_cooldown == 0:
			return true
	return false
