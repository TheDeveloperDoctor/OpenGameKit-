# OGKAudioManager

*extends Node* · source: [`addons/opengamekit/audio/audio_manager.gd`](../../addons/opengamekit/audio/audio_manager.gd)

Named sound playback over a fixed voice pool, plus bus volume control.

A fixed pool keeps audio cost predictable on low-end devices: when all voices
are busy the oldest one is reused. Buses ``Music and ``SFX
are created at runtime if the project has no bus layout.

## Exported properties

- `voice_count: int`

## Methods

### `func stop_all() -> void`

Stops every voice; also releases playbacks cleanly at shutdown.

### `func register(sound_name: StringName, stream: AudioStream) -> void`

Registers `stream` under `sound_name`, replacing any previous one.

### `func has_sound(sound_name: StringName) -> bool`

### `func play(sound_name: StringName, pitch_jitter: float = 0.0, volume_db: float = 0.0) -> void`

Plays a registered sound. `pitch_jitter` randomises pitch by ±value to
avoid repetition fatigue. Unknown names warn once per call site in debug.

### `func set_bus_volume(bus: StringName, linear: float) -> void`

Sets a bus volume from a linear 0..1 value (mutes at ~0).
