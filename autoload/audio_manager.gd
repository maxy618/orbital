extends Node
## AudioManager — audio buses, volume settings, and playback helpers.
## Buses: Music, SFX, Ambience (created at runtime so the project has no
## external .tres dependency). Sounds are added as they are sourced.

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

var volumes := {
	BUS_MUSIC: 0.8,
	BUS_SFX: 0.9,
	BUS_AMBIENCE: 0.7,
}
var muted := false

func _ready() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	_ensure_bus(BUS_AMBIENCE)
	_apply_volumes()

func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")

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
			var v: float = volumes[bus_name]
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.0001)))

func play_sfx(stream: AudioStream, parent: Node = null) -> void:
	if stream == null:
		return
	var host := parent if parent != null else self
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = BUS_SFX
	host.add_child(p)
	p.finished.connect(p.queue_free)
	p.play()