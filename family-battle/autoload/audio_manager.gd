extends Node

enum Cue {
	COUNTDOWN, START, FINISH, PUCK_WALL, PUCK_PADDLE, GOAL, CAST, BITE, MISS,
	UI, TAP, PLACE, SUMO_CONTACT, RING_OUT, CATCH, WIN, DRAW, CUP_STEP, CHAMPION,
}

const SAMPLE_RATE := 22050
const CONTACT_GAP_USEC := 85_000
const TAP_GAP_USEC := 38_000

var _last_contact := -CONTACT_GAP_USEC
var _last_tap := -TAP_GAP_USEC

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
		_make_tone([480.0, 605.0], 0.033),
		_make_tone([405.0], 0.042),
		_make_tone([510.0, 620.0], 0.046),
		_make_tone([138.0, 204.0], 0.041),
		_make_tone([350.0, 262.0], 0.079),
		_make_tone([620.0, 810.0, 1040.0], 0.06),
		_make_tone([523.25, 659.25, 880.0], 0.095),
		_make_tone([440.0, 523.25, 440.0], 0.076),
		_make_tone([392.0, 587.33], 0.075),
		_make_tone([523.25, 659.25, 783.99, 1046.5], 0.105),
	]


func play(cue: Cue) -> void:
	if _player == null or not sound_allowed() or not _allow_rate(cue, Time.get_ticks_usec()):
		return
	_player.stream = _tones[cue]
	_player.play()


func sound_allowed() -> bool:
	return active() and SettingsManager.preferences.sound_enabled


func active() -> bool:
	return not AppState.application_suspended and AppState.application_focused


func _allow_rate(cue: Cue, now: int) -> bool:
	match cue:
		Cue.PUCK_WALL, Cue.PUCK_PADDLE, Cue.SUMO_CONTACT:
			if now - _last_contact < CONTACT_GAP_USEC:
				return false
			_last_contact = now
		Cue.TAP:
			if now - _last_tap < TAP_GAP_USEC:
				return false
			_last_tap = now
	return true


func stop() -> void:
	if _player != null:
		_player.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop()


func vibrate_round_end() -> void:
	vibrate(45, 0.38)


func vibrate(duration: int, strength: float) -> void:
	if active() and OS.has_feature("mobile") and SettingsManager.preferences.vibration_enabled:
		Input.vibrate_handheld(duration, strength)


func _make_tone(frequencies: Array[float], note_length: float) -> AudioStreamWAV:
	var frames_per_note := roundi(note_length * SAMPLE_RATE)
	var samples := PackedByteArray()
	samples.resize(frames_per_note * frequencies.size() * 2)
	for note in frequencies.size():
		for frame in frames_per_note:
			var seconds := float(frame) / SAMPLE_RATE
			var attack := minf(seconds / minf(0.012, note_length * 0.25), 1.0)
			var release := clampf((note_length - seconds) / minf(0.055, note_length * 0.65), 0.0, 1.0)
			var phase := TAU * frequencies[note] * seconds
			var wave := sin(phase) * 0.86 + sin(phase * 2.0) * 0.14
			var sample := roundi(wave * attack * release * 4600)
			samples.encode_s16((note * frames_per_note + frame) * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = samples
	return stream
