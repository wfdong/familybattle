class_name TapBattle
extends DuelScreen

var rules := TapBattleRules.new()
var touch_router := TouchRouter.new()
var clock: Callable = Time.get_ticks_usec
var cpu: TapBattleAI

var _player_one: PanelContainer
var _player_two: PanelContainer
var _one_score: Label
var _two_score: Label
var _one_hint: Label
var _two_hint: Label
var _status: Label
var _progress: ProgressBar
var _start: Button
var _menu: Button
var _pause: Button
var _resume: Button
var _last_tick_usec := 0
var _one_fx: GameplayFX
var _two_fx: GameplayFX


func _ready() -> void:
	super._ready()
	if session != null and session.family != null:
		rules = TapBattleRules.new(session.family)
	if solo():
		cpu = TapBattleAI.new(session.difficulty, tournament_ai_seed())
	var padding := BattleUI.inset(content, 20, 20)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	padding.add_child(stack)

	_player_two = _make_zone(2, BattleUI.SKY_LIGHT)
	stack.add_child(_player_two)
	stack.add_child(_make_controls())
	_player_one = _make_zone(1, BattleUI.CORAL_LIGHT)
	stack.add_child(_player_one)
	_one_fx = GameplayFX.attach(_player_one, _one_score)
	_two_fx = GameplayFX.attach(_player_two, _two_score)
	_update_controls()


func _make_zone(player: int, fill: Color) -> PanelContainer:
	var zone := PanelContainer.new()
	zone.name = StringName("Player%dZone" % player)
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.custom_minimum_size.y = 228
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_theme_stylebox_override("panel", BattleUI.surface(fill, fill.darkened(0.24), 36, 7))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(center)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Containers reset the transform of their direct children.
	var label_frame := Control.new()
	label_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(label_frame)
	label_frame.add_child(labels)
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.minimum_size_changed.connect(func() -> void:
		label_frame.custom_minimum_size = labels.get_combined_minimum_size()
	)
	var badge := BattleUI.label(player_caption(player), 27)
	var score := BattleUI.display("0", 118)
	var hint := BattleUI.label("Get ready", 27)
	labels.add_child(badge)
	labels.add_child(score)
	labels.add_child(hint)
	label_frame.custom_minimum_size = labels.get_combined_minimum_size()
	if player == 2:
		labels.name = &"Player2Labels"
		if not solo():
			labels.rotation = PI
			labels.resized.connect(func() -> void: labels.pivot_offset = labels.size * 0.5)
		_two_score = score
		_two_hint = hint
	else:
		_one_score = score
		_one_hint = hint
	return zone


func _make_controls() -> VBoxContainer:
	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	_status = BattleUI.display("", 53)
	controls.add_child(_status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_child(row)
	_menu = game_menu_button()
	_menu.name = &"MainMenu"
	_start = BattleUI.button("Start", _start_round, &"CoralButton")
	_start.name = &"Start"
	_pause = BattleUI.button("Pause", _pause_match, &"QuietButton")
	_pause.name = &"Pause"
	_resume = BattleUI.button("Resume", _resume_round)
	_resume.name = &"Resume"
	motion_controls([_menu, _start, _pause, _resume])
	for button in [_menu, _start, _pause, _resume]:
		button.custom_minimum_size.x = 180
		row.add_child(button)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.custom_minimum_size.y = 12
	_progress.max_value = TapBattleRules.ROUND_SECONDS
	_progress.step = 0.0
	_progress.add_theme_stylebox_override("background", BattleUI.box(BattleUI.LINE, 6))
	_progress.add_theme_stylebox_override("fill", BattleUI.box(BattleUI.NAVY, 6))
	controls.add_child(_progress)
	return controls


func _start_round() -> void:
	if can_interact() and rules.start():
		_last_tick_usec = clock.call()
		AudioManager.play(AudioManager.Cue.COUNTDOWN)
		_update_controls()


func _pause_match() -> void:
	_sync_clock(false)
	touch_router.clear()
	if rules.pause():
		_last_tick_usec = 0
		AudioManager.stop()
		_one_fx.clear()
		_two_fx.clear()
		_update_controls()


func _resume_round() -> void:
	if can_interact() and rules.resume():
		_last_tick_usec = clock.call()
		_update_controls()


func _process(_delta: float) -> void:
	_sync_clock()


func _sync_clock(allow_cpu: bool = true) -> void:
	if _last_tick_usec == 0:
		return
	var now: int = clock.call()
	var delta := float(now - _last_tick_usec) / 1_000_000.0
	_last_tick_usec = now
	_advance_round(delta, allow_cpu)


func _advance_round(delta: float, allow_cpu: bool = true) -> void:
	var previous_state := rules.state
	var previous_count := ceili(rules.countdown_left)
	var previous_time := ceili(rules.round_left)
	rules.advance(delta)
	if cpu != null and rules.state == TapBattleRules.State.PLAYING:
		var elapsed := roundi((TapBattleRules.ROUND_SECONDS - rules.round_left) * 1_000_000)
		if not allow_cpu or not can_interact():
			cpu.discard_overdue(elapsed)
		elif cpu.tap_due(elapsed):
			_score(GameSession.Player.TWO)
	_progress.value = rules.round_left
	if rules.state != previous_state or ceili(rules.countdown_left) != previous_count \
			or ceili(rules.round_left) != previous_time:
		_update_controls()
	match rules.state:
		TapBattleRules.State.COUNTDOWN:
			if ceili(rules.countdown_left) != previous_count:
				AudioManager.play(AudioManager.Cue.COUNTDOWN)
		TapBattleRules.State.PLAYING:
			if previous_state == TapBattleRules.State.COUNTDOWN:
				AudioManager.play(AudioManager.Cue.START)
		TapBattleRules.State.FINISHED:
			if previous_state != TapBattleRules.State.FINISHED:
				_last_tick_usec = 0
				touch_router.clear()
				var result := rules.result()
				AudioManager.play(AudioManager.Cue.FINISH)
				AudioManager.vibrate_round_end()
				_show_results.call_deferred(result)


func _show_results(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result, session)


func _input(event: InputEvent) -> void:
	if _player_one == null or not can_interact() or rules.state == TapBattleRules.State.PAUSED:
		return
	_sync_clock()
	if rules.state == TapBattleRules.State.FINISHED:
		return
	var player := touch_router.route(
		event, _player_one.get_global_rect(), _player_two.get_global_rect(),
		rules.state == TapBattleRules.State.PLAYING, not solo()
	)
	_score(player)


func _score(player: GameSession.Player) -> void:
	if rules.score(player):
		_update_scores()
		var first := player == GameSession.Player.ONE
		var effect := _one_fx if first else _two_fx
		var ink := BattleUI.CORAL.darkened(0.26) if first else BattleUI.SKY.darkened(0.26)
		var taps := rules.player_one_taps if first else rules.player_two_taps
		var lane := Vector2(0.29 if taps % 2 == 0 else 0.71, 0.42 if taps % 4 < 2 else 0.61)
		effect.burst(effect.size * lane, ink, 67.0)
		AudioManager.play(AudioManager.Cue.TAP)


func _exit_tree() -> void:
	touch_router.clear()


func _update_controls() -> void:
	var ready_to_start := rules.state == TapBattleRules.State.READY
	var paused := rules.state == TapBattleRules.State.PAUSED
	var countdown := rules.state == TapBattleRules.State.COUNTDOWN
	var playing := rules.state == TapBattleRules.State.PLAYING
	_start.visible = ready_to_start
	_menu.visible = ready_to_start or paused
	_pause.visible = countdown or playing
	_resume.visible = paused
	_resume.disabled = not can_interact()
	_start.disabled = not can_interact()
	_progress.value = rules.round_left
	var hint := "Tap fast. Most points win!"
	match rules.state:
		TapBattleRules.State.READY:
			_status.text = "Tap Battle"
		TapBattleRules.State.COUNTDOWN:
			_status.text = str(ceili(rules.countdown_left))
			hint = "Get ready"
		TapBattleRules.State.PLAYING:
			_status.text = "%d s" % ceili(rules.round_left)
			hint = "Tap here!"
		TapBattleRules.State.PAUSED:
			_status.text = "Paused"
			hint = "Take a break"
		TapBattleRules.State.FINISHED:
			_status.text = "Time!"
			hint = "Round over"
	_one_hint.text = hint
	_two_hint.text = ("Tapping" if playing else "") if solo() else hint
	_update_scores()


func _update_scores() -> void:
	_one_score.text = str(rules.player_one_score)
	_two_score.text = str(rules.player_two_score)
