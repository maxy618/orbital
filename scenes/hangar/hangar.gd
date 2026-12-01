extends Control
## Hangar — choose a ship class. Shows stats; tap to equip.

const ACCENT := Color("3ad6ff")
const ACCENT2 := Color("7c5cff")
const GOLD := Color("ffd36b")
const TEXT := Color("e8eefc")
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
	col.add_theme_constant_override("separation", 18)
	center.add_child(col)
	var title := Label.new()
	title.text = "HANGAR"
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	for id in Game.SHIP_CLASSES.keys():
		col.add_child(_ship_card(id))
	var back := _button("BACK", ACCENT, Color("04121a"))
	back.pressed.connect(func(): AudioManager.sfx("click"); SceneRouter.goto("res://scenes/title/Title.tscn"))
	col.add_child(back)

func _ship_card(id: String) -> Button:
	var c: Dictionary = Game.SHIP_CLASSES[id]
	var equipped: bool = Game.active_ship_id == id
	var stats := "SPD %d%%   THR %d%%   HDL %d%%" % [int(c.speed * 100), int(c.thrust * 100), int(c.handling * 100)]
	var label := "%s  %s\n%s\n%s" % [c.name, "[EQUIPPED]" if equipped else "", c.desc, stats]
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(640, 130)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 24)
	var accent := ACCENT2 if equipped else SURFACE
	var tc := TEXT
	b.add_theme_color_override("font_color", tc)
	b.add_theme_color_override("font_hover_color", tc)
	b.add_theme_color_override("font_pressed_color", tc)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = accent if st != "pressed" else accent.darkened(0.2)
		sb.corner_radius_top_left = 24
		sb.corner_radius_top_right = 24
		sb.corner_radius_bottom_left = 24
		sb.corner_radius_bottom_right = 24
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = ACCENT
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func():
		Game.select_ship(id)
		AudioManager.sfx("discover")
		SceneRouter.goto("res://scenes/title/Title.tscn"))
	return b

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