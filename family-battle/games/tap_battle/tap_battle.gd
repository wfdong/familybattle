class_name TapBattle
extends SafeScreen

var rules := TapBattleRules.new()
var touch_router := TouchRouter.new()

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


func _ready() -> void:
	super._ready()
	var padding := BattleUI.inset(content, 20, 20)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	padding.add_child(stack)

	_player_two = _make_zone(2, BattleUI.SKY_LIGHT)
	stack.add_child(_player_two)
	stack.add_child(_make_controls())
	_player_one = _make_zone(1, BattleUI.CORAL_LIGHT)
	stack.add_child(_player_one)
	_refresh_ui()


func _make_zone(player: int, fill: Color) -> PanelContainer:
	var zone := PanelContainer.new()
	zone.name = StringName("Player%dZone" % player)
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.custom_minimum_size.y = 228
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_theme_stylebox_override("panel", BattleUI.box(fill, 36, BattleUI.NAVY, 3))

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
	var badge := BattleUI.label("PLAYER %d" % player, 27)
	var score := BattleUI.label("0", 118)
	var hint := BattleUI.label("Get ready", 30)
	labels.add_child(badge)
	labels.add_child(score)
	labels.add_child(hint)
	label_frame.custom_minimum_size = labels.get_combined_minimum_size()
	if player == 2:
		labels.name = &"Player2Labels"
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
	_status = BattleUI.label("", 54)
	controls.add_child(_status)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_child(row)
	_menu = BattleUI.button("Main Menu", SceneRouter.show_main_menu, &"QuietButton")
	_menu.name = &"MainMenu"
	_start = BattleUI.button("Start", _start_round, &"CoralButton")
	_start.name = &"Start"
	_pause = BattleUI.button("Pause", _suspend_round, &"QuietButton")
	_pause.name = &"Pause"
	_resume = BattleUI.button("Resume", _resume_round)
	_resume.name = &"Resume"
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
	if rules.start():
		_last_tick_usec = Time.get_ticks_usec()
		AudioManager.play(AudioManager.Cue.COUNTDOWN)
		_refresh_ui()


func _suspend_round() -> void:
	_sync_clock()
	touch_router.clear()
	if rules.pause():
		_last_tick_usec = 0
		AudioManager.stop()
		_refresh_ui()


func _resume_round() -> void:
	if rules.resume():
		_last_tick_usec = Time.get_ticks_usec()
		_refresh_ui()


func _process(_delta: float) -> void:
	_sync_clock()


func _sync_clock() -> void:
	if _last_tick_usec == 0:
		return
	var now := Time.get_ticks_usec()
	var delta := float(now - _last_tick_usec) / 1_000_000.0
	_last_tick_usec = now
	_advance_round(delta)


func _advance_round(delta: float) -> void:
	var previous_state := rules.state
	var previous_count := ceili(rules.countdown_left)
	var previous_time := ceili(rules.round_left)
	rules.advance(delta)
	_progress.value = rules.round_left
	if rules.state != previous_state or ceili(rules.countdown_left) != previous_count \
			or ceili(rules.round_left) != previous_time:
		_refresh_ui()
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
		SceneRouter.show_results(result)


func _input(event: InputEvent) -> void:
	if _player_one == null or rules.state == TapBattleRules.State.PAUSED:
		return
	_sync_clock()
	if rules.state == TapBattleRules.State.FINISHED:
		return
	var player := touch_router.route(
		event, _player_one.get_global_rect(), _player_two.get_global_rect(),
		rules.state == TapBattleRules.State.PLAYING
	)
	if rules.score(player):
		_update_scores()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_suspend_round()


func _exit_tree() -> void:
	touch_router.clear()


func _refresh_ui() -> void:
	var ready_to_start := rules.state == TapBattleRules.State.READY
	var paused := rules.state == TapBattleRules.State.PAUSED
	var countdown := rules.state == TapBattleRules.State.COUNTDOWN
	var playing := rules.state == TapBattleRules.State.PLAYING
	_start.visible = ready_to_start
	_menu.visible = ready_to_start or paused
	_pause.visible = countdown or playing
	_resume.visible = paused
	_progress.value = rules.round_left
	var hint := "Get ready"
	match rules.state:
		TapBattleRules.State.READY:
			_status.text = "Tap Battle"
		TapBattleRules.State.COUNTDOWN:
			_status.text = str(ceili(rules.countdown_left))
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
	_two_hint.text = hint
	_update_scores()


func _update_scores() -> void:
	_one_score.text = str(rules.player_one_score)
	_two_score.text = str(rules.player_two_score)
