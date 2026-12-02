extends Node
## AudioManager — buses, volume settings, music/ambience loops and SFX.
## All sounds are original synthesized WAVs in assets/audio (no licensing).

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

const SFX := ["click", "hover", "scan", "collect", "discover", "land", "fire", "hit", "explosion", "levelup", "hurt", "warp"]

var volumes := {
	BUS_MUSIC: 0.7,
	BUS_SFX: 0.9,
	BUS_AMBIENCE: 0.6,
}
var muted := false

var _streams := {}
var _music: AudioStreamPlayer
var _amb: AudioStreamPlayer

func _ready() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	_ensure_bus(BUS_AMBIENCE)
	for n in SFX:
		_streams[n] = load("res://assets/audio/%s.wav" % n)
	_music = _mk_loop("res://assets/audio/music.wav", BUS_MUSIC)
	_amb = _mk_loop("res://assets/audio/ambient.wav", BUS_AMBIENCE)
	_apply_volumes()

func _mk_loop(path: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var st = load(path)
	if st is AudioStreamWAV:
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_end = st.data.size() / 2
	p.stream = st
	p.bus = bus
	add_child(p)
	return p

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

func play_music() -> void:
	if _music and not _music.playing:
		_music.play()

func play_ambience() -> void:
	if _amb and not _amb.playing:
		_amb.play()

func stop_ambience() -> void:
	if _amb:
		_amb.stop()

func sfx(name: String) -> void:
	if not _streams.has(name):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _streams[name]
	p.bus = BUS_SFX
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func set_volume(bus_name: String, value: float) -> void:
	volumes[bus_name] = clampf(value, 0.0, 1.0)
	_apply_volumes()

func set_muted(value: bool) -> void:
	muted = value
	AudioServer.set_bus_mute(0, muted)

func _apply_volumes() -> void:
	for bus_name in volumes.keys():
		var idx := AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(volumes[bus_name]), 0.0001)))