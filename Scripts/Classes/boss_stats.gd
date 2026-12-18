extends Resource
class_name BossStats

@export_group("Identity")
@export var name: String = "Boss"

@export_group("Phases")
@export var phases: Array[BossPhaseStats] = []

@export_group("General")
@export var boss_size: int = 2
