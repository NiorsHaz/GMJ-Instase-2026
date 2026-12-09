class_name HitSpark
extends Node2D

## Short burst of lines drawn by code. No texture needed.
## It animates itself and frees itself when done.

const LIFETIME := 0.25
const RAY_COUNT := 8

var color := Color.WHITE
var size := 1.0
var _age := 0.0
var _directions: Array[Vector2] = []


static func spawn(parent: Node, at: Vector2, spark_color: Color, spark_size: float = 1.0) -> HitSpark:
	if parent == null:
		return null
	var spark := HitSpark.new()
	spark.color = spark_color
	spark.size = maxf(0.2, spark_size)
	spark.z_index = 30
	parent.add_child(spark)
	spark.global_position = at
	return spark


func _ready() -> void:
	for i in RAY_COUNT:
		var angle := TAU * float(i) / float(RAY_COUNT) + randf_range(-0.2, 0.2)
		_directions.append(Vector2.RIGHT.rotated(angle))
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_age / LIFETIME, 0.0, 1.0)
	var reach := lerpf(6.0, 34.0, t) * size
	var alpha := 1.0 - t
	var width := maxf(1.0, 2.5 * (1.0 - t) * size)
	for dir in _directions:
		draw_line(dir * reach * 0.35, dir * reach, Color(color.r, color.g, color.b, alpha), width)
	draw_circle(Vector2.ZERO, lerpf(5.0, 0.0, t) * size, Color(1, 1, 1, alpha * 0.9))
