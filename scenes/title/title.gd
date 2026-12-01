extends Control
## Title screen — Material-3 inspired, ORBITAL visual language.
## Builds its UI in code for precise control over layout and states.

const ACCENT := Color("3ad6ff")
const ACCENT2 := Color("7c5cff")
const GOLD := Color("ffd36b")
const BG := Color("050608")
const PANEL := Color("0e1320")
const SURFACE := Color("7b8bc4")
const TEXT := Color("e8eefc")
const DIM := Color("aab3c6")

var _stars: Array = []
var _star_seed := 1337
var _t := 0.0

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_ui()
	AudioManager.play_music()
	set_process(true)

func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var starfield := Control.new()
	starfield.set_anchors_preset(Control.PRESET_FULL_RECT)
	starfield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	starfield.draw.connect(_draw_stars.bind(starfield))
	add_child(starfield)
	# Twinkle via a lightweight tween loop on a dummy property.
	set_meta("starfield", starfield)

func _draw_stars(sf: Control) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _star_seed
	var size := sf.size
	for i in 150:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var r := rng.randf_range(0.4, 1.8)
		var tw := 0.5 + 0.5 * sin(_t * rng.randf_range(0.4, 1.8) + i)
		var tint := rng.randf()
		var base := Color(0.7, 0.8, 1.0)
		if tint > 0.92:
			base = Color(1.0, 0.83, 0.42)
		elif tint > 0.82:
			base = Color(0.55, 0.72, 1.0)
		var c := Color(base.r, base.g, base.b, 0.15 + 0.7 * tw)
		sf.draw_circle(p, r + 1.8, Color(base.r, base.g, base.b, 0.09 * tw))
		sf.draw_circle(p, r, c)
	# Hero stars with glow for depth.
	for i in 7:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var tw := 0.6 + 0.4 * sin(_t * 0.8 + i * 1.7)
		var base := Color(0.85, 0.9, 1.0)
		if i % 3 == 0:
			base = Color(1.0, 0.8, 0.35)
		sf.draw_circle(p, 14.0, Color(base.r, base.g, base.b, 0.10 * tw))
		sf.draw_circle(p, 7.0, Color(base.r, base.g, base.b, 0.30 * tw))
		sf.draw_circle(p, 3.2, Color(base.r, base.g, base.b, 1.0 * tw))

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)

	var spacer_top := Control.new()
	spacer_top.custom_minimum_size = Vector2(0, 0)
	col.add_child(spacer_top)

	var title := Label.new()
	title.text = "ORBITAL"
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var sub := Label.new()
	sub.text = "SMALL OUTSIDE  ·  VAST WITHIN"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", ACCENT)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 60)
	col.add_child(gap)

	col.add_child(_make_button("NEW EXPEDITION", ACCENT, _on_new))
	if SaveManager.has_save():
		col.add_child(_make_button("CONTINUE", ACCENT2, _on_continue))
	col.add_child(_make_button("SETTINGS", SURFACE, _on_settings, Color("0a1428"), true))
	col.add_child(_make_button("HANGAR", SURFACE, _on_hangar, Color("0a1428"), true))

	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(0, 90)
	col.add_child(gap2)

	var ver := Label.new()
	ver.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	ver.add_theme_font_size_override("font_size", 30)
	ver.add_theme_color_override("font_color", Color(0.84, 0.87, 0.94, 0.85))
	ver.add_theme_color_override("font_shadow_color", Color(0.4, 0.6, 1.0, 0.5))
	ver.add_theme_constant_override("shadow_offset_x", 0)
	ver.add_theme_constant_override("shadow_offset_y", 2)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ver)

func _make_button(text: String, accent: Color, cb: Callable, text_color: Color = Color("04121a"), outlined: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 96)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", text_color)
	b.add_theme_color_override("font_hover_color", text_color)
	b.add_theme_color_override("font_pressed_color", text_color)
	b.add_theme_stylebox_override("normal", _sb(accent, outlined))
	b.add_theme_stylebox_override("hover", _sb(accent.lightened(0.12), outlined))
	b.add_theme_stylebox_override("pressed", _sb(accent.darkened(0.22), outlined))
	b.add_theme_stylebox_override("focus", _sb(accent.lightened(0.2), true))
	b.pressed.connect(cb)
	return b

func _sb(color: Color, outline: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = 28
	s.corner_radius_top_right = 28
	s.corner_radius_bottom_left = 28
	s.corner_radius_bottom_right = 28
	if outline:
		s.border_width_left = 3
		s.border_width_top = 3
		s.border_width_right = 3
		s.border_width_bottom = 3
		s.border_color = Color("e0e6ff")
	return s

func _process(delta: float) -> void:
	_t += delta
	var sf = get_meta("starfield")
	if sf:
		sf.queue_redraw()

func _on_new() -> void:
	Game.new_game() if Game.has_method("new_game") else null
	SceneRouter.goto("res://scenes/space/Space.tscn")

func _on_continue() -> void:
	SceneRouter.goto("res://scenes/space/Space.tscn")

func _on_settings() -> void:
	SceneRouter.goto("res://scenes/settings/Settings.tscn")

func _on_hangar() -> void:
	SceneRouter.goto("res://scenes/hangar/Hangar.tscn")