extends Control
## Settings — Material 3 audio mixer + mute.

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("050608")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	center.add_child(col)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", M3.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	col.add_child(_slider_row("MUSIC", AudioManager.BUS_MUSIC))
	col.add_child(_slider_row("SOUND FX", AudioManager.BUS_SFX))
	col.add_child(_slider_row("AMBIENCE", AudioManager.BUS_AMBIENCE))

	var mute := _btn("SOUND: ON", "sound", M3.SECONDARY, M3.TEXT, false, func(): pass)
	mute.pressed.connect(func():
		AudioManager.set_muted(not AudioManager.muted)
		mute.text = "SOUND: OFF" if AudioManager.muted else "SOUND: ON"
		AudioManager.sfx("click"))
	col.add_child(mute)

	col.add_child(_btn("BACK", "back", M3.PRIMARY, M3.ON_PRIMARY, false, func():
		AudioManager.sfx("click")
		SaveManager.save_game()
		SceneRouter.goto("res://scenes/title/Title.tscn")))

func _slider_row(label: String, bus: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(200, 0)
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", M3.TEXT)
	row.add_child(l)
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(380, 56)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = AudioManager.volumes[bus]
	var fill := M3.sb(M3.PRIMARY, 8)
	var track := M3.sb(M3.SURFACE2, 8)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill.lightened(0.2))
	s.add_theme_stylebox_override("slider", track)
	s.value_changed.connect(func(v): AudioManager.set_volume(bus, v))
	row.add_child(s)
	var pct := Label.new()
	pct.text = "%d%%" % int(s.value * 100)
	pct.custom_minimum_size = Vector2(80, 0)
	pct.add_theme_font_size_override("font_size", 24)
	pct.add_theme_color_override("font_color", M3.PRIMARY)
	s.value_changed.connect(func(v): pct.text = "%d%%" % int(v * 100))
	row.add_child(pct)
	return row

func _btn(text: String, icon: String, accent: Color, tc: Color, outlined: bool, cb: Callable) -> M3.MaterialButton:
	var b := M3.MaterialButton.new()
	b.text = text
	b.icon = icon
	b.accent = accent
	b.text_color = tc
	b.outlined = outlined
	b.pressed.connect(cb)
	return b