class_name Vfx
extends RefCounted

## One entry point for battle effects. Each effect builds itself from code,
## so the game needs no extra image files.


static func hit(parent: Node, at: Vector2, color: Color = Color.WHITE, strength: float = 1.0) -> void:
	if not _can_spawn(parent):
		return
	ImpactRing.spawn(parent, at, color, 48.0 * strength)
	HitSpark.spawn(parent, at, color, strength)


static func damage_number(parent: Node, at: Vector2, amount: int, color: Color = Color.YELLOW, font_size: int = -1) -> void:
	## font_size -1 = size follows the damage value.
	if not _can_spawn(parent):
		return
	var size := font_size if font_size > 0 else 18 + mini(amount * 4, 16)
	FloatingText.spawn(parent, at, str(amount), color, size)


static func death(parent: Node, at: Vector2, color: Color = Color(0.9, 0.25, 0.3), strength: float = 1.6) -> void:
	if not _can_spawn(parent):
		return
	ImpactRing.spawn(parent, at, color, 54.0 * strength)
	HitSpark.spawn(parent, at, color, strength)


static func _can_spawn(parent: Node) -> bool:
	return parent != null and is_instance_valid(parent) and parent.is_inside_tree()
