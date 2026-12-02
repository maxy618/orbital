extends Control
## Planet surface exploration. Procedural pixel terrain, swaying flora,
## wandering fauna, harvestable resources, and a scanning multitool.
## Portrait, one-hand: left joystick to move, right SCAN button.

const WORLD := 2400.0
const TEX := 240
const SCAN_RADIUS := 560.0
const COLLECT_RADIUS := 70.0

const BG := Color("050608")
const ACCENT := Color("3ad6ff")
const ACCENT2 := Color("7c5cff")
const SURFACE := Color("2b3350")
const GOLD := Color("ffd36b")
const TEXT := Color("e8eefc")
const DIM := Color("aab3c6")

# Data-driven content tables (varied per planet seed).
const ENEMY_TYPES := [
	{"name": "Skitter", "hp": 2, "speed": 125.0, "dmg": 16.0, "color": "ff5a5a", "size": 13.0},
	{"name": "Brute", "hp": 4, "speed": 80.0, "dmg": 28.0, "color": "ff9a3a", "size": 18.0},
	{"name": "Darter", "hp": 1, "speed": 185.0, "dmg": 10.0, "color": "ff3a6a", "size": 11.0},
	{"name": "Warden", "hp": 5, "speed": 65.0, "dmg": 32.0, "color": "c04aff", "size": 20.0},
	{"name": "Spitter", "hp": 2, "speed": 95.0, "dmg": 18.0, "color": "ffd23a", "size": 13.0},
	{"name": "Splitter", "hp": 3, "speed": 100.0, "dmg": 14.0, "color": "9cff5c", "size": 15.0},
]
const FAUNA_TYPES := [
	{"name": "Grazer", "color": "ffd36b", "size": 9.0, "smin": 30.0, "smax": 70.0},
	{"name": "Skimmer", "color": "6ad0d0", "size": 8.0, "smin": 50.0, "smax": 95.0},
	{"name": "Crawler", "color": "e07a7a", "size": 10.0, "smin": 20.0, "smax": 50.0},
	{"name": "Flit", "color": "8affa0", "size": 7.0, "smin": 60.0, "smax": 115.0},
	{"name": "Drifter", "color": "c0a0ff", "size": 11.0, "smin": 15.0, "smax": 40.0},
]
const FLORA_TYPES := [
	{"name": "Frond", "color": "4fce7a", "h": 34.0},
	{"name": "Bulb", "color": "9ae07a", "h": 26.0},
	{"name": "Spire", "color": "e07aa8", "h": 40.0},
	{"name": "Tendril", "color": "7ad0e0", "h": 30.0},
	{"name": "Pod", "color": "ffd27a", "h": 22.0},
]

var floaters: Array = []   # {pos, text, t, color}
var particles: Array = []  # {pos, vel, t, color}

var noise := FastNoiseLite.new()
var terrain_tex: ImageTexture
var planet_name := "Uncharted"
var palette := [Color("1d3a2a"), Color("2f5d3a"), Color("4a7a4a"), Color("6b6b52")]

var robot: Robot
var camera: Camera2D
var ground: Node2D
var hud: CanvasLayer
var fx: Control

var flora: Array = []      # {pos, type, phase, scanned}
var fauna: Array = []      # {pos, vel, timer, kind, scanned}
var resources: Array = []  # {pos, kind, amount, collected}
var ruins: Array = []      # {pos, scanned}
var anomalies: Array = []  # {pos, type, used}
var hostiles: Array = []   # {pos, vel, hp, timer, kind}
var projectiles: Array = []
var pickups: Array = []

var max_health := 100.0
var health := 100.0
var shield_active := false
var _fire_cd := 0.0
var _fire_rect := Rect2()
var _codex_overlay: Control
var _codex_list: VBoxContainer
var _ending_overlay: Control
var _ending_done := false

var _joy_active := false
var _joy_origin := Vector2.ZERO
var _joy_vec := Vector2.ZERO
var _joy_radius := 130.0
var _scan_rect := Rect2()
var _scan_flash := 0.0

var _res_label: Label
var _info_label: Label
var _toast: Label
var _toast_t := 0.0
var _paused := false
var _pause_overlay: Control
var _craft_overlay: Control
var _craft_list: VBoxContainer

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	planet_name = Game.current_planet_name
	Game.discover_planet("planet_%d" % Game.current_planet_seed, {"name": planet_name, "seed": Game.current_planet_seed})
	noise.seed = Game.current_planet_seed
	noise.frequency = 0.006
	noise.fractal_octaves = 4
	_make_palette()
	_gen_terrain()
	_build_world()
	_build_hud()
	_build_overlays()
	_layout_scan()
	get_viewport().size_changed.connect(_layout_scan)
	AudioManager.play_ambience()
	set_process(true)

func _make_palette() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.current_planet_seed * 3 + 1
	var base_hue := rng.randf()
	palette = []
	for i in 4:
		var c := Color.from_hsv(fposmod(base_hue + i * 0.02, 1.0), 0.28 + i * 0.03, 0.40 + i * 0.14)
		palette.append(c)

func _gen_terrain() -> void:
	var img := Image.create(TEX, TEX, false, Image.FORMAT_RGB8)
	for y in TEX:
		for x in TEX:
			var h := (noise.get_noise_2d(x, y) + 1.0) * 0.5
			var idx := 0
			if h > 0.62:
				idx = 3
			elif h > 0.5:
				idx = 2
			elif h > 0.38:
				idx = 1
			img.set_pixel(x, y, palette[idx])
	terrain_tex = ImageTexture.create_from_image(img)

func _build_world() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	ground = Node2D.new()
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.draw.connect(_draw_ground.bind(ground))
	add_child(ground)

	robot = Robot.new()
	robot.position = Vector2(WORLD * 0.5, WORLD * 0.5)
	add_child(robot)

	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.zoom = Vector2(1.8, 1.8)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD)
	camera.limit_bottom = int(WORLD)
	robot.add_child(camera)
	camera.make_current()

	_spawn_life()

func _spawn_life() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.current_planet_seed * 7 + 5
	var n_flora := rng.randi_range(60, 90)
	var n_fauna := rng.randi_range(12, 20)
	var n_hostiles := rng.randi_range(4, 7)
	for i in n_flora:
		flora.append({"pos": _rand_land(rng), "type": rng.randi() % FLORA_TYPES.size(), "phase": rng.randf() * TAU, "scanned": false, "p": ProcGen.params(rng.randi())})
	for i in n_fauna:
		var a := rng.randf() * TAU
		var ft: Dictionary = FAUNA_TYPES[rng.randi() % FAUNA_TYPES.size()]
		var sp := rng.randf_range(ft.smin, ft.smax)
		fauna.append({"pos": _rand_land(rng), "vel": Vector2(cos(a), sin(a)) * sp, "timer": rng.randf_range(1.0, 3.0), "type": rng.randi() % FAUNA_TYPES.size(), "scanned": false, "phase": rng.randf() * TAU, "role": rng.randi() % 3, "p": ProcGen.params(rng.randi())})
	var kinds := ["ferrite", "carbon", "crystal", "plasma"]
	for i in rng.randi_range(26, 36):
		resources.append({"pos": _rand_land(rng), "kind": kinds[rng.randi() % kinds.size()], "amount": rng.randi_range(2, 5), "collected": false})
	for i in 3:
		ruins.append({"pos": _rand_land(rng), "scanned": false})
	for i in 2:
		anomalies.append({"pos": _rand_land(rng), "type": rng.randi() % 3, "used": false})
	for i in n_hostiles:
		var et: Dictionary = ENEMY_TYPES[rng.randi() % ENEMY_TYPES.size()]
		hostiles.append({"pos": _rand_land(rng), "vel": Vector2.ZERO, "hp": et.hp, "maxhp": et.hp, "timer": 0.0, "type": rng.randi() % ENEMY_TYPES.size(), "flash": 0.0})
	if Game.story_stage >= 3:
		var bp := _rand_land(rng)
		hostiles.append({"pos": bp, "vel": Vector2.ZERO, "hp": 16, "maxhp": 16, "timer": 0.0, "type": 0, "flash": 0.0, "boss": true})
	shield_active = Game.upgrades.has("shield_1")
	health = max_health
	# Additive glow sprites (mobile-GL "bloom") for crystals + anomalies.
	for r in resources:
		var col := Color("9c7cff")
		match r.kind:
			"ferrite": col = Color("c06a44")
			"carbon": col = Color("5a6b8b")
			"plasma": col = Color("3ad6ff")
		var g := Glow.make(Color(col.r, col.g, col.b, 0.9), 36.0)
		g.position = r.pos
		ground.add_child(g)
	for a in anomalies:
		var col := Color("3ad6ff")
		if a.type == 1: col = Color("ff7cf0")
		elif a.type == 2: col = Color("ffd36b")
		var g := Glow.make(Color(col.r, col.g, col.b, 1.0), 95.0)
		g.position = a.pos
		ground.add_child(g)

func _rand_land(rng: RandomNumberGenerator) -> Vector2:
	# rejection-sample a point on land (height > 0.5), away from world edges
	for _attempt in 20:
		var p := Vector2(rng.randf_range(220, WORLD - 220), rng.randf_range(220, WORLD - 220))
		var h := (noise.get_noise_2d(p.x / WORLD * TEX, p.y / WORLD * TEX) + 1.0) * 0.5
		if h > 0.5:
			return p
	return Vector2(WORLD * 0.5, WORLD * 0.5)

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 10
	add_child(hud)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", M3.sb(Color(M3.SURFACE2.r, M3.SURFACE2.g, M3.SURFACE2.b, 0.85), M3.RADIUS))
	panel.position = Vector2(36, 36)
	panel.size = Vector2(520, 120)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(panel)

	# Vignette (pre-baked radial darkening вЂ” cheap mobile depth).
	var vg := TextureRect.new()
	var vgrad := Gradient.new()
	vgrad.offsets = PackedFloat32Array([0.55, 1.0])
	vgrad.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.55)])
	var vgt := GradientTexture2D.new()
	vgt.gradient = vgrad
	vgt.fill = GradientTexture2D.FILL_RADIAL
	vgt.fill_from = Vector2(0.5, 0.5)
	vgt.fill_to = Vector2(1.0, 1.0)
	vgt.width = 256
	vgt.height = 256
	vg.texture = vgt
	vg.set_anchors_preset(Control.PRESET_FULL_RECT)
	vg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vg.stretch_mode = TextureRect.STRETCH_SCALE
	vg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(vg)

	_res_label = _mk_label(Vector2(56, 52), 34, TEXT)
	_info_label = _mk_label(Vector2(56, 100), 28, ACCENT)

	_toast = _mk_label(Vector2(0, 0), 30, GOLD)
	_toast.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast.offset_top = 200
	_toast.offset_bottom = 250
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.modulate.a = 0.0

	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.draw.connect(_draw_fx.bind(fx))
	hud.add_child(fx)

	# Top-right action buttons.
	var pause_btn := _hud_button("II", Vector2(0, 0), ACCENT)
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -140
	pause_btn.offset_top = 40
	pause_btn.offset_right = -40
	pause_btn.offset_bottom = 140
	pause_btn.pressed.connect(_toggle_pause)

	var craft_btn := _hud_button("CRAFT", Vector2(0, 0), ACCENT2)
	craft_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	craft_btn.offset_left = -300
	craft_btn.offset_top = 40
	craft_btn.offset_right = -160
	craft_btn.offset_bottom = 140
	craft_btn.pressed.connect(_toggle_craft)

	var codex_btn := _hud_button("CODEX", Vector2(0, 0), GOLD)
	codex_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	codex_btn.offset_left = -460
	codex_btn.offset_top = 40
	codex_btn.offset_right = -320
	codex_btn.offset_bottom = 140
	codex_btn.pressed.connect(_toggle_codex)

func _hud_button(text: String, _pos: Vector2, accent: Color) -> M3.MaterialButton:
	var icon := "pause"
	if text == "CRAFT": icon = "settings"
	elif text == "CODEX": icon = "codex"
	var b := M3.MaterialButton.new()
	b.text = ""
	b.icon = icon
	b.accent = accent
	b.text_color = M3.ON_PRIMARY
	b.outlined = false
	b.pressed.connect(func(): AudioManager.sfx("click"))
	hud.add_child(b)
	return b

func _build_overlays() -> void:
	# Pause overlay.
	_pause_overlay = _make_overlay()
	var pc := CenterContainer.new()
	pc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(pc)
	var pcol := VBoxContainer.new()
	pcol.add_theme_constant_override("separation", 20)
	pc.add_child(pcol)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.add_theme_font_size_override("font_size", 60)
	pt.add_theme_color_override("font_color", TEXT)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pcol.add_child(pt)
	pcol.add_child(_menu_button("RESUME", ACCENT, Color("04121a"), _toggle_pause))
	pcol.add_child(_menu_button("SAVE", ACCENT2, TEXT, func(): SaveManager.save_game(); _show_toast("Game saved")))
	pcol.add_child(_menu_button("SETTINGS", SURFACE, TEXT, func(): SaveManager.save_game(); SceneRouter.goto("res://scenes/settings/Settings.tscn")))
	pcol.add_child(_menu_button("QUIT TO TITLE", SURFACE, TEXT, func(): SaveManager.save_game(); SceneRouter.goto("res://scenes/title/Title.tscn")))

	# Craft overlay.
	_craft_overlay = _make_overlay()
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_craft_overlay.add_child(cc)
	var panel := PanelContainer.new()
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.06, 0.10, 0.96)
	psb.corner_radius_top_left = 28
	psb.corner_radius_top_right = 28
	psb.corner_radius_bottom_left = 28
	psb.corner_radius_bottom_right = 28
	psb.border_width_left = 2
	psb.border_width_top = 2
	psb.border_width_right = 2
	psb.border_width_bottom = 2
	psb.border_color = ACCENT2
	psb.content_margin_left = 28
	psb.content_margin_right = 28
	psb.content_margin_top = 24
	psb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", psb)
	cc.add_child(panel)
	var ccol := VBoxContainer.new()
	ccol.add_theme_constant_override("separation", 16)
	panel.add_child(ccol)
	var ct := Label.new()
	ct.text = "FABRICATOR"
	ct.add_theme_font_size_override("font_size", 56)
	ct.add_theme_color_override("font_color", ACCENT2)
	ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ccol.add_child(ct)
	_craft_list = VBoxContainer.new()
	_craft_list.add_theme_constant_override("separation", 12)
	ccol.add_child(_craft_list)
	ccol.add_child(_menu_button("CLOSE", ACCENT, Color("04121a"), _toggle_craft))
	_pause_overlay.visible = false
	_craft_overlay.visible = false

	# Codex overlay.
	_codex_overlay = _make_overlay()
	var dc := CenterContainer.new()
	dc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_overlay.add_child(dc)
	var dpanel := PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.06, 0.10, 0.96)
	dsb.corner_radius_top_left = 28
	dsb.corner_radius_top_right = 28
	dsb.corner_radius_bottom_left = 28
	dsb.corner_radius_bottom_right = 28
	dsb.border_width_left = 2
	dsb.border_width_top = 2
	dsb.border_width_right = 2
	dsb.border_width_bottom = 2
	dsb.border_color = GOLD
	dsb.content_margin_left = 28
	dsb.content_margin_right = 28
	dsb.content_margin_top = 20
	dsb.content_margin_bottom = 20
	dpanel.add_theme_stylebox_override("panel", dsb)
	dc.add_child(dpanel)
	var dcol := VBoxContainer.new()
	dcol.add_theme_constant_override("separation", 12)
	dpanel.add_child(dcol)
	var dt := Label.new()
	dt.text = "CODEX"
	dt.add_theme_font_size_override("font_size", 52)
	dt.add_theme_color_override("font_color", GOLD)
	dt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dcol.add_child(dt)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(680, 720)
	dcol.add_child(scroll)
	_codex_list = VBoxContainer.new()
	_codex_list.add_theme_constant_override("separation", 10)
	_codex_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_codex_list)
	dcol.add_child(_menu_button("CLOSE", GOLD, Color("1a1400"), _toggle_codex))
	_codex_overlay.visible = false

	# Ending overlay (story complete).
	_ending_overlay = _make_overlay()
	var ec := CenterContainer.new()
	ec.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ending_overlay.add_child(ec)
	var ecol := VBoxContainer.new()
	ecol.add_theme_constant_override("separation", 18)
	ec.add_child(ecol)
	var et := Label.new()
	et.text = "THE CENTER OPENS"
	et.add_theme_font_size_override("font_size", 52)
	et.add_theme_color_override("font_color", M3.GOLD)
	et.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ecol.add_child(et)
	var es := Label.new()
	es.text = "The map was the message. The universe answers."
	es.add_theme_font_size_override("font_size", 24)
	es.add_theme_color_override("font_color", M3.TEXT)
	es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ecol.add_child(es)
	ecol.add_child(_menu_button("KEEP EXPLORING", M3.PRIMARY, M3.ON_PRIMARY, func(): _ending_overlay.visible = false))
	_ending_overlay.visible = false

func _make_overlay() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.85)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(dim)
	hud.add_child(c)
	return c

func _menu_button(text: String, accent: Color, tc: Color, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(480, 84)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 30)
	b.add_theme_color_override("font_color", tc)
	b.add_theme_color_override("font_hover_color", tc)
	b.add_theme_color_override("font_pressed_color", tc)
	for st in ["normal", "hover", "pressed", "focus"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = accent if st != "pressed" else accent.darkened(0.2)
		sb.corner_radius_top_left = 22
		sb.corner_radius_top_right = 22
		sb.corner_radius_bottom_left = 22
		sb.corner_radius_bottom_right = 22
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func(): AudioManager.sfx("click"); cb.call())
	return b

func _toggle_pause() -> void:
	_paused = not _paused
	_pause_overlay.visible = _paused
	_craft_overlay.visible = false
	if _paused:
		AudioManager.stop_ambience()
	else:
		AudioManager.play_ambience()

func _toggle_craft() -> void:
	_paused = not _paused
	_craft_overlay.visible = _paused
	_pause_overlay.visible = false
	if _paused:
		AudioManager.stop_ambience()
		_refresh_craft()
	else:
		AudioManager.play_ambience()

func _refresh_craft() -> void:
	for c in _craft_list.get_children():
		c.queue_free()
	for id in Game.RECIPES.keys():
		var r: Dictionary = Game.RECIPES[id]
		var owned: bool = Game.upgrades.has(id)
		var cost_txt := ""
		for k in r.cost.keys():
			cost_txt += "%d %s  " % [r.cost[k], k]
		var label := "%s вЂ” %s\n%s%s" % [r.name, r.desc, cost_txt, "  [OWNED]" if owned else ""]
		var b := _menu_button(label, Color("1b2030"), TEXT, func(): _do_craft(id))
		b.disabled = owned or not Game.can_craft(id)
		b.custom_minimum_size = Vector2(620, 96)
		b.add_theme_font_size_override("font_size", 22)
		if b.disabled:
			b.modulate = Color(0.55, 0.57, 0.68)
		_craft_list.add_child(b)

func _do_craft(id: String) -> void:
	if Game.craft(id):
		AudioManager.sfx("discover")
		_show_toast("Fabricated: %s" % Game.RECIPES[id].name)
		_refresh_craft()
	else:
		AudioManager.sfx("click")

func _toggle_codex() -> void:
	_paused = not _paused
	_codex_overlay.visible = _paused
	_pause_overlay.visible = false
	_craft_overlay.visible = false
	if _paused:
		AudioManager.stop_ambience()
		_refresh_codex()
	else:
		AudioManager.play_ambience()

func _codex_section(title: String, color: Color) -> Label:
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", color)
	return l

func _codex_entry(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(640, 0)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", TEXT)
	return l

func _refresh_codex() -> void:
	for c in _codex_list.get_children():
		c.queue_free()
	_codex_list.add_child(_codex_section("SHIP", GOLD))
	_codex_list.add_child(_codex_entry(Game.active_ship_stats().name))
	_codex_list.add_child(_codex_section("RESOURCES", GOLD))
	_codex_list.add_child(_codex_entry("вЂў Ferrite %d\nвЂў Carbon %d\nвЂў Crystal %d\nвЂў Plasma %d" % [Game.resources.ferrite, Game.resources.carbon, Game.resources.crystal, Game.resources.plasma]))
	_codex_list.add_child(_codex_section("RELICS  (%d)" % Game.relics_found.size(), GOLD))
	if Game.relics_found.is_empty():
		_codex_list.add_child(_codex_entry("None recovered."))
	for id in Game.relics_found:
		_codex_list.add_child(_codex_entry("вЂў " + id))
	_codex_list.add_child(_codex_section("SPECIES  (%d)" % Game.scanned_species.size(), GOLD))
	if Game.scanned_species.is_empty():
		_codex_list.add_child(_codex_entry("No species catalogued."))
	for id in Game.scanned_species.keys():
		_codex_list.add_child(_codex_entry("вЂў " + id))
	_codex_list.add_child(_codex_section("STORY  (%d)" % Game.story_log.size(), GOLD))
	if Game.story_log.is_empty():
		_codex_list.add_child(_codex_entry("The universe is still silent."))
	for e in Game.story_log:
		_codex_list.add_child(_codex_entry("в—† " + e.title))
		_codex_list.add_child(_codex_entry("   " + e.text))

func _mk_label(pos: Vector2, fsize: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(l)
	return l

func _layout_scan() -> void:
	var vs := get_viewport_rect().size
	var margin := 40.0
	var d := minf(190.0, minf(vs.x, vs.y) * 0.28)
	_scan_rect = Rect2(vs.x - margin - d, vs.y - margin - d, d, d)
	var fd := d * 0.7
	_fire_rect = Rect2(vs.x - margin - fd, _scan_rect.position.y - fd - 16, fd, fd)
	if fx:
		fx.queue_redraw()

func _process(delta: float) -> void:
	if _paused:
		return
	# Robot input.
	var dir := Vector2.ZERO
	if _joy_active and _joy_vec.length() > 0.12:
		dir = _joy_vec
	robot.input_dir = dir
	robot.global_position.x = clampf(robot.global_position.x, 30, WORLD - 30)
	robot.global_position.y = clampf(robot.global_position.y, 30, WORLD - 30)

	# Fauna wander.
	for f in fauna:
		var ft: Dictionary = FAUNA_TYPES[f.type]
		var dtr: float = robot.global_position.distance_to(f.pos)
		if f.role == 1 and dtr < 170.0:
			f.vel = (f.pos - robot.global_position).normalized() * 150.0
		elif f.role == 2:
			var prey = null
			var pd := 240.0
			for o in fauna:
				if o != f and o.role != 2:
					var dd: float = f.pos.distance_to(o.pos)
					if dd < pd: pd = dd; prey = o
			if prey != null:
				if pd < 18.0:
					fauna.erase(prey)
					f.timer = 0.0
				else:
					f.vel = (prey.pos - f.pos).normalized() * 120.0
		f.timer -= delta
		if f.timer <= 0.0:
			var a := randf() * TAU
			f.vel = Vector2(cos(a), sin(a)) * randf_range(ft.smin, ft.smax)
			f.timer = randf_range(1.0, 3.0)
		f.pos += f.vel * delta
		if f.pos.x < 40 or f.pos.x > WORLD - 40:
			f.vel.x *= -1
			f.pos.x = clampf(f.pos.x, 40, WORLD - 40)
		if f.pos.y < 40 or f.pos.y > WORLD - 40:
			f.vel.y *= -1
			f.pos.y = clampf(f.pos.y, 40, WORLD - 40)

	# Auto-collect resources.
	for r in resources:
		if not r.collected and robot.global_position.distance_to(r.pos) < COLLECT_RADIUS:
			r.collected = true
			var amt: int = r.amount
			if Game.upgrades.has("tank_1"):
				amt = int(round(amt * 1.25))
			Game.add_resource(r.kind, amt)
			AudioManager.sfx("collect")
			_show_toast("+%d %s" % [amt, r.kind.capitalize()])

	# Hostiles: chase robot within aggro, damage on contact.
	_fire_cd = maxf(0.0, _fire_cd - delta)
	for h in hostiles:
		var et: Dictionary = ENEMY_TYPES[h.type]
		if h.get("boss", false): et = {"speed": 55.0, "dmg": 40.0, "size": 34.0, "color": "ff3a6a"}
		var to: Vector2 = robot.global_position - h.pos
		var dist: float = to.length()
		if dist < 520.0 and dist > 1.0:
			h.vel = to.normalized() * et.speed
		else:
			h.timer -= delta
			if h.timer <= 0.0:
				var a := randf() * TAU
				h.vel = Vector2(cos(a), sin(a)) * 40.0
				h.timer = randf_range(1.0, 2.5)
		h.pos += h.vel * delta
		h.pos.x = clampf(h.pos.x, 40, WORLD - 40)
		h.pos.y = clampf(h.pos.y, 40, WORLD - 40)
		h.flash = maxf(0.0, h.flash - delta)
		h.cool = maxf(0.0, h.get("cool", 0.0) - delta)
		if h.type == 4 and dist < 420.0 and h.get("cool", 0.0) <= 0.0:
			h.cool = 1.6
			projectiles.append({"pos": h.pos, "vel": to.normalized() * 260.0, "t": 3.0})
		if dist < et.size + 22.0:
			_damage(et.dmg)

	# Pickups.
	for pu in pickups:
		pu.t -= delta
		if pu.pos.distance_to(robot.global_position) < 30.0:
			health = minf(max_health, health + 20.0)
			pu.t = 0.0
			AudioManager.sfx("collect")
			_show_toast("Repair +20")
	pickups = pickups.filter(func(pu): return pu.t > 0.0)

	# Projectiles.
	for p in projectiles:
		p.t -= delta
		p.pos += p.vel * delta
		if p.pos.distance_to(robot.global_position) < 22.0:
			_damage(12)
			p.t = 0.0
	projectiles = projectiles.filter(func(p): return p.t > 0.0)

	# Juice: floaters + particles.
	for fl in floaters:
		fl.t -= delta
		fl.pos.y -= 44.0 * delta
	floaters = floaters.filter(func(fl): return fl.t > 0.0)
	for p in particles:
		p.t -= delta
		p.pos += p.vel * delta
		p.vel *= (1.0 - 2.0 * delta)
	particles = particles.filter(func(p): return p.t > 0.0)

	_scan_flash = maxf(0.0, _scan_flash - delta)
	_toast_t = maxf(0.0, _toast_t - delta)
	_toast.modulate.a = clampf(_toast_t, 0.0, 1.0)

	_res_label.text = "Fe %d  Ca %d  Cr %d  Pl %d" % [Game.resources.ferrite, Game.resources.carbon, Game.resources.crystal, Game.resources.plasma]
	var scanned := _count_scanned()
	_info_label.text = "%s   В·   SCANNED %d" % [planet_name, scanned]

	if Game.story_stage >= Game.STORY_ARC.size() and not _ending_done:
		_ending_done = true
		_ending_overlay.visible = true
		AudioManager.sfx("levelup")

	ground.queue_redraw()
	fx.queue_redraw()

func _count_scanned() -> int:
	var n := 0
	for f in flora:
		if f.scanned: n += 1
	for f in fauna:
		if f.scanned: n += 1
	return n

func _input(event: InputEvent) -> void:
	if _paused:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _scan_rect.has_point(event.position):
				_do_scan()
			elif _fire_rect.has_point(event.position):
				_fire()
			elif event.position.x < get_viewport_rect().size.x * 0.6:
				_joy_active = true
				_joy_origin = event.position
				_joy_vec = Vector2.ZERO
		else:
			if _joy_active:
				_joy_active = false
				_joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and _joy_active:
		var d: Vector2 = event.position - _joy_origin
		if d.length() > _joy_radius:
			d = d.normalized() * _joy_radius
		_joy_vec = d / _joy_radius

func _do_scan() -> void:
	_scan_flash = 0.6
	AudioManager.sfx("scan")
	var radius := SCAN_RADIUS * (1.4 if Game.upgrades.has("scanner_1") else 1.0)
	var best = null
	var best_d := radius
	for f in flora:
		if not f.scanned:
			var d: float = robot.global_position.distance_to(f.pos)
			if d < best_d: best_d = d; best = {"kind": "flora", "ref": f}
	for f in fauna:
		if not f.scanned:
			var d: float = robot.global_position.distance_to(f.pos)
			if d < best_d: best_d = d; best = {"kind": "fauna", "ref": f}
	for r in ruins:
		if not r.scanned:
			var d: float = robot.global_position.distance_to(r.pos)
			if d < best_d: best_d = d; best = {"kind": "ruin", "ref": r}
	for a in anomalies:
		if not a.used:
			var d: float = robot.global_position.distance_to(a.pos)
			if d < best_d: best_d = d; best = {"kind": "anomaly", "ref": a}
	if best == null:
		AudioManager.sfx("click")
		_show_toast("No new signals in range")
		return
	var ref = best.ref
	AudioManager.sfx("discover")
	match best.kind:
		"flora":
			ref.scanned = true
			Game.scan_species("flora_%d" % ref.pos.x, {"type": ref.type, "planet": planet_name})
			_show_toast("Flora catalogued  +15 XP")
		"fauna":
			ref.scanned = true
			Game.scan_species("fauna_%d" % ref.pos.x, {"type": ref.type, "planet": planet_name})
			_show_toast("Creature catalogued  +15 XP")
		"ruin":
			ref.scanned = true
			Game.relics_found.append("relic_%d" % ref.pos.x)
			Game.add_resource("crystal", 4)
			Game.add_story("Silent Ruins", "Weathered structures of a vanished civilization. Their purpose is lost, but the alloy is still sound. Salvaged +4 crystal.")
			_show_toast("Relic recovered вЂ” codex updated")
		"anomaly":
			ref.used = true
			Game.add_resource("plasma", 5)
			var lines := [
				"A gravity shear folds space here. Instruments scream, then fall silent. +5 plasma.",
				"A pulsing signal with no source. It resolves into a star-map fragment, then is gone. +5 plasma.",
				"Time stutters. For a moment the stars show a different sky. +5 plasma.",
			]
			Game.add_story("Anomaly " + str(ref.type), lines[ref.type])
			_show_toast("Anomaly resolved вЂ” codex updated")

func _show_toast(t: String) -> void:
	_toast.text = t
	_toast_t = 2.2

func _fire() -> void:
	if _fire_cd > 0.0:
		return
	var w: Dictionary = Game.weapon_def()
	_fire_cd = w.cd
	AudioManager.sfx("fire")
	var col := Color(w.color)
	var range: float = w.range
	var targets: Array = []
	var sorted := hostiles.duplicate()
	sorted.sort_custom(func(a, b): return robot.global_position.distance_to(a.pos) < robot.global_position.distance_to(b.pos))
	for h in sorted:
		if robot.global_position.distance_to(h.pos) <= range:
			targets.append(h)
		if targets.size() >= int(w.count):
			break
	if targets.is_empty():
		_show_toast("No target")
		return
	for h in targets:
		h.hp -= int(w.dmg)
		h.flash = 0.12
		_burst(h.pos, col, 8)
		floaters.append({"pos": h.pos + Vector2(0, -20), "text": "-%d" % int(w.dmg), "t": 0.7, "color": col})
		if h.hp <= 0:
			hostiles.erase(h)
			Game.add_xp(10)
			Game.add_resource("carbon", 1)
			_burst(h.pos, col, 16)
			AudioManager.sfx("explosion")
			if h.type == 5:
				for si in 2:
					hostiles.append({"pos": h.pos + Vector2(randf_range(-20, 20), randf_range(-20, 20)), "vel": Vector2.ZERO, "hp": 1, "maxhp": 1, "timer": 0.0, "type": 2, "flash": 0.0})
			if randf() < 0.3:
				pickups.append({"pos": h.pos, "t": 12.0})
			if h.get("boss", false):
				Game.add_story("The Guardian", "A colossal sentinel, older than the ruins. It falls silent, and the map's center glows. The path is open.")
				Game.credits += 500
				Game.add_resource("plasma", 20)
				_show_toast("GUARDIAN DEFEATED — the center opens")
	if not targets.is_empty():
		_show_toast("Threat neutralized")

func _burst(pos: Vector2, col: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		var sp := randf_range(60, 220)
		particles.append({"pos": pos, "vel": Vector2(cos(a), sin(a)) * sp, "t": randf_range(0.3, 0.6), "color": col})

func _damage(amount: float) -> void:
	if shield_active:
		shield_active = false
		AudioManager.sfx("collect")
		_show_toast("Shield absorbed the hit")
		return
	health -= amount
	AudioManager.sfx("hurt")
	if health <= 0.0:
		health = max_health
		robot.global_position = Vector2(WORLD * 0.5, WORLD * 0.5)
		shield_active = Game.upgrades.has("shield_1")
		_show_toast("Emergency recall вЂ” systems restored")

# ---- Drawing -----------------------------------------------------------
func _draw_ground(ctrl: CanvasItem) -> void:
	ctrl.draw_texture_rect(terrain_tex, Rect2(0, 0, WORLD, WORLD), false)
	# Resources.
	for r in resources:
		if r.collected: continue
		var col := Color("7c5cff")
		match r.kind:
			"ferrite": col = Color("c06a44")
			"carbon": col = Color("5a6b8b")
			"crystal": col = Color("9c7cff")
			"plasma": col = Color("3ad6ff")
		ctrl.draw_circle(r.pos, 20, Color(col.r, col.g, col.b, 0.22))
		ctrl.draw_circle(r.pos, 11, col)
		ctrl.draw_circle(r.pos, 5, col.lightened(0.5))
	# Flora (swaying, every instance unique via ProcGen).
	for f in flora:
		var p: Dictionary = f.p
		var col := ProcGen.color(p)
		var near: float = clampf(1.0 - robot.global_position.distance_to(f.pos) / 220.0, 0.0, 1.0)
		var sway: float = sin(Time.get_ticks_msec() * (0.001 + near * 0.004) * p.bob_speed + f.phase) * (6.0 + near * 10.0) * p.size
		var base: Vector2 = f.pos
		var fh: float = 30.0 * p.size
		ctrl.draw_line(base, base + Vector2(sway, -fh), col.darkened(0.2), 4.0)
		var top := base + Vector2(sway, -fh)
		if p.glow:
			ctrl.draw_circle(top, 14, Color(ProcGen.glow_color(p).r, ProcGen.glow_color(p).g, ProcGen.glow_color(p).b, 0.25))
		match p.shape:
			0: ctrl.draw_circle(top, 8 * p.size, col)
			1: ctrl.draw_circle(top, 7 * p.size, col); ctrl.draw_circle(top, 3, col.lightened(0.5))
			2: ctrl.draw_colored_polygon(PackedVector2Array([top + Vector2(0, -12 * p.size), top + Vector2(9 * p.size, 6), top + Vector2(-9 * p.size, 6)]), col)
			3: ctrl.draw_circle(top, 6 * p.size, col); ctrl.draw_line(top, top + Vector2(0, -10 * p.size), col, 3.0); ctrl.draw_circle(top + Vector2(0, -10 * p.size), 4, col)
			4: for pi in 3: ctrl.draw_circle(top + Vector2(-6 + pi * 6, 0), 5 * p.size, col)
		if f.scanned:
			ctrl.draw_arc(top, 12, 0, TAU, 14, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.8), 2.0)
	# Fauna (wandering, every instance unique via ProcGen).
	for f in fauna:
		var p: Dictionary = f.p
		var col := ProcGen.color(p)
		var sz: float = 11.0 * p.size
		var bob: float = sin(Time.get_ticks_msec() * 0.001 * p.bob_speed + f.phase) * 2.0
		var q: Vector2 = f.pos + Vector2(0, bob)
		# limbs
		for li in p.limbs:
			var la: float = TAU * float(li) / maxf(1.0, p.limbs) + f.phase
			var lp: Vector2 = q + Vector2(cos(la), sin(la)) * sz * p.limb_len
			ctrl.draw_line(q, lp, col.darkened(0.3), 2.5)
		if p.glow:
			ctrl.draw_circle(q, sz + 6, Color(ProcGen.glow_color(p).r, ProcGen.glow_color(p).g, ProcGen.glow_color(p).b, 0.2))
		ctrl.draw_circle(q + Vector2(0, 3), sz + 2, Color(0, 0, 0, 0.3))
		# body shape variants
		match p.shape:
			0: ctrl.draw_circle(q, sz, col)
			1: ctrl.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -sz), q + Vector2(sz, sz * 0.6), q + Vector2(-sz, sz * 0.6)]), col)
			2: ctrl.draw_rect(Rect2(q - Vector2(sz, sz * 0.7), Vector2(sz * 2, sz * 1.4)), col)
			3: ctrl.draw_circle(q, sz, col); ctrl.draw_circle(q + Vector2(sz * 0.7, 0), sz * 0.6, col)
			4: ctrl.draw_colored_polygon(PackedVector2Array([q + Vector2(-sz, 0), q + Vector2(0, -sz), q + Vector2(sz, 0), q + Vector2(0, sz)]), col)
		# pattern
		if p.pattern == 1:
			for pi in 3: ctrl.draw_circle(q + Vector2(-sz * 0.5 + pi * sz * 0.5, sz * 0.2), 2, col.darkened(0.4))
		elif p.pattern == 2:
			ctrl.draw_line(q + Vector2(-sz, 0), q + Vector2(sz, 0), col.lightened(0.4), 2.0)
		elif p.pattern == 3:
			ctrl.draw_arc(q, sz * 0.6, 0, TAU, 16, col.lightened(0.5), 2.0)
		# eyes
		for ei in p.eyes:
			var ex := -sz * 0.4 + (sz * 0.8) * (float(ei) / maxf(1.0, p.eyes - 1) if p.eyes > 1 else 0.5)
			ctrl.draw_circle(q + Vector2(ex, -sz * 0.3), 3, Color(1, 1, 1, 0.95))
			ctrl.draw_circle(q + Vector2(ex, -sz * 0.3), 1.5, Color(0, 0, 0, 0.8))
		if p.tail:
			ctrl.draw_line(q + Vector2(-sz, 0), q + Vector2(-sz - 8, bob), col.darkened(0.2), 3.0)
		if f.scanned:
			ctrl.draw_arc(q, sz + 5, 0, TAU, 14, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.8), 2.0)
	# Ruins (abandoned structures).
	for r in ruins:
		var p: Vector2 = r.pos
		var glow := 0.3 + 0.2 * sin(Time.get_ticks_msec() * 0.003)
		ctrl.draw_circle(p, 40, Color(ACCENT2.r, ACCENT2.g, ACCENT2.b, 0.12))
		ctrl.draw_rect(Rect2(p + Vector2(-26, -30), Vector2(52, 60)), Color("3a4160"))
		ctrl.draw_rect(Rect2(p + Vector2(-18, -18), Vector2(14, 40)), Color("2a3050"))
		ctrl.draw_rect(Rect2(p + Vector2(4, -10), Vector2(14, 32)), Color("2a3050"))
		ctrl.draw_rect(Rect2(p + Vector2(-30, 26), Vector2(60, 8)), Color("4a5278"))
		if not r.scanned:
			ctrl.draw_circle(p + Vector2(0, -6), 6, Color(ACCENT2.r, ACCENT2.g, ACCENT2.b, glow + 0.4))
	# Anomalies (glowing rifts).
	for a in anomalies:
		if a.used: continue
		var p: Vector2 = a.pos
		var t := Time.get_ticks_msec() * 0.004
		var col := Color("3ad6ff")
		if a.type == 1: col = Color("ff7cf0")
		elif a.type == 2: col = Color("ffd36b")
		for k in 3:
			var rr := 26 + k * 10 + sin(t + k) * 4
			ctrl.draw_arc(p, rr, t + k, t + k + PI * 1.3, 24, Color(col.r, col.g, col.b, 0.5 - k * 0.12), 3.0)
		ctrl.draw_circle(p, 10, Color(col.r, col.g, col.b, 0.8))
	# Hostiles (aggressive creatures, varied types).
	for h in hostiles:
		var et: Dictionary = ENEMY_TYPES[h.type]
		if h.get("boss", false): et = {"speed": 55.0, "dmg": 40.0, "size": 34.0, "color": "ff3a6a"}
		var col := Color(et.color)
		if h.flash > 0.0:
			col = Color(1, 1, 1)
		var sz: float = et.size
		ctrl.draw_circle(h.pos + Vector2(0, 3), sz + 2, Color(0, 0, 0, 0.35))
		ctrl.draw_circle(h.pos, sz, col)
		# angry eyes
		ctrl.draw_circle(h.pos + Vector2(-4, -3), 3.5, Color(1, 1, 1, 0.95))
		ctrl.draw_circle(h.pos + Vector2(4, -3), 3.5, Color(1, 1, 1, 0.95))
		ctrl.draw_circle(h.pos + Vector2(-4, -3), 2, Color(0, 0, 0, 0.85))
		ctrl.draw_circle(h.pos + Vector2(4, -3), 2, Color(0, 0, 0, 0.85))
		# hp pips
		var maxhp: int = h.maxhp
		for pi in maxhp:
			ctrl.draw_circle(h.pos + Vector2(-(maxhp - 1) * 5 + pi * 10, -sz - 8), 3, Color(et.color) if pi < h.hp else Color(0, 0, 0, 0.4))
	# Particles.
	for p in particles:
		ctrl.draw_circle(p.pos, 3, Color(p.color.r, p.color.g, p.color.b, clampf(p.t * 2.0, 0.0, 1.0)))
	# Floating combat text.
	for fl in floaters:
		ctrl.draw_string(ThemeDB.fallback_font, fl.pos, fl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(fl.color.r, fl.color.g, fl.color.b, clampf(fl.t * 1.5, 0.0, 1.0)))

func _draw_fx(ctrl: Control) -> void:
	if _joy_active:
		ctrl.draw_circle(_joy_origin, _joy_radius, Color(1, 1, 1, 0.05))
		ctrl.draw_arc(_joy_origin, _joy_radius, 0, TAU, 44, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35), 2.0)
		ctrl.draw_circle(_joy_origin + _joy_vec * _joy_radius, 44, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5))
	# Scan button.
	var bc := _scan_rect.get_center()
	var br := _scan_rect.size.x * 0.5
	ctrl.draw_circle(bc, br, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.2 + _scan_flash))
	ctrl.draw_arc(bc, br, 0, TAU, 44, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.8), 3.0)
	var fs := int(br * 0.34)
	ctrl.draw_string(ThemeDB.fallback_font, bc + Vector2(-br * 0.5, fs * 0.35), "SCAN", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ACCENT)
	# Scan pulse ring.
	if _scan_flash > 0.0:
		var rr := (0.6 - _scan_flash) / 0.6 * SCAN_RADIUS
		ctrl.draw_arc(robot.global_position, rr, 0, TAU, 48, Color(ACCENT.r, ACCENT.g, ACCENT.b, _scan_flash * 0.5), 2.0)
	# Health bar (top-center).
	var vs := get_viewport_rect().size
	var hb_w := 360.0
	var hb := Rect2(vs.x * 0.5 - hb_w * 0.5, 40, hb_w, 26)
	ctrl.draw_rect(Rect2(hb.position - Vector2(3, 3), hb.size + Vector2(6, 6)), Color(0, 0, 0, 0.5))
	ctrl.draw_rect(hb, Color("2b3350"))
	var frac: float = clampf(health / max_health, 0.0, 1.0)
	var hcol := Color("4fce7a") if frac > 0.5 else (Color("ffd36b") if frac > 0.25 else Color("ff5a5a"))
	ctrl.draw_rect(Rect2(hb.position, Vector2(hb_w * frac, hb.size.y)), hcol)
	ctrl.draw_string(ThemeDB.fallback_font, hb.position + Vector2(8, 20), "%d%%" % int(frac * 100), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("04121a"))
	if shield_active:
		ctrl.draw_rect(Rect2(hb.position + Vector2(0, -8), Vector2(hb_w, 4)), Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.9))
	# Radar (top-left, under resource panel).
	var rc := Vector2(150, 250)
	var rr := 92.0
	var rng2 := 1000.0
	ctrl.draw_circle(rc, rr, Color(0, 0, 0, 0.45))
	ctrl.draw_arc(rc, rr, 0, TAU, 40, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.5), 2.0)
	for r in ruins:
		var d: Vector2 = (r.pos - robot.global_position) / rng2 * rr
		if d.length() <= rr: ctrl.draw_circle(rc + d, 5, ACCENT2)
	for a in anomalies:
		if not a.used:
			var d: Vector2 = (a.pos - robot.global_position) / rng2 * rr
			if d.length() <= rr: ctrl.draw_circle(rc + d, 5, GOLD)
	for h in hostiles:
		var d: Vector2 = (h.pos - robot.global_position) / rng2 * rr
		if d.length() <= rr: ctrl.draw_circle(rc + d, 4, Color("ff5a5a"))
	ctrl.draw_circle(rc, 4, TEXT)

	# Fire button.
	var fc := _fire_rect.get_center()
	var fr := _fire_rect.size.x * 0.5
	var ready := _fire_cd <= 0.0
	ctrl.draw_circle(fc, fr, Color(1.0, 0.35, 0.35, 0.85 if ready else 0.4))
	ctrl.draw_arc(fc, fr, 0, TAU, 40, Color(1, 0.6, 0.6, 0.9), 3.0)
	var ffs := int(fr * 0.34)
	ctrl.draw_string(ThemeDB.fallback_font, fc + Vector2(-fr * 0.5, ffs * 0.35), "FIRE", HORIZONTAL_ALIGNMENT_LEFT, -1, ffs, Color("1a0808"))



