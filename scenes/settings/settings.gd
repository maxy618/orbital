extends Control
## Settings — audio + accessibility options (bootstrap version).

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("050608")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER)
	col.add_theme_constant_override("separation", 24)
	add_child(col)
	var title := Label.new()
	title.text = "SETTINGS"
	title.add_theme_font_size_override("font_size", 56)
	col.add_child(title)
	var back := Button.new()
	back.text = "BACK"
	back.custom_minimum_size = Vector2(400, 90)
	back.pressed.connect(func(): SceneRouter.goto("res://scenes/title/Title.tscn"))
	col.add_child(back)