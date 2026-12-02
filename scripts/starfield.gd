extends Control
class_name Starfield
## Stable screen-space parallax starfield. Drifts with ship velocity (never empties),
## with a soft nebula gradient and a few glowing hero stars.

var track_target: Node2D
var _t := 0.0
var _off := Vector2.ZERO

const LAYERS := [
	{"count": 130, "par": 0.05, "smin": 0.5, "smax": 1.4, "alpha": 0.65},
	{"count": 70, "par": 0.18, "smin": 0.9, "smax": 2.2, "alpha": 0.85},
	{"count": 34, "par": 0.45, "smin": 1.3, "smax": 3.2, "alpha": 1.0},
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	# Drift only from velocity (subtle), so the field never slides away or empties.
	if track_target and track_target is Node2D:
		_off += (track_target as Node2D).velocity * delta
	queue_redraw()

func _draw() -> void:
	var sz := size
	if sz.x < 1 or sz.y < 1:
		return
	# Nebula gradient (two soft radial blooms).
	draw_circle(Vector2(sz.x * 0.25, sz.y * 0.3), sz.x * 0.6, Color(0.10, 0.08, 0.22, 0.35))
	draw_circle(Vector2(sz.x * 0.8, sz.y * 0.75), sz.x * 0.5, Color(0.05, 0.10, 0.20, 0.30))
	for li in LAYERS.size():
		var L: Dictionary = LAYERS[li]
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + li * 77
		var par: float = L.par
		var off := -_off * par
		for i in int(L.count):
			var bx := rng.randf() * sz.x
			var by := rng.randf() * sz.y
			var tw := 0.6 + 0.4 * sin(_t * rng.randf_range(0.5, 1.6) + i)
			var x := fposmod(bx + off.x, sz.x)
			var y := fposmod(by + off.y, sz.y)
			var r: float = rng.randf_range(L.smin, L.smax)
			var a: float = L.alpha * (0.4 + 0.6 * tw)
			var tint := rng.randf()
			var base := Color(0.85, 0.9, 1.0)
			if tint > 0.92:
				base = Color(1.0, 0.83, 0.45)
			elif tint > 0.84:
				base = Color(0.6, 0.75, 1.0)
			draw_circle(Vector2(x, y), r + 1.2, Color(base.r, base.g, base.b, 0.06 * a))
			draw_circle(Vector2(x, y), r, Color(base.r, base.g, base.b, a))
	# Hero stars with glow.
	for li in 3:
		var L: Dictionary = LAYERS[li]
		var rng := RandomNumberGenerator.new()
		rng.seed = 500 + li
		var par: float = L.par
		var off := -_off * par
		for i in 3:
			var bx := rng.randf() * sz.x
			var by := rng.randf() * sz.y
			var x := fposmod(bx + off.x, sz.x)
			var y := fposmod(by + off.y, sz.y)
			var tw := 0.6 + 0.4 * sin(_t * 0.8 + i + li)
			var base := Color(0.9, 0.94, 1.0)
			if i == 0:
				base = Color(1.0, 0.85, 0.5)
			draw_circle(Vector2(x, y), 12, Color(base.r, base.g, base.b, 0.08 * tw))
			draw_circle(Vector2(x, y), 5, Color(base.r, base.g, base.b, 0.25 * tw))
			draw_circle(Vector2(x, y), 2.2, Color(base.r, base.g, base.b, 0.95 * tw))