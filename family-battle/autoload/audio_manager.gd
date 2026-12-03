extends Node

enum Cue { COUNTDOWN, START, FINISH, PUCK_WALL, PUCK_PADDLE, GOAL, CAST, BITE, MISS }

const SAMPLE_RATE := 22050

var _player: AudioStreamPlayer
var _tones: Array[AudioStreamWAV]


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_player = AudioStreamPlayer.new()
	add_child(_player)
	_tones = [
		_make_tone([440.0], 0.10),
		_make_tone([660.0], 0.17),
		_make_tone([523.25, 659.25, 783.99], 0.12),
		_make_tone([280.0], 0.036),
		_make_tone([385.0], 0.053),
		_make_tone([523.25, 698.46], 0.106),
		_make_tone([285.0], 0.075),
		_make_tone([775.0, 975.0], 0.064),
		_make_tone([310.0, 235.0], 0.068),
	]


func play(cue: Cue) -> void:
	if _player == null or not SettingsManager.preferences.sound_enabled:
		return
	_player.stream = _tones[cue]
	_player.play()


func stop() -> void:
	if _player != null:
		_player.stop()


func vibrate_round_end() -> void:
	if OS.has_feature("mobile") and SettingsManager.preferences.vibration_enabled:
		Input.vibrate_handheld(55, 0.45)


func _make_tone(frequencies: Array[float], note_length: float) -> AudioStreamWAV:
	var frames_per_note := roundi(note_length * SAMPLE_RATE)
	var samples := PackedByteArray()
	samples.resize(frames_per_note * frequencies.size() * 2)
	for note in frequencies.size():
		for frame in frames_per_note:
			var seconds := float(frame) / SAMPLE_RATE
			var attack := minf(seconds / 0.012, 1.0)
			var release := clampf((note_length - seconds) / 0.055, 0.0, 1.0)
			var wave := sin(TAU * frequencies[note] * seconds)
			var sample := roundi(wave * attack * release * 5500)
			samples.encode_s16((note * frames_per_note + frame) * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = samples
	return stream
