extends Node
## SceneRouter — smooth fade transitions between screens/scenes.

var _canvas: CanvasLayer
var _rect: ColorRect
var _busy := false

func _ready() -> void:
	_canvas = CanvasLayer.new()
	_canvas.layer = 128
	add_child(_canvas)
	_rect = ColorRect.new()
	_rect.color = Color(0.0196, 0.0235, 0.0470, 1.0)
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.modulate.a = 0.0
	_canvas.add_child(_rect)

func goto(path: String, fade_time := 0.35) -> void:
	if _busy:
		return
	_busy = true
	var tw := create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, fade_time)
	await tw.finished
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	var tw2 := create_tween()
	tw2.tween_property(_rect, "modulate:a", 0.0, fade_time)
	await tw2.finished
	_busy = false