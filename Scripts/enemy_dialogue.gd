extends Resource
class_name EnemyDialogue

@export var before_combat: Array[String] = []
@export var on_move: Array[String] = []
@export var on_attack: Array[String] = []
@export var on_death: Array[String] = []


func get_line(event: String) -> String:
	var lines: Array[String] = []

	match event:
		"before_combat":
			lines = before_combat

		"move":
			lines = on_move

		"attack":
			lines = on_attack

		"death":
			lines = on_death

	if lines.is_empty():
		return ""

	return lines.pick_random()
