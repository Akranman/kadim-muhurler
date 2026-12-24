class_name SoundEngine
extends Node

const SAMPLE_RATE := 22050
const POOL_SIZE := 8

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_idx := 0


func _ready() -> void:
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.0
		add_child(p)
		_players.append(p)

	_streams["seal_select"] = _make_tone(330.0, 410.0, 0.08, 0.25, "sine")
	_streams["seal_0"] = _make_tone(240.0, 340.0, 0.16, 0.35, "triangle")
	_streams["seal_1"] = _make_tone(310.0, 440.0, 0.16, 0.35, "triangle")
	_streams["seal_2"] = _make_tone(520.0, 740.0, 0.14, 0.32, "saw")
	_streams["seal_3"] = _make_tone(180.0, 125.0, 0.19, 0.38, "triangle")
	_streams["spell_formed"] = _make_chord([293.66, 440.0, 587.33], 0.34, 0.28)
	_streams["cast_single"] = _make_noise_tone(280.0, 110.0, 0.22, 0.36)
	_streams["cast_fusion"] = _make_noise_tone(170.0, 48.0, 0.52, 0.55)
	_streams["hit"] = _make_tone(540.0, 220.0, 0.075, 0.28, "triangle")
	_streams["crit_hit"] = _make_tone(820.0, 260.0, 0.11, 0.38, "saw")
	_streams["hurt"] = _make_noise_tone(140.0, 52.0, 0.24, 0.45)
	_streams["dash"] = _make_noise_tone(520.0, 190.0, 0.16, 0.26)


func play(sfx_name: String, pitch_jitter: float = 0.05) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var player := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func _make_tone(f0: float, f1: float, dur: float, amp: float, wave: String) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var v := 0.0
		match wave:
			"sine":
				v = sin(phase)
			"triangle":
				v = 2.0 * absf(2.0 * fmod(phase / TAU, 1.0) - 1.0) - 1.0
			"saw":
				v = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var env := minf(1.0, t * 18.0) * pow(1.0 - t, 1.4)
		data.encode_s16(i * 2, int(clampf(v * env * amp, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(samples)
		var time_s := float(i) / float(SAMPLE_RATE)
		var sum := 0.0
		for j in range(freqs.size()):
			var delay := float(j) * 0.045
			if time_s >= delay:
				var lt := (time_s - delay) / maxf(0.05, dur - delay)
				var env := minf(1.0, lt * 16.0) * pow(maxf(0.0, 1.0 - lt), 1.3)
				sum += sin(TAU * float(freqs[j]) * (time_s - delay)) * env
		var val := sum / float(freqs.size()) * amp
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_noise_tone(f0: float, f1: float, dur: float, amp: float) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone := 2.0 * fmod(phase / TAU, 1.0) - 1.0
		var noise := randf_range(-1.0, 1.0)
		var env := minf(1.0, t * 24.0) * pow(1.0 - t, 1.25)
		var v := (tone * 0.55 + noise * 0.45) * env * amp
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
