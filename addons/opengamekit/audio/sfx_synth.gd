class_name OGKSfxSynth
extends RefCounted
## Generates short sound effects procedurally as [AudioStreamWAV].
##
## Zero asset files, zero licensing questions, a few KB of RAM per effect.
## Generation is deterministic (seeded noise) so builds are reproducible.
## [codeblock]
## var blip := OGKSfxSynth.generate({"wave": "square", "freq": 880.0, "freq_end": 1320.0, "duration": 0.08})
## OGK.audio.register(&"gem", blip)
## [/codeblock]
## Parameters (all optional): [code]wave[/code] ("sine", "square", "triangle",
## "saw", "noise"), [code]freq[/code], [code]freq_end[/code] (Hz, linear sweep),
## [code]duration[/code] (s), [code]attack[/code] (s), [code]volume[/code] (0..1),
## [code]seed[/code] (noise), [code]mix_rate[/code] (Hz).

const DEFAULTS := {
	"wave": "sine",
	"freq": 440.0,
	"freq_end": -1.0,
	"duration": 0.15,
	"attack": 0.005,
	"volume": 0.6,
	"seed": 1,
	"mix_rate": 22050,
}
const MAX_DURATION := 2.0
const PCM_MAX := 32767.0

static var _wave_fns: Dictionary = {
	"sine": func(phase: float, _rng: RandomNumberGenerator) -> float: return sin(phase * TAU),
	"square": func(phase: float, _rng: RandomNumberGenerator) -> float: return 1.0 if fmod(phase, 1.0) < 0.5 else -1.0,
	"triangle":
	func(phase: float, _rng: RandomNumberGenerator) -> float: return 4.0 * absf(fmod(phase, 1.0) - 0.5) - 1.0,
	"saw": func(phase: float, _rng: RandomNumberGenerator) -> float: return 2.0 * fmod(phase, 1.0) - 1.0,
	"noise": func(_phase: float, rng: RandomNumberGenerator) -> float: return rng.randf_range(-1.0, 1.0),
}


## Builds a mono 16-bit [AudioStreamWAV] from [param params]. O(samples).
static func generate(params: Dictionary) -> AudioStreamWAV:
	var p := DEFAULTS.merged(params, true)
	var wave_name := String(p["wave"])
	assert(_wave_fns.has(wave_name), "Unknown wave: %s" % wave_name)
	var wave_fn: Callable = _wave_fns[wave_name]
	var mix_rate := int(p["mix_rate"])
	var duration := clampf(float(p["duration"]), 0.01, MAX_DURATION)
	var sample_count := int(duration * mix_rate)
	var freq_start := float(p["freq"])
	var freq_end := float(p["freq_end"]) if float(p["freq_end"]) > 0.0 else freq_start
	var attack := maxf(float(p["attack"]), 0.001)
	var volume := clampf(float(p["volume"]), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(p["seed"])

	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for i in sample_count:
		var t := float(i) / mix_rate
		var progress := t / duration
		phase += lerpf(freq_start, freq_end, progress) / mix_rate
		var envelope := minf(t / attack, 1.0) * pow(1.0 - progress, 2.0)
		var sample: float = wave_fn.call(phase, rng)
		data.encode_s16(i * 2, int(sample * envelope * volume * PCM_MAX))

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = data
	return stream
