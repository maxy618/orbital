extends RefCounted
class_name M3
## Material 3 design tokens + vector icon drawing + a stateful MaterialButton.

const PRIMARY := Color("3ad6ff")
const ON_PRIMARY := Color("04121a")
const SECONDARY := Color("7c5cff")
const SURFACE := Color("12151f")
const SURFACE2 := Color("1b2030")
const OUTLINE := Color("39415a")
const TEXT := Color("e8eefc")
const DIM := Color("aab3c6")
const GOLD := Color("ffd36b")
const DANGER := Color("ff5a5a")

const RADIUS := 22

static func sb(color: Color, radius: int = M3.RADIUS, border: int = 0, border_col: Color = M3.OUTLINE) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	if border > 0:
		s.border_width_left = border
		s.border_width_top = border
		s.border_width_right = border
		s.border_width_bottom = border
		s.border_color = border_col
	s.shadow_size = 8
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_offset = Vector2(0, 5)
	return s

static func pt(c: Vector2, s: float, x: float, y: float) -> Vector2:
	return c + Vector2(x - 12.0, y - 12.0) * s

static func draw_icon(ci: CanvasItem, name: String, c: Vector2, sz: float, col: Color) -> void:
	var s := sz / 24.0
	match name:
		"play":
			ci.draw_colored_polygon(PackedVector2Array([M3.pt(c, s, 8, 5), M3.pt(c, s, 19, 12), M3.pt(c, s, 8, 19)]), col)
		"pause":
			ci.draw_rect(Rect2(M3.pt(c, s, 7, 5), Vector2(4, 14) * s), col)
			ci.draw_rect(Rect2(M3.pt(c, s, 14, 5), Vector2(4, 14) * s), col)
		"settings":
			ci.draw_circle(c, 4.5 * s, col)
			for i in 8:
				var a := TAU * i / 8.0
				ci.draw_line(c + Vector2(cos(a), sin(a)) * 6.5 * s, c + Vector2(cos(a), sin(a)) * 10 * s, col, 2.5 * s)
		"ship":
			ci.draw_colored_polygon(PackedVector2Array([M3.pt(c, s, 12, 2), M3.pt(c, s, 17, 18), M3.pt(c, s, 12, 15), M3.pt(c, s, 7, 18)]), col)
			ci.draw_line(M3.pt(c, s, 9, 14), M3.pt(c, s, 6, 20), col, 2.0 * s)
			ci.draw_line(M3.pt(c, s, 15, 14), M3.pt(c, s, 18, 20), col, 2.0 * s)
		"codex":
			ci.draw_rect(Rect2(M3.pt(c, s, 4, 5), Vector2(7, 14) * s), col, false, 2.0 * s)
			ci.draw_rect(Rect2(M3.pt(c, s, 13, 5), Vector2(7, 14) * s), col, false, 2.0 * s)
		"close":
			ci.draw_line(M3.pt(c, s, 6, 6), M3.pt(c, s, 18, 18), col, 2.5 * s)
			ci.draw_line(M3.pt(c, s, 18, 6), M3.pt(c, s, 6, 18), col, 2.5 * s)
		"back":
			ci.draw_colored_polygon(PackedVector2Array([M3.pt(c, s, 14, 6), M3.pt(c, s, 8, 12), M3.pt(c, s, 14, 18)]), col)
			ci.draw_line(M3.pt(c, s, 8, 12), M3.pt(c, s, 20, 12), col, 2.5 * s)
		"sound":
			ci.draw_colored_polygon(PackedVector2Array([M3.pt(c, s, 4, 9), M3.pt(c, s, 8, 9), M3.pt(c, s, 13, 5), M3.pt(c, s, 13, 19), M3.pt(c, s, 8, 15), M3.pt(c, s, 4, 15)]), col)
			ci.draw_arc(c + Vector2(2 * s, 0), 5 * s, -0.8, 0.8, 12, col, 2.0 * s)
		"fire":
			ci.draw_arc(c, 7 * s, 0, TAU, 20, col, 2.0 * s)
			ci.draw_line(c + Vector2(-11, 0) * s, c + Vector2(11, 0) * s, col, 2.0 * s)
			ci.draw_line(c + Vector2(0, -11) * s, c + Vector2(0, 11) * s, col, 2.0 * s)
		"scan":
			ci.draw_arc(c, 8 * s, 0, TAU, 24, col, 2.0 * s)
			ci.draw_arc(c, 4 * s, 0, TAU, 16, col, 2.0 * s)
			ci.draw_circle(c, 1.5 * s, col)
		_:
			ci.draw_circle(c, 6 * s, col)


class MaterialButton:
	extends Control
	var text := ""
	var icon := ""
	var accent: Color = M3.PRIMARY
	var text_color: Color = M3.ON_PRIMARY
	var outlined := false
	var font_size := 30
	var _hover := false
	var _press := false
	signal pressed

	func _init() -> void:
		custom_minimum_size = Vector2(520, 92)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _draw() -> void:
		var bg := M3.SURFACE2 if outlined else accent
		if _press: bg = bg.darkened(0.2)
		elif _hover: bg = bg.lightened(0.1)
		var sb := M3.sb(bg, M3.RADIUS, 2 if outlined else 0, accent if outlined else M3.OUTLINE)
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		var has_icon := icon != ""
		var fs := font_size
		var tw := ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var total := tw + (28.0 + 12.0 if has_icon else 0.0)
		var startx := (size.x - total) * 0.5
		var cy := size.y * 0.5
		if has_icon:
			M3.draw_icon(self, icon, Vector2(startx + 14, cy), 28, text_color)
			startx += 28.0 + 12.0
		draw_string(ThemeDB.fallback_font, Vector2(startx, cy + fs * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, text_color)

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_press = e.pressed
			queue_redraw()
			if not e.pressed:
				pressed.emit()
				accept_event()
		elif e is InputEventMouseMotion:
			_hover = true
			queue_redraw()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT:
			_hover = false
			queue_redraw()


