extends Control
## Settings — functional audio mixer + mute. ORBITAL styled, portrait.

const ACCENT := Color("3ad6ff")
const ACCENT2 := Color("7c5cff")
const TEXT := Color("e8eefc")
const DIM := Color("aab3c6")
const SURFACE := Color("2b3350")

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
	col.add_theme_constant_override("separation", 26)
	center.add_child(col)

	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 64)
	title.add_theme_color_override("font_color", TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)

	col.add_child(_slider_row("MUSIC", AudioManager.BUS_MUSIC))
	col.add_child(_slider_row("SOUND FX", AudioManager.BUS_SFX))
	col.add_child(_slider_row("AMBIENCE", AudioManager.BUS_AMBIENCE))

	var mute := _button("SOUND: ON", ACCENT2, TEXT)
	mute.pressed.connect(func():
		AudioManager.set_muted(not AudioManager.muted)
		mute.text = "SOUND: OFF" if AudioManager.muted else "SOUND: ON"
		AudioManager.sfx("click"))
	col.add_child(mute)

	var back := _button("BACK", ACCENT, Color("04121a"))
	back.pressed.connect(func():
		AudioManager.sfx("click")
		SaveManager.save_game()
		SceneRouter.goto("res://scenes/title/Title.tscn"))
	col.add_child(back)

func _slider_row(label: String, bus: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(220, 0)
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", TEXT)
	row.add_child(l)
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(420, 60)
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.01
	s.value = AudioManager.volumes[bus]
	# Filled track + visible grabber for mobile.
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.corner_radius_top_left = 8
	fill.corner_radius_top_right = 8
	fill.corner_radius_bottom_left = 8
	fill.corner_radius_bottom_right = 8
	var track := StyleBoxFlat.new()
	track.bg_color = Color("2b3350")
	track.corner_radius_top_left = 8
	track.corner_radius_top_right = 8
	track.corner_radius_bottom_left = 8
	track.corner_radius_bottom_right = 8
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill.lightened(0.2))
	s.add_theme_stylebox_override("slider", track)
	s.value_changed.connect(func(v): AudioManager.set_volume(bus, v))
	row.add_child(s)
	var pct := Label.new()
	pct.text = "%d%%" % int(s.value * 100)
	pct.custom_minimum_size = Vector2(90, 0)
	pct.add_theme_font_size_override("font_size", 26)
	pct.add_theme_color_override("font_color", ACCENT)
	s.value_changed.connect(func(v): pct.text = "%d%%" % int(v * 100))
	row.add_child(pct)
	return row

func _button(text: String, accent: Color, tc: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(520, 92)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", tc)
	b.add_theme_color_override("font_hover_color", tc)
	b.add_theme_color_override("font_pressed_color", tc)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = accent if st != "pressed" else accent.darkened(0.2)
		sb.corner_radius_top_left = 26
		sb.corner_radius_top_right = 26
		sb.corner_radius_bottom_left = 26
		sb.corner_radius_bottom_right = 26
		b.add_theme_stylebox_override(st, sb)
	return b