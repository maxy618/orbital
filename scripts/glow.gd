extends RefCounted
class_name Glow
## Additive radial glow sprite (mobile-GL friendly "bloom").
## Usage: var s = Glow.make(Color("3ad6ff"), 64.0); parent.add_child(s)

static var _tex: GradientTexture2D

static func _texture() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 128
		_tex.height = 128
	return _tex

static func make(color: Color, radius: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _texture()
	s.modulate = color
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	s.scale = Vector2.ONE * (radius * 2.0 / 128.0)
	return s