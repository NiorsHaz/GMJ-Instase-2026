class_name ImpactRing
extends ColorRect

## Expanding ring, drawn by a shader on a plain ColorRect.
## The shader gets a "progress" value from 0 to 1 from this script.

const LIFETIME := 0.35

const SHADER_CODE := """
shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform vec4 ring_color : source_color = vec4(1.0, 0.85, 0.4, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float thickness : hint_range(0.01, 0.5) = 0.08;

void fragment() {
	vec2 centered = UV * 2.0 - 1.0;
	float dist = length(centered);
	float radius = mix(0.15, 1.0, progress);
	float band = 1.0 - smoothstep(0.0, thickness, abs(dist - radius));
	float fade = pow(1.0 - progress, 1.6);
	COLOR = vec4(ring_color.rgb, band * fade * ring_color.a);
}
"""

var _age := 0.0
var _material: ShaderMaterial = null


static func spawn(parent: Node, at: Vector2, ring_color: Color, diameter: float = 54.0) -> ImpactRing:
	if parent == null:
		return null
	var ring := ImpactRing.new()
	ring.color = Color.WHITE
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.z_index = 25
	parent.add_child(ring)
	ring.size = Vector2(diameter, diameter)
	ring.global_position = at - ring.size / 2.0
	ring._setup_material(ring_color)
	return ring


func _setup_material(ring_color: Color) -> void:
	var shader := Shader.new()
	shader.code = SHADER_CODE
	_material = ShaderMaterial.new()
	_material.shader = shader
	material = _material
	_material.set_shader_parameter("ring_color", ring_color)
	_material.set_shader_parameter("progress", 0.0)


func _process(delta: float) -> void:
	_age += delta
	var t := clampf(_age / LIFETIME, 0.0, 1.0)
	if _material != null:
		_material.set_shader_parameter("progress", t)
	if _age >= LIFETIME:
		queue_free()
