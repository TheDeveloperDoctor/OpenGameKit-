extends OGKTestCase


func test_generates_expected_sample_count() -> void:
	var stream := OGKSfxSynth.generate({"duration": 0.1, "mix_rate": 22050})
	assert_eq(stream.data.size(), 2205 * 2)
	assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_false(stream.stereo)


func test_every_wave_produces_audible_signal() -> void:
	for wave: String in ["sine", "square", "triangle", "saw", "noise"]:
		var stream := OGKSfxSynth.generate({"wave": wave, "duration": 0.05})
		var peak := 0
		for i in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(i)))
		assert_true(peak > 1000, "%s wave should be audible (peak %d)" % [wave, peak])


func test_noise_is_deterministic_per_seed() -> void:
	var a := OGKSfxSynth.generate({"wave": "noise", "seed": 7, "duration": 0.02})
	var b := OGKSfxSynth.generate({"wave": "noise", "seed": 7, "duration": 0.02})
	var c := OGKSfxSynth.generate({"wave": "noise", "seed": 8, "duration": 0.02})
	assert_eq(a.data, b.data)
	assert_ne(a.data, c.data)


func test_duration_is_clamped() -> void:
	var stream := OGKSfxSynth.generate({"duration": 60.0, "mix_rate": 8000})
	assert_eq(stream.data.size(), int(OGKSfxSynth.MAX_DURATION * 8000) * 2)
