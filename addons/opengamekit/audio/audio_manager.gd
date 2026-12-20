class_name OGKAudioManager
extends Node
## Named sound playback over a fixed voice pool, plus bus volume control.
##
## A fixed pool keeps audio cost predictable on low-end devices: when all voices
## are busy the oldest one is reused. Buses [code]Music[/code] and [code]SFX[/code]
## are created at runtime if the project has no bus layout.

const BUS_MASTER := &"Master"
const BUS_MUSIC := &"Music"
const BUS_SFX := &"SFX"
const SILENCE_THRESHOLD := 0.001

@export var voice_count: int = 8

var _streams: Dictionary = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_ensure_bus(BUS_MUSIC)
	_ensure_bus(BUS_SFX)
	for i in voice_count:
		var player := AudioStreamPlayer.new()
		player.bus = BUS_SFX
		add_child(player)
		_voices.append(player)


## Stops every voice; also releases playbacks cleanly at shutdown.
func stop_all() -> void:
	for voice in _voices:
		voice.stop()
		voice.stream = null


func _exit_tree() -> void:
	stop_all()


## Registers [param stream] under [param sound_name], replacing any previous one.
func register(sound_name: StringName, stream: AudioStream) -> void:
	_streams[sound_name] = stream


func has_sound(sound_name: StringName) -> bool:
	return _streams.has(sound_name)


## Plays a registered sound. [param pitch_jitter] randomises pitch by ±value to
## avoid repetition fatigue. Unknown names warn once per call site in debug.
func play(sound_name: StringName, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void:
	if not _streams.has(sound_name):
		push_warning("OGKAudioManager: unknown sound %s" % sound_name)
		return
	if _voices.is_empty():
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	voice.stream = _streams[sound_name]
	voice.pitch_scale = 1.0 + _rng.randf_range(-pitch_jitter, pitch_jitter)
	voice.volume_db = volume_db
	voice.play()


## Sets a bus volume from a linear 0..1 value (mutes at ~0).
func set_bus_volume(bus: StringName, linear: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		push_warning("OGKAudioManager: missing bus %s" % bus)
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value < SILENCE_THRESHOLD)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, SILENCE_THRESHOLD)))


static func _ensure_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, BUS_MASTER)
