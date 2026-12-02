extends Control
## Title screen — Material 3, ORBITAL identity, vector icons.

var _t := 0.0
var _starfield: Starfield

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_background()
	_build_ui()
	AudioManager.play_music()
	set_process(true)

func _build_background() -> void:
	var bg := ColorRect.new()
	bg.color = Color("050608")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_starfield = Starfield.new()
	_starfield.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_starfield)
	# Logo mark (orbit) behind UI.
	var logo := Control.new()
	logo.set_anchors_preset(Control.PRESET_FULL_RECT)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo.draw.connect(_draw_logo.bind(logo))
	add_child(logo)

func _draw_logo(ctrl: Control) -> void:
	var c := ctrl.size * Vector2(0.5, 0.30)
	ctrl.draw_circle(c, 70, Color(0.05, 0.08, 0.16, 0.9))
	ctrl.draw_circle(c, 70, Color(M3.SECONDARY.r, M3.SECONDARY.g, M3.SECONDARY.b, 0.5), false, 2.0)
	ctrl.draw_arc(c, 120, -0.6, 2.2, 48, Color(M3.PRIMARY.r, M3.PRIMARY.g, M3.PRIMARY.b, 0.7), 3.0)
	ctrl.draw_circle(c + Vector2(96, -70), 8, M3.GOLD)

func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)

	var title := Label.new()
	title.text = "ORBITAL"
	title.add_theme_font_size_override("font_size", 104)
	title.add_theme_color_override("font_color", M3.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	var sub := Label.new()
	sub.text = "SMALL OUTSIDE  ·  VAST WITHIN"
	sub.add_theme_font_size_override("font_size", 22)
	sub.add_theme_color_override("font_color", M3.PRIMARY)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)

	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 50); col.add_child(gap)

	col.add_child(_btn("NEW EXPEDITION", "play", M3.PRIMARY, M3.ON_PRIMARY, false, _on_new))
	if SaveManager.has_save():
		col.add_child(_btn("CONTINUE", "play", M3.SECONDARY, M3.TEXT, false, _on_continue))
	col.add_child(_btn("SETTINGS", "settings", M3.SURFACE2, M3.TEXT, true, _on_settings))
	col.add_child(_btn("HANGAR", "ship", M3.SURFACE2, M3.TEXT, true, _on_hangar))

	var gap2 := Control.new(); gap2.custom_minimum_size = Vector2(0, 50); col.add_child(gap2)
	var ver := Label.new()
	ver.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	ver.add_theme_font_size_override("font_size", 24)
	ver.add_theme_color_override("font_color", M3.DIM)
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(ver)

func _btn(text: String, icon: String, accent: Color, tc: Color, outlined: bool, cb: Callable) -> M3.MaterialButton:
	var b := M3.MaterialButton.new()
	b.text = text
	b.icon = icon
	b.accent = accent
	b.text_color = tc
	b.outlined = outlined
	b.pressed.connect(cb)
	return b

func _process(delta: float) -> void:
	_t += delta
	if _starfield: _starfield.queue_redraw()

func _on_new() -> void:
	AudioManager.sfx("click")
	SceneRouter.goto("res://scenes/space/Space.tscn")
func _on_continue() -> void:
	AudioManager.sfx("click")
	SceneRouter.goto("res://scenes/space/Space.tscn")
func _on_settings() -> void:
	AudioManager.sfx("click")
	SceneRouter.goto("res://scenes/settings/Settings.tscn")
func _on_hangar() -> void:
	AudioManager.sfx("click")
	SceneRouter.goto("res://scenes/hangar/Hangar.tscn")

