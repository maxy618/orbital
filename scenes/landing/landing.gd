extends Control
## Full landing sim — player tilts the lander and fires the main engine.
## Real physics: gravity, thrust vector, atmospheric drag, wind, fuel, RCS.
## Touch: LEFT half drag = tilt, RIGHT half hold = main engine.

const ACCENT := Color("3ad6ff")
const GOLD := Color("ffd36b")
const TEXT := Color("e8eefc")
const RED := Color("ff5a5a")
const GREEN := Color("4fce7a")

# Tunables
const GRAV := 55.0
const THRUST := 175.0
const BURN := 16.0
const MAX_FUEL := 140.0
const MAX_TILT := 0.6          # rad (~34 deg)
const ROT_SPEED := 2.2         # rad/s toward target tilt
const RCS := 40.0              # lateral control accel
const SAFE_VY := 70.0
const SAFE_VX := 55.0
const SAFE_TILT := 0.25

var noise := FastNoiseLite.new()
var wind := FastNoiseLite.new()

var lx := 180.0
var ly := -720.0
var vx := 0.0
var vy := 130.0
var angle := 0.0
var fuel := 140.0
var state := "entry"
var _t := 0.0
var _shake := 0.0
var _result := false

var _tilt_input := 0.0
var _thrust := false
var _joy_active := false
var _joy_origin := Vector2.ZERO
var _joy_r := 120.0

var _dust: Array = []
var _sparks: Array = []
var _cx := 0.0
var _cy := 0.0
var _pad_half := 130.0
var _glow: Sprite2D
var _sun: Sprite2D

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	noise.seed = Game.current_planet_seed
	noise.frequency = 0.0035
	noise.fractal_octaves = 3
	wind.seed = Game.current_planet_seed + 5
	wind.frequency = 0.001
	_glow = Glow.make(Color(1.0, 0.6, 0.25, 0.95), 70.0)
	_glow.visible = false
	add_child(_glow)
	_sun = Glow.make(Color(1.0, 0.9, 0.7, 0.7), 160.0)
	add_child(_sun)
	AudioManager.stop_ambience()
	set_process(true)

func ground(wx: float) -> float:
	# Flat landing pad near x=0, rolling hills elsewhere.
	var pad := smoothstep(_pad_half, _pad_half + 220.0, absf(wx))
	return noise.get_noise_2d(wx * 0.5, 0.0) * 60.0 * pad

func _process(delta: float) -> void:
	_t += delta
	var vs := get_viewport_rect().size
	_cx = vs.x * 0.5
	_cy = vs.y * 0.42
	if _sun: _sun.position = Vector2(vs.x * 0.8, vs.y * 0.18)
	if _glow:
		_glow.visible = (state == "entry" or state == "descent")
		_glow.position = Vector2(_cx, _cy) + Vector2(sin(angle), -cos(angle)) * -34.0
		var gf := 0.9 + 0.1 * sin(_t * 30.0)
		var base_a := 1.0 if (_thrust and fuel > 0.0) else 0.35
		_glow.modulate.a = base_a
		_glow.scale = Vector2.ONE * (70.0 * 2.0 / 128.0) * (gf if _thrust else 0.7)
	if state == "landed" or state == "crashed":
		_shake = maxf(0.0, _shake - delta * 2.0)
		_upd(delta)
		if state == "crashed" and not _result:
			_result = true
			await get_tree().create_timer(1.5).timeout
			_reset()
		return

	# Tilt toward input.
	angle = move_toward(angle, _tilt_input * MAX_TILT, ROT_SPEED * delta)
	# Main engine.
	_thrust = _thrust and fuel > 0.0
	var ax := 0.0
	var ay := GRAV
	if _thrust:
		fuel = maxf(0.0, fuel - BURN * delta)
		var dir := Vector2(sin(angle), -cos(angle))
		ax += dir.x * THRUST
		ay += dir.y * THRUST
		if randf() < 0.9:
			var back := Vector2(sin(angle), -cos(angle)) * -26.0
			_sparks.append({"pos": Vector2(lx, ly) + back + Vector2(randf_range(-6, 6), 0), "vel": -dir * randf_range(150, 240) + Vector2(randf_range(-30, 30), 0), "t": 0.35, "color": Color(1.0, 0.7, 0.2)})
	# RCS lateral when tilting (helps fine control).
	ax += _tilt_input * RCS
	# Atmospheric drag + wind (stronger lower).
	var alt := ground(lx) - ly
	var atmo := clampf(1.0 - alt / 2200.0, 0.0, 1.0)
	if atmo > 0.05:
		vx -= vx * 0.6 * atmo * delta
		vy -= vy * 0.4 * atmo * delta
		ax += wind.get_noise_2d(lx * 0.3, _t * 40.0) * 26.0 * atmo
	# Integrate.
	vx += ax * delta
	vy += ay * delta
	lx += vx * delta
	ly += vy * delta
	if lx < -900: lx = -900; vx = 0
	if lx > 900: lx = 900; vx = 0

	if state == "entry" and alt < 1500.0:
		state = "descent"
	if state == "entry" and vy > 90.0 and randf() < 0.6:
		_sparks.append({"pos": Vector2(lx + randf_range(-14, 14), ly - 18), "vel": Vector2(randf_range(-40, 40), randf_range(-170, -90)), "t": 0.5, "color": Color(1.0, 0.5, 0.2)})

	# Touchdown.
	if ly + 24.0 >= ground(lx):
		ly = ground(lx) - 24.0
		var soft := absf(vy) <= SAFE_VY and absf(vx) <= SAFE_VX and absf(angle) <= SAFE_TILT and absf(lx) <= _pad_half + 60.0
		if soft:
			state = "landed"
			_dust_burst(22)
			AudioManager.sfx("collect")
			await get_tree().create_timer(1.3).timeout
			SceneRouter.goto("res://scenes/surface/Surface.tscn", 0.5)
		else:
			state = "crashed"
			_shake = 1.0
			_dust_burst(16)
			for i in 34:
				var a := randf() * TAU
				_sparks.append({"pos": Vector2(lx, ly), "vel": Vector2(cos(a), sin(a)) * randf_range(90, 280), "t": 0.9, "color": Color(1.0, 0.4 + randf() * 0.4, 0.1)})
			AudioManager.sfx("discover")
	_upd(delta)
	queue_redraw()

func _upd(delta: float) -> void:
	for p in _sparks:
		p.t -= delta; p.pos += p.vel * delta
	_sparks = _sparks.filter(func(p): return p.t > 0.0)
	for p in _dust:
		p.t -= delta; p.pos += p.vel * delta; p.vel *= (1.0 - 1.5 * delta)
	_dust = _dust.filter(func(p): return p.t > 0.0)
	if _sparks.size() > 300: _sparks = _sparks.slice(_sparks.size() - 300)

func _dust_burst(n: int) -> void:
	for i in n:
		_dust.append({"pos": Vector2(lx + randf_range(-18, 18), ly + 22), "vel": Vector2(randf_range(-90, 90), randf_range(-30, 5)), "t": randf_range(0.5, 1.0), "color": Color(0.72, 0.66, 0.55)})

func _reset() -> void:
	lx = 180.0; ly = -720.0; vx = 0.0; vy = 90.0; angle = 0.0; fuel = MAX_FUEL
	state = "entry"; _result = false; _sparks.clear(); _dust.clear(); _tilt_input = 0.0

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if event.position.x < get_viewport_rect().size.x * 0.5:
				_joy_active = true; _joy_origin = event.position
			else:
				_thrust = true
		else:
			if event.position.x < get_viewport_rect().size.x * 0.5:
				_joy_active = false; _tilt_input = 0.0
			else:
				_thrust = false
	elif event is InputEventScreenDrag and _joy_active:
		_tilt_input = clampf((event.position.x - _joy_origin.x) / _joy_r, -1.0, 1.0)

func sx(wx: float) -> float: return _cx + (wx - lx)
func sy(wy: float) -> float: return _cy + (wy - ly)

func _draw() -> void:
	var vs := get_viewport_rect().size
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 16.0
	draw_set_transform(sh, 0.0, Vector2.ONE)
	var alt := ground(lx) - ly
	var atmo := clampf(1.0 - alt / 2600.0, 0.0, 1.0)
	# Smooth sky gradient via stacked bands.
	var bands := 24
	for i in bands:
		var f := float(i) / bands
		var c := Color(0.02, 0.03, 0.07).lerp(Color(0.32, 0.44, 0.62), f * atmo + (1.0 - atmo) * f * 0.3)
		draw_rect(Rect2(0, vs.y * f, vs.x, vs.y / bands + 2), c)
	# Stars.
	if atmo < 0.92:
		var rng := RandomNumberGenerator.new(); rng.seed = 99
		for i in 70:
			var p := Vector2(rng.randf() * vs.x, rng.randf() * vs.y * 0.55)
			draw_circle(p, rng.randf_range(0.5, 1.7), Color(0.8, 0.85, 1.0, (0.92 - atmo) * 0.8))
	# Sun glow (persistent sprite positioned in _process).
	# (no per-frame allocation)
	# Terrain columns.
	var step := 5.0
	var x := 0.0
	while x <= vs.x:
		var wx := lx + (x - _cx)
		var gy := sy(ground(wx))
		var on_pad := absf(wx) <= _pad_half
		var col := Color("2c3a2c").lerp(Color("3c4a5c"), atmo * 0.5)
		if on_pad: col = Color("4a4a52")
		draw_rect(Rect2(x, gy, step + 1, vs.y - gy + 40), col)
		draw_rect(Rect2(x, gy, step + 1, 5), Color("5a7a5a") if not on_pad else Color("6a6a72"))
		x += step
	# Pad markers.
	var pl := sx(-_pad_half); var pr := sx(_pad_half); var py := sy(ground(0.0))
	draw_line(Vector2(pl, py), Vector2(pr, py), Color(GOLD.r, GOLD.g, GOLD.b, 0.8), 3.0)
	# Particles.
	for p in _dust: draw_circle(p.pos, 4, Color(p.color.r, p.color.g, p.color.b, clampf(p.t, 0, 1)))
	for p in _sparks: draw_circle(p.pos, 3, Color(p.color.r, p.color.g, p.color.b, clampf(p.t * 1.6, 0, 1)))
	if state != "crashed": _draw_lander()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# HUD.
	_hud(Vector2(40, 50), "ALT  %d m" % int(maxf(alt, 0.0)), 32, TEXT)
	_hud(Vector2(40, 94), "V/S  %d" % int(vy), 26, RED if vy > SAFE_VY else GREEN)
	_hud(Vector2(40, 132), "H/S  %d" % int(vx), 26, RED if absf(vx) > SAFE_VX else GREEN)
	# Fuel.
	var fb := Rect2(vs.x - 250, 50, 210, 20)
	draw_rect(Rect2(fb.position - Vector2(3, 3), fb.size + Vector2(6, 6)), Color(0, 0, 0, 0.5))
	draw_rect(fb, Color("2b3350")); draw_rect(Rect2(fb.position, Vector2(210 * fuel / MAX_FUEL, 20)), GOLD)
	_hud(fb.position + Vector2(0, -8), "FUEL", 18, GOLD)
	# Tilt indicator.
	var tc := Vector2(vs.x * 0.5, vs.y - 54)
	draw_line(tc + Vector2(-80, 0), tc + Vector2(80, 0), Color(1, 1, 1, 0.3), 2.0)
	draw_circle(tc + Vector2(angle / MAX_TILT * 80.0, 0), 8, ACCENT)
	if state != "landed" and state != "crashed":
		_hud(Vector2(0, vs.y - 90), "LEFT: TILT    RIGHT: THRUST", 20, Color(1, 1, 1, 0.85))
	if state == "crashed": _hud(Vector2(0, vs.y * 0.4), "HARD LANDING", 44, RED)

func _hud(pos: Vector2, t: String, fs: int, col: Color) -> void:
	var w := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var px: float = pos.x - (w * 0.5 if pos.x == 0 else 0)
	draw_string(ThemeDB.fallback_font, Vector2(px, pos.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

func _draw_lander() -> void:
	var p := Vector2(_cx, _cy)
	var q := p
	var ca := cos(angle); var sa := sin(angle)
	var tf := func(v: Vector2) -> Vector2: return q + Vector2(v.x * ca - v.y * sa, v.x * sa + v.y * ca) * 2.0
	draw_circle(q + Vector2(0, 8), 26, Color(0, 0, 0, 0.35))
	var body := PackedVector2Array([tf.call(Vector2(0, -26)), tf.call(Vector2(20, 16)), tf.call(Vector2(-20, 16))])
	draw_colored_polygon(body, Color("f4f7ff"))
	draw_polyline(_closed(body), Color(ACCENT.r, ACCENT.g, ACCENT.b, 1.0), 3.0)
	draw_circle(tf.call(Vector2(0, -8)), 8, ACCENT)
	draw_circle(tf.call(Vector2(0, -8)), 4, Color("e8fbff"))
	draw_line(tf.call(Vector2(-14, 12)), tf.call(Vector2(-26, 30)), Color("aab3c6"), 3.5)
	draw_line(tf.call(Vector2(14, 12)), tf.call(Vector2(26, 30)), Color("aab3c6"), 3.5)
	if _thrust and fuel > 0.0:
		var f := 0.8 + 0.2 * sin(_t * 40.0)
		var flame := PackedVector2Array([tf.call(Vector2(-9, 16)), tf.call(Vector2(9, 16)), tf.call(Vector2(0, 16 + 40 * f))])
		draw_colored_polygon(flame, Color(1.0, 0.7, 0.2, 0.95))

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var o := pts.duplicate()
	if o.size() > 0: o.append(o[0])
	return o