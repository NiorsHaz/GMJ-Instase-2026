class_name AttackResolver
extends RefCounted

## Shared helpers for attack range checks.
## Attacker and target are described by their cell index, size, and facing.


static func attacker_edge(attacker_index: int, attacker_size: int, facing: int) -> int:
	## The cell of the attacker that the range is measured from.
	if facing == 1:
		return attacker_index + attacker_size - 1
	return attacker_index


static func cell_distance(attacker_index: int, attacker_size: int, facing: int, cell: int) -> int:
	## Distance from the attacker edge to a cell. Negative means behind the attacker.
	if facing == 1:
		return cell - attacker_edge(attacker_index, attacker_size, facing)
	return attacker_edge(attacker_index, attacker_size, facing) - cell


static func in_range(attacker_index: int, attacker_size: int, facing: int, target_index: int, target_size: int, max_range: int) -> bool:
	## True if any cell of the target is in front of the attacker within max_range.
	for i in target_size:
		var cell := target_index + i
		var distance := cell_distance(attacker_index, attacker_size, facing, cell)
		if distance > 0 and distance <= max_range:
			return true
	return false


static func nearest_distance(attacker_index: int, attacker_size: int, facing: int, target_index: int, target_size: int, max_range: int) -> int:
	## Smallest in-range distance to the target, or -1 if out of range.
	var best := -1
	for i in target_size:
		var cell := target_index + i
		var distance := cell_distance(attacker_index, attacker_size, facing, cell)
		if distance > 0 and distance <= max_range:
			if best == -1 or distance < best:
				best = distance
	return best