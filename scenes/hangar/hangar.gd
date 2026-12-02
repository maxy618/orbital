extends Control
## Hangar — choose a ship class. Material 3.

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
	col.add_theme_constant_override("separation", 20)
	center.add_child(col)

	var title := Label.new()
	title.text = "HANGAR"
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", M3.TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var gap := Control.new(); gap.custom_minimum_size = Vector2(0, 12); col.add_child(gap)

	for id in Game.SHIP_CLASSES.keys():
		col.add_child(_ship_card(id))

	col.add_child(_btn("BACK", "back", M3.SURFACE2, M3.TEXT, true, func(): SceneRouter.goto("res://scenes/title/Title.tscn")))

func _ship_card(id: String) -> M3.MaterialButton:
	var c: Dictionary = Game.SHIP_CLASSES[id]
	var equipped: bool = Game.active_ship_id == id
	var stats := "SPD %d%%  THR %d%%  HDL %d%%" % [int(c.speed * 100), int(c.thrust * 100), int(c.handling * 100)]
	var b := M3.MaterialButton.new()
	b.text = "%s  %s  |  %s  |  %s" % [c.name, "[EQUIPPED]" if equipped else "", c.desc, stats]
	b.icon = "ship"
	b.accent = Color(M3.SECONDARY.r, M3.SECONDARY.g, M3.SECONDARY.b, 0.5) if equipped else M3.SURFACE
	b.text_color = M3.TEXT
	b.outlined = true
	b.custom_minimum_size = Vector2(700, 120)
	b.font_size = 22
	b.pressed.connect(func():
		Game.select_ship(id)
		AudioManager.sfx("discover")
		SceneRouter.goto("res://scenes/title/Title.tscn"))
	return b

func _btn(text: String, icon: String, accent: Color, tc: Color, outlined: bool, cb: Callable) -> M3.MaterialButton:
	var b := M3.MaterialButton.new()
	b.text = text
	b.icon = icon
	b.accent = accent
	b.text_color = tc
	b.outlined = outlined
	b.pressed.connect(cb)
	return b