class_name AirHockey
extends SafeScreen

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const State := AirHockeyRules.State
const Countdown := AirHockeyRules.Countdown
const Player := GameSession.Player
const IMPACT_CUE_INTERVAL := 0.09
const MAX_FRAME_TIME := 0.1

var rules := AirHockeyRules.new()
var physics := AirHockeyPhysics.new()
var controls := HockeyInput.new(physics.geometry)
var cpu: AirHockeyAI

var _arena: HockeyArena
var _one_score: Label
var _two_score: Label
var _overlay: CenterContainer
var _title: Label
var _hint: Label
var _action: Button
var _pause_button: Button
var _menu: Button
var _step_debt := 0.0
var _rink_fx: GameplayFX
var _impact_cooldown := 0.0
var _previous_accumulation := true
var _app_suspended := false
var _app_focused := true
var _last_count := -1


func _enter_tree() -> void:
	_previous_accumulation = Input.use_accumulated_input
	Input.use_accumulated_input = false


func _ready() -> void:
	super._ready()
	if session != null and session.family != null:
		physics = AirHockeyPhysics.new(HockeyGeometry.new(session.family))
		controls = HockeyInput.new(physics.geometry)
	_app_suspended = AppState.application_suspended
	_app_focused = AppState.application_focused
	if solo():
		cpu = AirHockeyAI.new(session.difficulty, tournament_ai_seed())
	var frame := BattleUI.inset(content, 16, 12)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	frame.add_child(stack)
	stack.add_child(_score_banner(Player.TWO))
	var rink := Control.new()
	rink.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rink.custom_minimum_size.y = 410
	rink.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(rink)
	_arena = HockeyArena.new()
	_arena.name = &"Rink"
	_arena.physics = physics
	_arena.controls = controls
	_rink_fx = GameplayFX.attach(_arena)
	rink.add_child(_arena)
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_make_overlay(rink)
	stack.add_child(_score_banner(Player.ONE))
	stack.add_child(_make_footer())
	_refresh()


func _score_banner(player: GameSession.Player) -> PanelContainer:
	var top := player == Player.TWO
	var banner := PanelContainer.new()
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.custom_minimum_size.y = 72
	banner.add_theme_stylebox_override("panel", BattleUI.box(BattleUI.SKY_LIGHT if top else BattleUI.CORAL_LIGHT, 23))
	var assisted := session != null and session.family != null and session.family.applies_to(player)
	var score := BattleUI.label("", 30 if assisted else 40)
	score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(BattleUI.face_opponent(score) if top and not solo() else score)
	if top:
		_two_score = score
	else:
		_one_score = score
	return banner


func _make_overlay(rink: Control) -> void:
	_overlay = CenterContainer.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rink.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.custom_minimum_size.x = 486
	card.add_theme_stylebox_override("panel", BattleUI.surface(BattleUI.PAPER, BattleUI.LINE, 30, 7))
	_overlay.add_child(card)
	var padding := BattleUI.inset(card, 22, 18)
	padding.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_theme_constant_override("separation", 8)
	padding.add_child(labels)
	_title = BattleUI.display("", 58)
	_hint = BattleUI.label("", 26, BattleUI.MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action = BattleUI.button("Start", _action_pressed, &"CoralButton")
	_action.name = &"RoundAction"
	motion_controls([_action])
	labels.add_child(_title)
	labels.add_child(_hint)
	labels.add_child(_action)


func _make_footer() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var label := BattleUI.label("First to %d" % C.GOALS_TO_WIN, 26)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu = game_menu_button()
	_menu.name = &"MainMenu"
	_pause_button = BattleUI.button("Pause", _suspend, &"QuietButton")
	_pause_button.name = &"Pause"
	motion_controls([_menu, _pause_button])
	for button in [_menu, _pause_button]:
		button.custom_minimum_size.x = 184
	row.add_child(label)
	row.add_child(_menu)
	row.add_child(_pause_button)
	return row


func _action_pressed() -> void:
	if not _can_interact():
		return
	if rules.state == State.READY:
		var serving_side := session.tournament_seed("serve") % 2 if session != null and session.is_tournament() else randi_range(0, 1)
		var first := Player.ONE if serving_side == 0 else Player.TWO
		if rules.start(first):
			physics.reset()
			_step_debt = 0.0
			_refresh()
	elif rules.resume():
		_step_debt = 0.0
		_last_count = -1
		_refresh()


func _physics_process(delta: float) -> void:
	if rules.state == State.READY or rules.state == State.PAUSED or rules.state == State.FINISHED:
		return
	_step_debt += minf(delta, MAX_FRAME_TIME)
	while _step_debt + 0.0000001 >= C.STEP:
		_step_debt = maxf(_step_debt - C.STEP, 0.0)
		_step()
		if rules.state == State.FINISHED:
			_step_debt = 0.0
			break
	_arena.queue_redraw()


func _step() -> void:
	match rules.state:
		State.COUNTDOWN, State.GOAL_SCORED:
			var before := rules.state
			rules.advance(C.STEP)
			if rules.state == State.PLAYING:
				if rules.countdown != Countdown.RESUME:
					physics.velocity = rules.serve_velocity()
				AudioManager.play(AudioManager.Cue.START)
				_refresh()
			elif before == State.GOAL_SCORED and rules.state == State.COUNTDOWN:
				physics.reset()
				if cpu != null:
					cpu.reset()
				_last_count = -1
				_refresh()
			elif rules.state == State.COUNTDOWN and ceili(rules.remaining) != _last_count:
				_refresh()
		State.PLAYING:
			_play_step()


func _play_step() -> void:
	var two_target := controls.target(Player.TWO, physics.two)
	if cpu != null:
		two_target = cpu.target(physics.two, physics.puck, physics.velocity)
	physics.step(controls.target(Player.ONE, physics.one), two_target)
	if physics.goal != Player.NONE:
		if rules.score(physics.goal):
			controls.clear()
			AudioManager.vibrate_round_end()
			_rink_fx.burst(_arena.rink_transform() * physics.puck, BattleUI.GOLD, 78.0)
			AudioManager.play(AudioManager.Cue.FINISH if rules.state == State.FINISHED else AudioManager.Cue.GOAL)
			_refresh()
			if rules.state == State.FINISHED:
				_show_result.call_deferred(rules.result())
		return
	if physics.recovery != AirHockeyPhysics.Recovery.NONE:
		if rules.recover():
			physics.reset()
			if cpu != null:
				cpu.reset()
			controls.clear()
			_last_count = -1
			_refresh()
		return
	_impact_cooldown = maxf(_impact_cooldown - C.STEP, 0.0)
	if _impact_cooldown == 0.0 and (physics.paddle_hit or physics.wall_hit):
		_rink_fx.burst(_arena.rink_transform() * physics.puck, BattleUI.SKY if physics.paddle_hit else BattleUI.NAVY, 42.0)
		AudioManager.play(AudioManager.Cue.PUCK_PADDLE if physics.paddle_hit else AudioManager.Cue.PUCK_WALL)
		_impact_cooldown = IMPACT_CUE_INTERVAL


func _input(event: InputEvent) -> void:
	if not is_node_ready() or not _can_interact():
		return
	var translated := event
	if not event is InputEventKey:
		var rink_to_viewport := _arena.get_global_transform_with_canvas() * _arena.rink_transform()
		translated = event.xformed_by(rink_to_viewport.affine_inverse())
	controls.route(translated, physics.one, physics.two, rules.state == State.PLAYING, not solo())


func _suspend() -> void:
	controls.clear()
	if rules.pause():
		if cpu != null:
			cpu.reset()
		_step_debt = 0.0
		AudioManager.stop()
		_rink_fx.clear()
		_arena.queue_redraw()
		_refresh()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_app_suspended = true
		NOTIFICATION_APPLICATION_RESUMED:
			_app_suspended = false
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			_app_focused = false
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_app_focused = true
		_:
			return
	if not is_node_ready():
		return
	if not _can_interact():
		_suspend()
	_action.disabled = not _can_interact()


func _can_interact() -> bool:
	return not _app_suspended and _app_focused


func _exit_tree() -> void:
	AudioManager.stop()
	controls.clear()
	Input.use_accumulated_input = _previous_accumulation


func _show_result(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result, session)


func _refresh() -> void:
	_one_score.text = "%s    %d" % [player_caption(1), rules.player_one_score]
	_two_score.text = "%s    %d" % [player_caption(2), rules.player_two_score]
	_overlay.visible = rules.state != State.PLAYING
	_action.visible = rules.state == State.READY or rules.state == State.PAUSED
	_action.disabled = not _can_interact()
	_menu.visible = _action.visible
	_pause_button.visible = rules.state == State.PLAYING or rules.state == State.COUNTDOWN or rules.state == State.GOAL_SCORED
	match rules.state:
		State.READY:
			_title.text = "Air Hockey"
			_hint.text = "Drag your paddle. First to five goals wins."
			BattleUI.set_button_caption(_action, "Start")
		State.COUNTDOWN:
			var count := ceili(rules.remaining)
			_title.text = str(count)
			_hint.text = "Neutral reset · scores unchanged" if rules.countdown == Countdown.RECOVERY else "Get ready"
			if count != _last_count:
				AudioManager.play(AudioManager.Cue.COUNTDOWN)
			_last_count = count
		State.GOAL_SCORED:
			_title.text = "Goal!"
			_hint.text = "You score" if solo() and rules.last_scorer == Player.ONE else "%s scores" % player_name(rules.last_scorer)
		State.PAUSED:
			_title.text = "Paused"
			_hint.text = "Your score and puck position are held."
			BattleUI.set_button_caption(_action, "Resume")
		State.FINISHED:
			_title.text = "Match complete"
			_hint.text = "You win" if solo() and rules.last_scorer == Player.ONE else "%s wins" % player_name(rules.last_scorer)
