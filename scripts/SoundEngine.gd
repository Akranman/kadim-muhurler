class_name SoundEngine
extends Node

# Rebuilt v0.6.0 Layered 44.1kHz Procedural Combat Audio Engine (12-voice pool, 0 external files)

const SAMPLE_RATE := 44100
const POOL_SIZE := 12

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _pool_idx := 0


func _ready() -> void:
	for _i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -5.5
		add_child(p)
		_players.append(p)

	_streams["seal_select"] = _make_layer(760.0, 1020.0, 0.055, 0.22, "sine", 0.0, 1480.0, 0.08)
	_streams["seal_0"] = _make_layer(190.0, 310.0, 0.16, 0.34, "triangle", 0.08, 620.0, 0.14) # KUVVET
	_streams["seal_1"] = _make_noise_layer(290.0, 140.0, 0.20, 0.34, 0.58)                    # ALEV
	_streams["seal_2"] = _make_layer(620.0, 980.0, 0.13, 0.28, "saw", 0.30, 1340.0, 0.12)      # ŞOK
	_streams["seal_3"] = _make_layer(195.0, 88.0, 0.22, 0.36, "triangle", 0.16, 390.0, 0.14)   # GÖLGE

	_streams["spell_formed"] = _make_chord([293.66, 440.0, 587.33, 880.0], 0.36, 0.30)
	_streams["quick_bolt"] = _make_noise_layer(540.0, 260.0, 0.11, 0.26, 0.35)
	_streams["cast_single"] = _make_noise_layer(300.0, 98.0, 0.24, 0.38, 0.45)
	_streams["cast_wave"] = _make_noise_layer(210.0, 62.0, 0.34, 0.44, 0.62)
	_streams["cast_chain"] = _make_layer(940.0, 280.0, 0.19, 0.32, "saw", 0.36, 1680.0, 0.14)
	_streams["cast_beam"] = _make_noise_layer(420.0, 180.0, 0.42, 0.30, 0.40)
	_streams["cast_fusion"] = _make_fusion_boom()

	_streams["hit"] = _make_layer(580.0, 185.0, 0.075, 0.28, "triangle", 0.10, 920.0, 0.08)
	_streams["crit_hit"] = _make_layer(880.0, 240.0, 0.12, 0.38, "saw", 0.18, 1760.0, 0.18)
	_streams["reaction"] = _make_chord([392.0, 587.33, 783.99], 0.28, 0.34)
	_streams["kill_shatter"] = _make_noise_layer(760.0, 120.0, 0.22, 0.34, 0.55)
	_streams["hurt"] = _make_noise_layer(145.0, 48.0, 0.26, 0.44, 0.48)
	_streams["dash"] = _make_noise_layer(580.0, 180.0, 0.16, 0.28, 0.72)
	_streams["footstep"] = _make_noise_layer(125.0, 58.0, 0.055, 0.10, 0.65)


func play(sfx_name: String, pitch_jitter: float = 0.05) -> void:
	if not _streams.has(sfx_name) or _players.is_empty():
		return
	var player := _players[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _players.size()
	player.stream = _streams[sfx_name]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


func _make_layer(f0: float, f1: float, dur: float, amp: float, wave: String, noise_mix: float, chime_f: float, chime_amp: float) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	var chime_phase := 0.0
	var lp := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		chime_phase += TAU * chime_f / float(SAMPLE_RATE)
		var v := 0.0
		match wave:
			"sine":
				v = sin(phase)
			"triangle":
				v = 2.0 * absf(2.0 * fmod(phase / TAU, 1.0) - 1.0) - 1.0
			"saw":
				v = 2.0 * fmod(phase / TAU, 1.0) - 1.0
		if noise_mix > 0.0:
			lp = lerpf(lp, randf_range(-1.0, 1.0), 0.25)
			v = lerpf(v, lp, noise_mix)
		var env := minf(1.0, t * 28.0) * pow(1.0 - t, 1.45)
		var chime := sin(chime_phase) * chime_amp * pow(1.0 - t, 2.2)
		data.encode_s16(i * 2, int(clampf((v * env * amp + chime), -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_noise_layer(f0: float, f1: float, dur: float, amp: float, noise_mix: float) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	var lp := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var freq := lerpf(f0, f1, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var tone := sin(phase) * 0.65 + (2.0 * fmod(phase / TAU, 1.0) - 1.0) * 0.35
		lp = lerpf(lp, randf_range(-1.0, 1.0), lerpf(0.45, 0.09, t))
		var env := minf(1.0, t * 26.0) * pow(1.0 - t, 1.25)
		var v := lerpf(tone, lp, noise_mix) * env * amp
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_fusion_boom() -> AudioStreamWAV:
	var dur := 0.65
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var sub_phase := 0.0
	var lp := 0.0
	for i in range(samples):
		var t := float(i) / float(samples)
		var sub_f := lerpf(160.0, 38.0, minf(1.0, t * 1.4))
		sub_phase += TAU * sub_f / float(SAMPLE_RATE)
		var sub := sin(sub_phase) * 0.72
		lp = lerpf(lp, randf_range(-1.0, 1.0), lerpf(0.35, 0.05, t))
		var env := minf(1.0, t * 32.0) * pow(1.0 - t, 1.05)
		var v := (sub + lp * 0.48) * env * 0.62
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _make_chord(freqs: Array, dur: float, amp: float) -> AudioStreamWAV:
	var samples := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var time_s := float(i) / float(SAMPLE_RATE)
		var sum := 0.0
		for j in range(freqs.size()):
			var delay := float(j) * 0.036
			if time_s >= delay:
				var lt := (time_s - delay) / maxf(0.04, dur - delay)
				var env := minf(1.0, lt * 22.0) * pow(maxf(0.0, 1.0 - lt), 1.45)
				sum += sin(TAU * float(freqs[j]) * (time_s - delay)) * env
		var val := sum / maxf(1.0, float(freqs.size())) * amp
		data.encode_s16(i * 2, int(clampf(val, -1.0, 1.0) * 32767.0))
	return _wrap_wav(data)


func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
