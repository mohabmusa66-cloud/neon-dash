extends Node

## SoundManager: Procedural retro/neon sound effects generated in memory (zero external files needed)

var _players: Dictionary = {}

func _ready() -> void:
	_players["coin"] = _make_player(_gen_tone(880.0, 1320.0, 0.12, 0.35))
	_players["jump"] = _make_player(_gen_tone(260.0, 580.0, 0.14, 0.3))
	_players["shield"] = _make_player(_gen_tone(440.0, 880.0, 0.25, 0.35))
	_players["hit"] = _make_player(_gen_noise_hit(0.22, 0.45))
	_players["click"] = _make_player(_gen_tone(620.0, 740.0, 0.06, 0.25))

func play(sfx_name: String) -> void:
	if not GameManager.sound_enabled:
		return
	if _players.has(sfx_name):
		var p: AudioStreamPlayer = _players[sfx_name]
		p.play()

func _make_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p

func _gen_tone(freq_start: float, freq_end: float, duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var num_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var phase := 0.0
	for i in range(num_samples):
		var t := float(i) / float(num_samples)
		var freq := lerpf(freq_start, freq_end, t)
		var env := (1.0 - t) * volume
		phase += TAU * freq / float(sample_rate)
		var sample_val := int(clampf(sin(phase) * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_val & 0xFF
		data[i * 2 + 1] = (sample_val >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	return wav

func _gen_noise_hit(duration: float, volume: float) -> AudioStreamWAV:
	var sample_rate := 22050
	var num_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var phase := 0.0
	for i in range(num_samples):
		var t := float(i) / float(num_samples)
		var env := (1.0 - t) * (1.0 - t) * volume
		phase += TAU * lerpf(150.0, 45.0, t) / float(sample_rate)
		var raw := sin(phase) * 0.6 + randf_range(-0.4, 0.4)
		var sample_val := int(clampf(raw * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_val & 0xFF
		data[i * 2 + 1] = (sample_val >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.data = data
	return wav
