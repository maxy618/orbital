extends Control
class_name Starfield
## Infinite parallax starfield drawn relative to a tracked world position.

var track_target: Node2D
var _t := 0.0

const LAYERS := [
	{"count": 90, "par": 0.08, "smin": 0.6, "smax": 1.5, "alpha": 0.7},
	{"count": 55, "par": 0.22, "smin": 1.0, "smax": 2.2, "alpha": 0.9},
	{"count": 26, "par": 0.5, "smin": 1.4, "smax": 3.2, "alpha": 1.0},
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(true)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var sz := size
	var cam := track_target.global_position if track_target else Vector2.ZERO
	for li in LAYERS.size():
		var L: Dictionary = LAYERS[li]
		var rng := RandomNumberGenerator.new()
		rng.seed = 1000 + li * 77
		var par: float = L.par
		var off: Vector2 = -cam * par
		for i in int(L.count):
			var bx := rng.randf() * sz.x
			var by := rng.randf() * sz.y
			var tw := 0.6 + 0.4 * sin(_t * rng.randf_range(0.5, 1.6) + i)
			var x := fposmod(bx + off.x, sz.x)
			var y := fposmod(by + off.y, sz.y)
			var r: float = rng.randf_range(L.smin, L.smax)
			var a: float = L.alpha * (0.4 + 0.6 * tw)
			draw_circle(Vector2(x, y), r + 1.2, Color(0.6, 0.75, 1.0, 0.05 * a))
			draw_circle(Vector2(x, y), r, Color(0.85, 0.9, 1.0, a))