extends Control
## Space flight scene. Builds the world, handles touch flight controls,
## camera, gravity and a minimal HUD. Portrait, one-hand friendly.

const BG := Color("050608")
const ACCENT := Color("3ad6ff")
const GOLD := Color("ffd36b")
const TEXT := Color("e8eefc")
const DIM := Color("aab3c6")

var ship: Ship
var planet: Planet
var starfield: Starfield
var camera: Camera2D

# Touch / joystick state
var _joy_active := false
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _joy_radius := 140.0
var _brake := false
var _brake_rect := Rect2()

var _speed_label: Label
var _alt_label: Label
var _land_label: Label
var _joy_layer: Control
var _can_land := false
var _landing := false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_world()
	_build_hud()
	_layout_brake()
	get_viewport().size_changed.connect(_layout_brake)
	AudioManager.play_music()
	set_process(true)

func _build_world() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	starfield = Starfield.new()
	starfield.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(starfield)

	# World root (camera moves within this).
	var world := Node2D.new()
	world.name = "World"
	add_child(world)

	planet = Planet.new()
	planet.planet_radius = 300.0
	planet.base_color = Color("2a6cff")
	planet.accent_color = Color("7c5cff")
	planet.seed_value = 7
	planet.gm = 2.0e7
	planet.position = Vector2(0, 120)
	var pglow := Glow.make(Color(planet.accent_color.r, planet.accent_color.g, planet.accent_color.b, 0.5), planet.planet_radius * 1.5)
	pglow.position = planet.position
	world.add_child(pglow)
	world.add_child(planet)

	ship = Ship.new()
	ship.position = Vector2(0, 760)
	ship.gravity_bodies = [{"node": planet, "gm": planet.gm, "radius": planet.planet_radius}]
	world.add_child(ship)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2(0.9, 0.9)
	ship.add_child(camera)
	camera.make_current()

	starfield.track_target = ship

	# Richer system: extra planets, nebula blooms, distant sun (additive glow).
	var p2 := Planet.new()
	p2.planet_radius = 90.0
	p2.base_color = Color("ff7c5c")
	p2.accent_color = Color("ffd36b")
	p2.seed_value = 21
	p2.gm = 4.0e6
	p2.position = Vector2(250, 180)
	world.add_child(p2)
	var p3 := Planet.new()
	p3.planet_radius = 70.0
	p3.base_color = Color("5cffb0")
	p3.accent_color = Color("3ad6ff")
	p3.seed_value = 33
	p3.gm = 2.0e6
	p3.position = Vector2(-260, 210)
	world.add_child(p3)
	var neb := Glow.make(Color(0.4, 0.3, 0.9, 0.40), 1500.0)
	neb.position = Vector2(0, 120)
	world.add_child(neb)
	var neb2 := Glow.make(Color(0.2, 0.5, 0.9, 0.35), 1200.0)
	neb2.position = Vector2(0, -40)
	world.add_child(neb2)
	var sun := Glow.make(Color(1.0, 0.9, 0.7, 0.9), 240.0)
	sun.position = Vector2(0, -140)
	world.add_child(sun)

func _build_hud() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	# HUD contrast panel behind SPD/ALT.
	var panel := ColorRect.new()
	panel.color = Color(0.02, 0.03, 0.06, 0.55)
	panel.position = Vector2(36, 36)
	panel.size = Vector2(300, 110)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panel)
	hud.move_child(panel, 0)

	_speed_label = _mk_label(hud, Vector2(56, 56), 34, TEXT)
	_alt_label = _mk_label(hud, Vector2(56, 100), 26, ACCENT)
	_land_label = _mk_label(hud, Vector2(0, 0), 30, GOLD)
	_land_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_land_label.offset_left = 0
	_land_label.offset_right = 0
	_land_label.offset_top = 150
	_land_label.offset_bottom = 200
	_land_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_joy_layer = Control.new()
	_joy_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_joy_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_layer.draw.connect(_draw_controls.bind(_joy_layer))
	hud.add_child(_joy_layer)

func _mk_label(parent: Node, pos: Vector2, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l

func _layout_brake() -> void:
	var vs := get_viewport_rect().size
	var margin := 40.0
	var d := minf(190.0, minf(vs.x, vs.y) * 0.28)
	_brake_rect = Rect2(vs.x - margin - d, vs.y - margin - d, d, d)
	if _joy_layer:
		_joy_layer.queue_redraw()

func _process(_delta: float) -> void:
	if ship == null:
		return
	_speed_label.text = "SPD  %d" % int(ship.velocity.length())
	var alt := planet.altitude_at(ship.global_position)
	_alt_label.text = "ALT  %d" % int(maxf(alt, 0.0))
	_can_land = alt < planet.atmosphere and ship.velocity.length() < 300.0 and not _landing
	if _landing:
		_land_label.visible = false
	elif _can_land:
		_land_label.text = "TAP BRAKE TO LAND"
		_land_label.visible = true
	elif alt < planet.atmosphere:
		_land_label.text = "ATMOSPHERE — SLOW DOWN TO LAND"
		_land_label.visible = true
	else:
		_land_label.visible = false
	# Update input each frame.
	var dir := Vector2.ZERO
	if _joy_active and _joy_vec.length() > 0.12 and not _landing:
		dir = _joy_vec
	ship.set_input(dir, _brake and not _landing)
	_joy_layer.queue_redraw()

func _gen_planet_name() -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = planet.seed_value * 13 + 2
	var a := ["Ae", "Ko", "Ve", "Ta", "Ny", "Ze", "Or", "Ly", "Cyn", "Thal"]
	var b := ["ra", "vos", "mir", "dus", "lith", "nea", "gor", "xis", "phos", "ara"]
	var c := ["", " Prime", " II", " IV", " Minor", " Major", " IX", " Verge"]
	return a[rng.randi() % a.size()] + b[rng.randi() % b.size()] + c[rng.randi() % c.size()]

func request_land() -> void:
	if _can_land and not _landing:
		_start_landing()

func _start_landing() -> void:
	_landing = true
	AudioManager.sfx("land")
	Game.current_planet_seed = planet.seed_value
	Game.current_planet_name = _gen_planet_name()
	SceneRouter.goto("res://scenes/landing/Landing.tscn", 0.4)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if _brake_rect.has_point(event.position):
				_brake = true
				if _can_land:
					request_land()
			elif event.position.x < get_viewport_rect().size.x * 0.7:
				_joy_active = true
				_joy_origin = event.position
				_joy_vec = Vector2.ZERO
		else:
			if _brake_rect.has_point(event.position):
				_brake = false
			if _joy_active:
				_joy_active = false
				_joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and _joy_active:
		var d: Vector2 = event.position - _joy_origin
		if d.length() > _joy_radius:
			d = d.normalized() * _joy_radius
		_joy_vec = d / _joy_radius

func _draw_controls(ctrl: Control) -> void:
	# Joystick + brake visualisation.
	if _joy_active:
		ctrl.draw_circle(_joy_origin, _joy_radius, Color(1, 1, 1, 0.05))
		ctrl.draw_arc(_joy_origin, _joy_radius, 0, TAU, 48, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35), 2.0)
		var knob := _joy_origin + _joy_vec * _joy_radius
		ctrl.draw_circle(knob, 46, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5))
	var bc := _brake_rect.get_center()
	var br := _brake_rect.size.x * 0.5
	ctrl.draw_circle(bc, br, Color(GOLD.r, GOLD.g, GOLD.b, 0.18 if not _brake else 0.4))
	ctrl.draw_arc(bc, br, 0, TAU, 44, Color(GOLD.r, GOLD.g, GOLD.b, 0.7), 3.0)
	var fs := int(br * 0.32)
	ctrl.draw_string(ThemeDB.fallback_font, bc + Vector2(-br * 0.55, fs * 0.35), "BRAKE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, GOLD)


