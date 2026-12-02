extends RefCounted
class_name ProcGen
## Infinite procedural appearance generator. From a single seed it produces a
## rich, deterministic parameter set so every creature/plant/ship is unique.

static func params(seed_value: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var hue := r.randf()
	var p := {
		"hue": hue,
		"sat": r.randf_range(0.45, 0.95),
		"val": r.randf_range(0.55, 1.0),
		"size": r.randf_range(0.7, 1.6),
		"shape": r.randi() % 5,        # body silhouette variant
		"limbs": r.randi_range(0, 4),  # appendages
		"limb_len": r.randf_range(0.5, 1.5),
		"pattern": r.randi() % 4,      # 0 none,1 spots,2 stripes,3 ring
		"eyes": r.randi_range(1, 3),
		"glow": r.randf() > 0.6,
		"glow_hue": fposmod(hue + r.randf_range(0.2, 0.6), 1.0),
		"spikes": r.randi() % 3,
		"tail": r.randf() > 0.5,
		"bob": r.randf() * TAU,
		"bob_speed": r.randf_range(1.5, 4.0),
	}
	return p

static func color(p: Dictionary) -> Color:
	return Color.from_hsv(p.hue, p.sat, p.val)

static func glow_color(p: Dictionary) -> Color:
	return Color.from_hsv(p.glow_hue, 0.8, 1.0)