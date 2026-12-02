extends Node2D
class_name Ship
## Player ship with inertial flight, gravity, and braking.
## Input is supplied by the scene (touch): desired thrust direction + brake.

signal speed_changed(speed: float)

const THRUST_ACCEL := 1100.0
const MAX_SPEED := 1500.0
const ROT_SPEED := 6.5        # rad/s toward target
const BRAKE_DAMP := 5.0       # exponential damping when braking
const PASSIVE_DRAG := 0.06    # very light space drag for control feel

var velocity := Vector2.ZERO
var input_dir := Vector2.ZERO   # desired facing / thrust (world space)
var thrusting := false
var braking := false

var gravity_bodies: Array = []  # [{node: Node2D, gm: float, radius: float}]

var _speed_mult := 1.0
var _thrust_mult := 1.0
var _handling_mult := 1.0
var _glow: Sprite2D

func _ready() -> void:
	var st: Dictionary = Game.active_ship_stats()
	_speed_mult = float(st.get("speed", 1.0))
	_thrust_mult = float(st.get("thrust", 1.0))
	_handling_mult = float(st.get("handling", 1.0))
	_glow = Glow.make(Color(0.4, 0.8, 1.0, 0.95), 62.0)
	_glow.position = Vector2(0, 24)
	_glow.visible = false
	add_child(_glow)

var _face_angle := -PI / 2.0
var _engine_flicker := 0.0

func _draw() -> void:
	# Sleek arrow ship, nose pointing up (local -Y).
	var hull := PackedVector2Array([
		Vector2(0, -48), Vector2(28, 30), Vector2(11, 20),
		Vector2(0, 28), Vector2(-11, 20), Vector2(-28, 30)
	])
	draw_colored_polygon(hull, Color("f2f6ff"))
	draw_polyline(_closed(hull), Color("3ad6ff"), 3.0)
	# Cockpit.
	draw_circle(Vector2(0, -8), 8, Color("3ad6ff"))
	draw_circle(Vector2(0, -8), 4, Color("e8fbff"))
	# Engine glow when thrusting.
	if thrusting:
		var f := 0.7 + 0.3 * sin(_engine_flicker)
		var flame := PackedVector2Array([Vector2(-11, 26), Vector2(11, 26), Vector2(0, 56 * f + 26)])
		draw_colored_polygon(flame, Color(1.0, 0.7, 0.2, 0.95))
		draw_circle(Vector2(0, 30), 14 * f, Color(0.4, 0.8, 1.0, 0.4))

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if out.size() > 0:
		out.append(out[0])
	return out

func _physics_process(delta: float) -> void:
	_engine_flicker += delta * 30.0
	if _glow:
		_glow.visible = thrusting
		if thrusting:
			var f := 0.8 + 0.2 * sin(_engine_flicker)
			_glow.scale = Vector2.ONE * (40.0 * 2.0 / 128.0) * f
	queue_redraw()
	# Gravity from all bodies.
	for b in gravity_bodies:
		var body: Node2D = b.node
		if not is_instance_valid(body):
			continue
		var to := body.global_position - global_position
		var r := to.length()
		if r > 0.001 and r < 20000.0:
			var a: float = float(b.gm) / (r * r)
			velocity += to.normalized() * a * delta

	# Braking overrides thrust.
	if braking:
		velocity *= exp(-BRAKE_DAMP * delta)
		thrusting = false
	elif input_dir.length() > 0.08:
		thrusting = true
		var dir := input_dir.normalized()
		_face_angle = _rotate_toward(_face_angle, dir.angle(), ROT_SPEED * _handling_mult * delta)
		velocity += dir * THRUST_ACCEL * _thrust_mult * delta
	else:
		thrusting = false

	# Light passive drag so the ship is controllable but still drifts.
	velocity *= (1.0 - PASSIVE_DRAG * delta)

	if velocity.length() > MAX_SPEED * _speed_mult:
		velocity = velocity.normalized() * MAX_SPEED * _speed_mult

	global_position += velocity * delta
	rotation = _face_angle + PI / 2.0
	speed_changed.emit(velocity.length())

func _rotate_toward(from: float, to: float, max_step: float) -> float:
	var diff := wrapf(to - from, -PI, PI)
	if absf(diff) <= max_step:
		return to
	return from + signf(diff) * max_step

func set_input(dir: Vector2, is_braking: bool) -> void:
	input_dir = dir
	braking = is_braking