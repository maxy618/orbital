extends Control
## Space — flight scene (placeholder during bootstrap; replaced by full sim).

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color("050608")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var l := Label.new()
	l.text = "SPACE"
	l.add_theme_font_size_override("font_size", 48)
	l.set_anchors_preset(Control.PRESET_CENTER)
	add_child(l)