extends Node2D
class_name Planet
## A planet: draws itself with a lit crescent and exposes gravity + landing data.

@export var planet_radius := 260.0
@export var base_color := Color("2a6cff")
@export var accent_color := Color("7c5cff")
@export var gm := 9.0e9           # gravitational parameter (tuned for gameplay)
@export var atmosphere := 900.0   # atmosphere thickness (world units)
@export var seed_value := 1

var _bands: Array = []

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in 7:
		_bands.append({
			"y": rng.randf_range(-1.0, 1.0),
			"h": rng.randf_range(0.04, 0.14),
			"c": base_color.lerp(accent_color, rng.randf()),
			"a": rng.randf_range(0.15, 0.4),
		})
	queue_redraw()

func _draw() -> void:
	var r := planet_radius
	# Atmosphere glow.
	for i in 6:
		var gr := r + atmosphere * (1.0 - i / 6.0)
		draw_circle(Vector2.ZERO, gr, Color(accent_color.r, accent_color.g, accent_color.b, 0.03))
	# Body.
	draw_circle(Vector2.ZERO, r, base_color.darkened(0.25))
	# Bands (clipped roughly by drawing within radius).
	for b in _bands:
		var y: float = b.y * r
		var half := sqrt(maxf(r * r - y * y, 0.0))
		var h: float = b.h * r
		draw_rect(Rect2(-half, y - h * 0.5, half * 2.0, h), Color(b.c.r, b.c.g, b.c.b, b.a))
	# Terminator shading (crescent): overlay dark on the lower-right.
	draw_circle(Vector2(r * 0.28, r * 0.28), r * 0.98, Color(0, 0, 0, 0.35))
	# Rim light.
	draw_arc(Vector2.ZERO, r - 2.0, -PI * 0.9, -PI * 0.1, 48, Color(accent_color.r, accent_color.g, accent_color.b, 0.8), 3.0)

func gravity_at(world_point: Vector2) -> Vector2:
	var to := global_position - world_point
	var d := to.length()
	if d < 0.001:
		return Vector2.ZERO
	return to.normalized() * (gm / (d * d))

func altitude_at(world_point: Vector2) -> float:
	return (world_point - global_position).length() - planet_radius