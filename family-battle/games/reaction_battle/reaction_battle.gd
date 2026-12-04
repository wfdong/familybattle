class_name ReactionBattle
extends DuelScreen

const State := ReactionBattleRules.State
const Outcome := ReactionBattleRules.Outcome
const Player := GameSession.Player

var rules := ReactionBattleRules.new()
var touch_router := TouchRouter.new()
var clock: Callable = Time.get_ticks_usec
var draw_ready_delay: Callable = _random_ready_delay
var cpu: ReactionBattleAI

var _one_zone: PanelContainer
var _two_zone: PanelContainer
var _one_score: Label
var _two_score: Label
var _light: TrafficLight
var _heading: Label
var _detail: Label
var _action: Button
var _menu: Button
var _rng := RandomNumberGenerator.new()
var _one_fx: GameplayFX
var _two_fx: GameplayFX


func _ready() -> void:
	super._ready()
	if session != null and session.family != null:
		rules = ReactionBattleRules.new(session.family)
	if solo():
		cpu = ReactionBattleAI.new(session.difficulty, tournament_ai_seed())
	if session != null and session.is_tournament():
		_rng.seed = session.tournament_seed("reaction")
	else:
		_rng.randomize()
	var padding := BattleUI.inset(content, 20, 20)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	padding.add_child(stack)
	_two_zone = _make_zone(2, BattleUI.SKY_LIGHT)
	_one_zone = _make_zone(1, BattleUI.CORAL_LIGHT)
	stack.add_child(_two_zone)
	stack.add_child(_make_center())
	stack.add_child(_one_zone)
	_one_fx = GameplayFX.attach(_one_zone)
	_two_fx = GameplayFX.attach(_two_zone)
	_update_controls()


func _make_zone(player: int, fill: Color) -> PanelContainer:
	var zone := PanelContainer.new()
	zone.name = StringName("Player%dZone" % player)
	zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.custom_minimum_size.y = 178
	zone.add_theme_stylebox_override("panel", BattleUI.surface(fill, fill.darkened(0.19), 36, 5))
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(center)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.add_child(BattleUI.label(player_caption(player), 27))
	var score := BattleUI.display("0", 98)
	labels.add_child(score)
	if player == 2:
		_two_score = score
		center.add_child(labels if solo() else BattleUI.face_opponent(labels))
	else:
		_one_score = score
		center.add_child(labels)
	return zone


func _make_center() -> VBoxContainer:
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 6)
	_light = TrafficLight.new()
	_light.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(_light)
	_heading = BattleUI.display("", 47)
	_detail = BattleUI.label("", 26, BattleUI.MUTED)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	center.add_child(_heading)
	center.add_child(_detail)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(buttons)
	_menu = game_menu_button()
	_menu.name = &"MainMenu"
	_action = BattleUI.button("Start", _start_round, &"CoralButton")
	_action.name = &"RoundAction"
	_menu.custom_minimum_size.x = 184
	_action.custom_minimum_size.x = 252
	buttons.add_child(_menu)
	buttons.add_child(_action)
	motion_controls([_menu, _action])
	return center


func _start_round() -> void:
	if not can_interact():
		return
	if rules.start_round(clock.call(), draw_ready_delay.call()):
		if cpu != null:
			cpu.clear()
		AudioManager.play(AudioManager.Cue.COUNTDOWN)
		_update_controls()


func _random_ready_delay() -> int:
	return _rng.randi_range(ReactionBattleRules.MIN_ARMED_USEC, ReactionBattleRules.MAX_ARMED_USEC)


func _process(_delta: float) -> void:
	if not can_interact():
		return
	var previous := rules.state
	var now: int = clock.call()
	_submit_cpu(now)
	rules.advance(now)
	if rules.state == previous:
		return
	_update_controls()
	if rules.state == State.GO:
		if cpu != null:
			cpu.see_green(now)
		# Keep the go signal visual-only. Audio must not lead the visible frame.
	elif rules.state == State.ROUND_RESULT or rules.state == State.MATCH_RESULT:
		if cpu != null:
			cpu.clear()
		AudioManager.play(AudioManager.Cue.DRAW if rules.round_winner == Player.NONE else AudioManager.Cue.WIN)
		AudioManager.vibrate_round_end()
		if rules.state == State.MATCH_RESULT:
			var result := rules.result()
			result.detail = _result_summary()
			_show_match_result.call_deferred(result)


func _input(event: InputEvent) -> void:
	if not is_node_ready() or not can_interact():
		return
	var at: int = clock.call()
	_submit_cpu(at)
	var phase := rules.signal_state
	var live := phase == State.WAIT or phase == State.ARMED or phase == State.GO
	var player := touch_router.route(event, _one_zone.get_global_rect(), _two_zone.get_global_rect(), live, not solo())
	if player != Player.NONE and rules.press(player, at) and phase == State.GO:
		var effect := _one_fx if player == Player.ONE else _two_fx
		effect.burst(effect.size * 0.5, BattleUI.SUCCESS.darkened(0.18), 74.0)


func _submit_cpu(now: int) -> void:
	if cpu == null or rules.signal_state != State.GO:
		return
	var scheduled := cpu.take_response(now)
	if scheduled != AiSchedule.NONE:
		rules.press(Player.TWO, scheduled)


func _pause_match() -> void:
	touch_router.clear()
	if cpu != null:
		cpu.clear()
	if rules.interrupt():
		AudioManager.stop()
		_one_fx.clear()
		_two_fx.clear()


func _exit_tree() -> void:
	touch_router.clear()
	if cpu != null:
		cpu.clear()


func _show_match_result(result: GameResult) -> void:
	if is_inside_tree() and get_tree().current_scene == self:
		SceneRouter.show_results(result, session)


func _update_controls() -> void:
	_one_score.text = str(rules.player_one_score)
	_two_score.text = str(rules.player_two_score)
	_light.phase = rules.signal_state
	_light.queue_redraw()
	_action.visible = rules.state in [State.READY, State.ROUND_RESULT, State.PAUSED]
	_menu.visible = _action.visible
	_action.disabled = not can_interact()
	match rules.signal_state:
		State.READY:
			_heading.text = "Reaction Battle"
			_detail.text = "Wait for green. First to 3 points wins."
			BattleUI.set_button_caption(_action, "Start")
		State.WAIT:
			_heading.text = "WAIT"
			_detail.text = "Keep your fingers off the screen."
		State.ARMED:
			_heading.text = "READY"
			_detail.text = "Watch for the green light."
		State.GO:
			_heading.text = "TAP!"
			_detail.text = "Tap your own side."
		State.PAUSED:
			_heading.text = "Round interrupted"
			_detail.text = "Your scores are saved for this match."
			BattleUI.set_button_caption(_action, "Restart Round")
		State.ROUND_RESULT, State.MATCH_RESULT:
			_heading.text = "Draw!"
			if rules.round_winner != Player.NONE:
				_heading.text = "You win the round!" if solo() and rules.round_winner == Player.ONE else (
					"%s wins the round!" % player_name(rules.round_winner)
				)
			if rules.outcome == Outcome.TIMEOUT:
				_heading.text = "Time’s up!"
			_detail.text = _result_summary()
			BattleUI.set_button_caption(_action, "Replay Round" if rules.outcome == Outcome.TIMEOUT else "Next Round")


func _result_summary() -> String:
	match rules.outcome:
		Outcome.TIMEOUT:
			return "Neither player tapped after green."
		Outcome.FALSE_START_DRAW:
			return "Both players tapped early."
		Outcome.FALSE_START:
			var early := 2 if rules.round_winner == Player.ONE else 1
			return "%s tapped before green." % player_name(early)
	var times := PackedStringArray()
	for player: GameSession.Player in [Player.ONE, Player.TWO]:
		var usec := rules.reaction_usec(player)
		if usec != ReactionBattleRules.NO_PRESS:
			if rules.allowance_usec(player) > 0:
				times.append("%s  %.1f ms raw · −%d ms help → %.1f ms effective" % [
					player_name(player), usec / 1000.0, roundi(rules.allowance_usec(player) / 1000.0),
					rules.effective_usec(player) / 1000.0,
				])
			else:
				times.append("%s  %.1f ms" % [player_name(player), usec / 1000.0])
	return ("\n" if session != null and session.family != null else "    ·    ").join(times)


class TrafficLight extends Control:
	var phase: ReactionBattleRules.State = State.READY
	var _housing := BattleUI.surface(BattleUI.NAVY, Color("#142437"), 30, 5)
	const PHASES := [State.WAIT, State.ARMED, State.GO]
	const COLORS := [Color("#ff967e"), BattleUI.GOLD, Color("#8eecad")]

	func _init() -> void:
		custom_minimum_size = Vector2(222, 68)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_style_box(_housing, Rect2(Vector2.ZERO, size))
		for index in 3:
			var pt := Vector2(43 + index * 68, 34)
			var on: bool = phase == PHASES[index]
			var color: Color = COLORS[index]
			draw_circle(pt, 28.0, Color("#172337"), true, -1.0, true)
			draw_circle(pt, 23.0, color if on else Color("#45516b"), true, -1.0, true)
			draw_arc(pt, 19.0, 3.35, 5.35, 14, color.lightened(0.5) if on else Color("#5d6b83"), 2.0, true)
			if not on:
				continue
			match index:
				0:
					draw_rect(Rect2(pt - Vector2(8, 8), Vector2(16, 16)), BattleUI.NAVY)
				1:
					draw_line(pt + Vector2(-5, -8), pt + Vector2(-5, 8), BattleUI.NAVY, 4, true)
					draw_line(pt + Vector2(5, -8), pt + Vector2(5, 8), BattleUI.NAVY, 4, true)
				2:
					draw_colored_polygon(PackedVector2Array([
						pt + Vector2(-5, -9), pt + Vector2(10, 0), pt + Vector2(-5, 9),
					]), BattleUI.NAVY)
