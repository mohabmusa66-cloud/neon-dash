extends Node

## SoundManager: Procedural SFX + upbeat looping synth bassline (zero external files needed)

var _players: Dictionary = {}
var _music_player: AudioStreamPlayer

func _ready() -> void:
	_players["coin"] = _make_player(_gen_tone(880.0, 1320.0, 0.12, 0.35))
	_players["jump"] = _make_player(_gen_tone(260.0, 580.0, 0.14, 0.3))
	_players["shield"] = _make_player(_gen_tone(440.0, 880.0, 0.25, 0.35))
	_players["near_miss"] = _make_player(_gen_tone(520.0, 1040.0, 0.18, 0.28))
	_players["win"] = _make_player(_gen_tone(523.0, 1046.0, 0.45, 0.4))
	_players["hit"] = _make_player(_gen_noise_hit(0.22, 0.45))
	_players["click"] = _make_player(_gen_tone(620.0, 740.0, 0.06, 0.25))

	_music_player = AudioStreamPlayer.new()
	_music_player.stream = _gen_bg_beat()
	_music_player.volume_db = -10.0
	add_child(_music_player)

func play(sfx_name: String) -> void:
	if not GameManager.sound_enabled:
		return
	if _players.has(sfx_name):
		var p: AudioStreamPlayer = _players[sfx_name]
		p.play()

func start_music() -> void:
	if not GameManager.sound_enabled:
		return
	if _music_player and not _music_player.playing:
		_music_player.play()

func stop_music() -> void:
	if _music_player and _music_player.playing:
		_music_player.stop()

func _make_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	return p

func _gen_bg_beat() -> AudioStreamWAV:
	# 2.0-second 120 BPM upbeat synth bass & arp loop
	var sample_rate := 22050
	var duration := 2.0
	var num_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	var notes := [130.81, 130.81, 155.56, 174.61, 196.0, 174.61, 155.56, 146.83] # C3 minor/groove
	var step_len := num_samples / notes.size()
	var phase := 0.0
	var arp_phase := 0.0

	for i in range(num_samples):
		var step := mini(i / step_len, notes.size() - 1)
		var local_t := float(i % step_len) / float(step_len)
		var freq: float = notes[step]
		var arp_freq: float = freq * (2.0 if (step % 2 == 0) else 3.0)
		phase += TAU * freq / float(sample_rate)
		arp_phase += TAU * arp_freq / float(sample_rate)

		var env := (1.0 - local_t * 0.65) * 0.22
		var bass := sin(phase) * 0.7 + sin(phase * 2.0) * 0.2
		var arp := sin(arp_phase) * 0.25 * (1.0 - local_t)
		var sample_val := int(clampf((bass + arp) * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = sample_val & 0xFF
		data[i * 2 + 1] = (sample_val >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = num_samples
	wav.data = data
	return wav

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
