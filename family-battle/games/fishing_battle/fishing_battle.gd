class_name FishingBattle
extends DuelScreen

const C := preload("res://games/fishing_battle/fishing_config.gd")
const State := FishingRules.State
const FishState := FishingPlayer.State
const Outcome := FishingPlayer.Outcome
const Player := GameSession.Player

var rules := FishingRules.new()
var cpu: FishingAI
var touch_router := TouchRouter.new()
var clock: Callable = Time.get_ticks_usec
var match_seed: Callable = randi

var _last_usec := -1
var _one_panel: PanelContainer
var _two_panel: PanelContainer
var _one_view: Dictionary
var _two_view: Dictionary
var _heading: Label
var _hint: Label
var _action: Button
var _menu: Button
var _pause: Button


func _ready() -> void:
	super._ready()
	if session != null and session.family != null:
		rules = FishingRules.new(session.family)
	if solo():
		cpu = FishingAI.new(session.difficulty, tournament_ai_seed())
	var pad := BattleUI.inset(content, 18, 12)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	pad.add_child(layout)
	_two_panel = _make_player(2)
	_one_panel = _make_player(1)
	layout.add_child(_two_panel)
	layout.add_child(_make_status())
	layout.add_child(_one_panel)
	_update_controls()


func _make_player(number: int) -> PanelContainer:
	var top := number == 2
	var panel := PanelContainer.new()
	panel.name = &"PondTwo" if top else &"PondOne"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var accent := BattleUI.SKY_LIGHT if top else BattleUI.CORAL_LIGHT
	panel.add_theme_stylebox_override("panel", BattleUI.surface(accent, accent.darkened(0.19), 25, 5))
	var pad := BattleUI.inset(panel, 14, 12)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layout := VBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_theme_constant_override("separation", 6)
	pad.add_child(BattleUI.face_opponent(layout) if top and not solo() else layout)
	var header := BattleUI.display("", 33)
	var pond := FishingPond.new()
	pond.score_label = header
	pond.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var action := BattleUI.display("", 38)
	var hint := BattleUI.label("", 24, BattleUI.MUTED)
	action.custom_minimum_size.y = 65
	action.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layout.add_child(header)
	layout.add_child(pond)
	layout.add_child(action)
	layout.add_child(hint)
	var view := {"header": header, "pond": pond, "action": action, "hint": hint}
	if top:
		_two_view = view
	else:
		_one_view = view
	return panel


func _make_status() -> VBoxContainer:
	var status := VBoxContainer.new()
	status.add_theme_constant_override("separation", 2)
	_heading = BattleUI.label("", 39)
	_hint = BattleUI.label("", 25, BattleUI.MUTED)
	status.add_child(_heading)
	status.add_child(_hint)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	status.add_child(buttons)
	_menu = game_menu_button()
	_menu.name = &"MainMenu"
	_action = BattleUI.button("Start", _action_pressed, &"CoralButton")
	_action.name = &"RoundAction"
	_pause = BattleUI.button("Pause", _pause_match, &"QuietButton")
	_pause.name = &"Pause"
	motion_controls([_menu, _action, _pause])
	for button in [_menu, _action, _pause]:
		button.custom_minimum_size.x = 190
		buttons.add_child(button)
	return status


func _action_pressed() -> void:
	if not can_interact():
		return
	if rules.state == State.READY:
		var seed_value: int = session.tournament_seed("fishing") if session != null and session.is_tournament() else match_seed.call()
		rules.start(seed_value)
		AudioManager.play(AudioManager.Cue.COUNTDOWN)
	elif not rules.resume():
		return
	_last_usec = clock.call()
	_update_controls()


func _process(_delta: float) -> void:
	_sync()


func _sync(play_feedback: bool = true) -> void:
	if _last_usec < 0:
		return
	var now: int = clock.call()
	var previous := rules.state
	var previous_second := _visible_second()
	var one_before := rules.one.state
	var two_before := rules.two.state
	rules.advance(now - _last_usec)
	_last_usec = now
	var bite := (rules.one.state == FishState.BITE and one_before != FishState.BITE) \
		or (rules.two.state == FishState.BITE and two_before != FishState.BITE)
	if rules.state == State.FINISHED:
		_last_usec = -1
		touch_router.clear()
		if play_feedback:
			AudioManager.play(AudioManager.Cue.FINISH)
		var result := rules.result()
		result.detail = "%s\n\n%s" % [_summary(1, rules.one), _summary(2, rules.two)]
		show_match_result.call_deferred(result)
	elif play_feedback:
		if bite:
			AudioManager.play(AudioManager.Cue.BITE)
			AudioManager.vibrate(24, 0.25)
		elif previous == State.COUNTDOWN and rules.state == State.PLAYING:
			AudioManager.play(AudioManager.Cue.START)
		elif (one_before == FishState.BITE and rules.one.state == FishState.FEEDBACK) \
				or (two_before == FishState.BITE and rules.two.state == FishState.FEEDBACK):
			if not _bite_active():
				AudioManager.play(AudioManager.Cue.MISS)
	var computer_acted := false
	if play_feedback and can_interact() and cpu != null and rules.state == State.PLAYING:
		if cpu.action_due(rules.two.state, rules.elapsed) and _act(Player.TWO):
			# A stalled frame can pass through WAIT, BITE and feedback before
			# the next update, so record the state produced by this action now.
			cpu.observe(rules.two.state, rules.elapsed)
			computer_acted = true
	if previous != rules.state or previous_second != _visible_second() or computer_acted \
			or one_before != rules.one.state or two_before != rules.two.state:
		_update_controls()


func _input(event: InputEvent) -> void:
	if not is_node_ready() or not can_interact() or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	_sync()
	if rules.state == State.FINISHED:
		return
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		touch_router.release(TouchRouter.MOUSE_CONTACT)
		return
	var player := touch_router.route(event, _one_panel.get_global_rect(), _two_panel.get_global_rect(),
		rules.state == State.PLAYING, not solo())
	if _act(player):
		_update_controls()


func _act(player: GameSession.Player) -> bool:
	if rules.act(player):
		var fisher := rules.one if player == Player.ONE else rules.two
		if not _bite_active():
			if fisher.state == FishState.WAITING:
				AudioManager.play(AudioManager.Cue.CAST)
			else:
				AudioManager.play(AudioManager.Cue.CATCH if fisher.outcome == Outcome.CAUGHT else AudioManager.Cue.MISS)
		return true
	return false


func _pause_match() -> void:
	# Settle elapsed time before freezing, including a deadline reached in this frame.
	# The interrupted state does not present new gameplay cues.
	_sync(false)
	touch_router.clear()
	AudioManager.stop()
	if rules.pause():
		_last_usec = -1
		_update_controls()


func _exit_tree() -> void:
	touch_router.clear()


func _bite_active() -> bool:
	return rules.one.state == FishState.BITE or rules.two.state == FishState.BITE


func _visible_second() -> int:
	if rules.state == State.COUNTDOWN:
		return ceili(rules.countdown / 1_000_000.0)
	if rules.state == State.PLAYING:
		return ceili((C.MATCH_USEC - rules.elapsed) / 1_000_000.0)
	return -1


func _update_controls() -> void:
	_action.visible = rules.state in [State.READY, State.PAUSED]
	_menu.visible = _action.visible
	_action.disabled = not can_interact()
	_pause.visible = rules.state in [State.COUNTDOWN, State.PLAYING]
	_hint.visible = rules.state != State.PLAYING
	match rules.state:
		State.READY:
			_heading.text = "Fishing Battle"
			_hint.text = "Cast. Wait for a bite. Then reel in!"
			BattleUI.set_button_caption(_action, "Start")
		State.COUNTDOWN:
			_heading.text = str(_visible_second())
			_hint.text = "Get ready"
		State.PLAYING:
			_heading.text = "%d s" % _visible_second()
		State.PAUSED:
			_heading.text = "Paused"
			_hint.text = "Tap Resume to continue."
			BattleUI.set_button_caption(_action, "Resume")
		State.FINISHED:
			_heading.text = "Time’s up!"
			_hint.text = "Match complete"
	_update_player(1, _one_view, rules.one)
	_update_player(2, _two_view, rules.two)


func _update_player(number: int, view: Dictionary, fisher: FishingPlayer) -> void:
	var pond: FishingPond = view.pond
	pond.present(fisher, rules.state == State.PLAYING)
	var computer := number == 2 and solo()
	view.header.text = "%s    %d pts" % [player_caption(number), fisher.score]
	var action_text := "CAST"
	var hint_text := "Tap your pond to cast"
	match fisher.state:
		FishState.WAITING:
			action_text = "WAIT"
			hint_text = "Watch the bobber"
		FishState.BITE:
			action_text = "REEL IN!"
			hint_text = "Bite! Tap now"
		FishState.FEEDBACK:
			match fisher.outcome:
				Outcome.CAUGHT:
					action_text = "+%d points" % C.POINTS[fisher.fish]
					hint_text = "%s · %d caught" % [C.NAMES[fisher.fish], fisher.caught]
				Outcome.EARLY:
					action_text = "Too early"
					hint_text = "Try another cast"
				Outcome.ESCAPED:
					action_text = "Fish escaped"
					hint_text = "Try another cast"
				Outcome.INTERRUPTED:
					action_text = "Bite interrupted"
					hint_text = "Cast again in a moment"
		FishState.FINISHED:
			action_text = "Finished"
			hint_text = ""
	if computer:
		match fisher.state:
			FishState.READY_TO_CAST:
				action_text = "Preparing to cast"
			FishState.WAITING:
				action_text = "Waiting"
			FishState.BITE:
				action_text = "Fish on the line!"
		hint_text = "%s · %d caught" % [C.NAMES[fisher.fish], fisher.caught] if fisher.state == FishState.FEEDBACK and fisher.outcome == Outcome.CAUGHT else ""
	view.action.text = action_text
	view.hint.text = hint_text


func _summary(number: int, fisher: FishingPlayer) -> String:
	var best_name: String = "No fish caught" if fisher.best < 0 else C.NAMES[fisher.best]
	return "%s · %d caught · %d missed\nBest catch: %s" % [player_name(number), fisher.caught, fisher.missed, best_name]
