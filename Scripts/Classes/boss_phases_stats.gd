extends Resource
class_name BossPhaseStats

@export_group("Combat")
@export var hp: int = 10
@export var stun: int = 0
@export var damage: int = 2

@export_group("Movement")
@export var move_distance: int = 1

@export_group("Attack")
@export var range_left: int = 1
@export var range_right: int = 1
@export var attack_cooldown: int = 0

@export_group("Dialogue")
@export var before_combat: String = ""
@export var on_move: String = ""
@export var on_attack: String = ""
@export var on_death: String = ""

@export_group("Visuals")
@export var animations: SpriteFrames
