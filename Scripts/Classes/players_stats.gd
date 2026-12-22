class_name PlayersStats extends Resource

@export_group("player_stats")
@export var pv_max := 10
@export var pv := 10
@export var stunt := 5
@export var left_range := 0
@export var right_range := 0
@export var res_fire: int = 1
@export var res_water: int = 10
@export var res_light: int = 0
@export var gold = 0
@export var icon : Texture2D
@export var animations : SpriteFrames
@export var book : Bookstats
@export var name : String

@export_group("Showcase")
## False keeps the character in the showcase, but it cannot be chosen yet.
@export var unlock : bool = true
## Optional detail image shown when the character is clicked (for example an ID card).
@export var card : Texture2D
