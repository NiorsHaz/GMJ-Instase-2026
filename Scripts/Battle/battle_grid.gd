class_name BattleGrid
extends RefCounted

## Who stands on each combat cell. Cell positions come from LevelLayout,
## so the screen geometry has one owner only.

var layout: LevelLayout = null
var _cells: Array[Node] = []


func build(count: int) -> void:
	_cells.clear()
	_cells.resize(count)


func size() -> int:
	return _cells.size()


func is_inside(index: int) -> bool:
	return index >= 0 and index < _cells.size()


func occupant_at(index: int) -> Node:
	if not is_inside(index):
		return null
	var actor = _cells[index]
	# A dead actor can stay on a cell until the next sync. Check that it is
	# still valid before any type check, or Godot reports a freed instance.
	if not is_instance_valid(actor):
		return null
	return actor as Node


func is_free(index: int) -> bool:
	return is_inside(index) and occupant_at(index) == null


func occupy(index: int, actor: Node) -> void:
	if is_inside(index):
		_cells[index] = actor


func vacate(index: int) -> void:
	if is_inside(index):
		_cells[index] = null


func actor_position(index: int, cells_wide: int = 1) -> Vector2:
	## Pixel position of an actor that stands on this cell.
	return layout.actor_position(index, cells_wide)

func can_actor_occupy(index: int, cells_wide: int, actor: Node) -> bool:
	for i in range(cells_wide):
		var target_index := index + i

		if not is_inside(target_index):
			return false

		var occupant := occupant_at(target_index)

		if occupant != null and occupant != actor:
			return false

	return true
