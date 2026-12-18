extends Resource
class_name EnemyStats

@export_group("Identity")
@export var name: String = "Enemy"

@export_group("Combat")
@export var hp: int = 4
@export var stun: int = 0
@export var damage: int = 1

@export_group("Movement")
@export var move_distance: int = 1

@export_group("Attack")
@export var range_left: int = 1
@export var range_right: int = 1
@export var attack_cooldown: int = 0

@export_group("Behavior")
@export var behavior: EnemyBehavior

@export_group("Dialogue")
@export var dialogue: EnemyDialogue

@export_group("Visuals")
@export var animations: SpriteFrames
