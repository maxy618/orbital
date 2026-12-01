extends Node2D
class_name Robot
## Top-down exploration robot. Responsive direct movement with a little
## smoothing; faces travel direction. Input supplied by the surface scene.

const SPEED := 430.0
const ACCEL := 2600.0

var velocity := Vector2.ZERO
var input_dir := Vector2.ZERO
var _face := 0.0
var _t := 0.0

func _physics_process(delta: float) -> void:
	_t += delta
	var target := input_dir.normalized() * SPEED if input_dir.length() > 0.05 else Vector2.ZERO
	velocity = velocity.move_toward(target, ACCEL * delta)
	global_position += velocity * delta
	if velocity.length() > 20.0:
		_face = lerp_angle(_face, velocity.angle(), minf(1.0, delta * 12.0))
	queue_redraw()

func _draw() -> void:
	# Compact survey robot: rounded body, cyan visor, little treads.
	var bob := sin(_t * 6.0) * minf(velocity.length() / SPEED, 1.0) * 1.5
	draw_circle(Vector2(0, 6), 20, Color(0, 0, 0, 0.35))
	draw_circle(Vector2(0, bob), 18, Color("cfd8ea"))
	draw_circle(Vector2(0, bob), 18, Color("9fb0cc"))
	draw_circle(Vector2(0, bob), 14, Color("dfe7f5"))
	# Visor points toward facing.
	var dir := Vector2(cos(_face), sin(_face))
	draw_circle(dir * 6 + Vector2(0, bob), 6, Color("3ad6ff"))
	draw_circle(dir * 6 + Vector2(0, bob), 3, Color("e8fbff"))
	# Antenna.
	draw_line(Vector2(0, bob - 14), Vector2(0, bob - 24), Color("aab3c6"), 2.0)
	draw_circle(Vector2(0, bob - 26), 3, Color("ffd36b"))