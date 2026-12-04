class_name SumoBattle
extends DuelScreen

const C := preload("res://games/sumo_battle/sumo_config.gd")
const State := SumoRules.State
const Outcome := SumoRules.Outcome
const Player := GameSession.Player
const CPU_CAPTIONS := ["Approaching", "Pushing", "Moving inward", "Repositioning"]

var rules := SumoRules.new()
var physics := SumoPhysics.new()
var controls := SumoInput.new()
var cpu: SumoAI
var _cpu_status: Label

var _arena: SumoArena
var _stick_one: Stick
var _stick_two: Stick
var _one_score: Label
var _two_score: Label
var _timer: Label
var _overlay: CenterContainer
var _overlay_title: Label
var _overlay_hint: Label
var _action: Button
var _pause: Button
var _menu: Button
var _debt := 0.0
var _contact_cooldown := 0
var _ring_fx: GameplayFX


func _ready() -> void:
	super._ready()
	if session != null and session.family != null:
		physics = SumoPhysics.new(session.family)
	if solo():
		cpu = SumoAI.new(session.difficulty, tournament_ai_seed())
	var padding := BattleUI.inset(content, 18, 12)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	padding.add_child(stack)
	stack.add_child(_player_controls(Player.TWO))
	var field := Control.new()
	field.custom_minimum_size.y = 390
	field.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(field)
	_arena = SumoArena.new()
	_arena.rules = rules
	_arena.physics = physics
	_ring_fx = GameplayFX.attach(_arena)
	_arena.name = &"Arena"
	field.add_child(_arena)
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_make_overlay(field)
	stack.add_child(_player_controls(Player.ONE))

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(footer)
	_timer = BattleUI.label("30 s", 30)
	_timer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_timer.custom_minimum_size.x = 110
	footer.add_child(_timer)
	_pause = BattleUI.button("Pause", _pause_match, &"QuietButton")
	_pause.name = &"Pause"
	_menu = game_menu_button()
	_menu.name = &"MainMenu"
	motion_controls([_pause, _menu])
	for button in [_pause, _menu]:
		button.custom_minimum_size.x = 190
		footer.add_child(button)
	_update_controls()


func _player_controls(player: GameSession.Player) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 6)
	var top := player == Player.TWO
	var accent := BattleUI.SKY if top else BattleUI.CORAL
	var banner := PanelContainer.new()
	banner.custom_minimum_size.y = 58
	banner.add_theme_stylebox_override("panel", BattleUI.box(accent.lightened(0.38), 18))
	var score := BattleUI.label("", 33)
	score.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(BattleUI.face_opponent(score) if top and not solo() else score)
	var stick := Stick.new()
	stick.name = &"StickTwo" if top else &"StickOne"
	stick.player = player
	stick.accent = accent
	stick.controller = controls
	if top and solo():
		stick.controller = null
		_cpu_status = BattleUI.label("", 28, BattleUI.MUTED)
		_cpu_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		stick.add_child(_cpu_status)
		_cpu_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if top:
		_stick_two = stick
		_two_score = score
		stack.add_child(banner)
		stack.add_child(stick)
	else:
		_stick_one = stick
		_one_score = score
		stack.add_child(stick)
		stack.add_child(banner)
	return stack


func _make_overlay(field: Control) -> void:
	_overlay = CenterContainer.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	field.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 480
	card.add_theme_stylebox_override("panel", BattleUI.box(BattleUI.PAPER, 24, BattleUI.NAVY, 3))
	_overlay.add_child(card)
	var pad := BattleUI.inset(card, 18, 14)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	pad.add_child(column)
	_overlay_title = BattleUI.label("", 46)
	_overlay_hint = BattleUI.label("", 25, BattleUI.MUTED)
	_overlay_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action = BattleUI.button("Start", _action_pressed, &"CoralButton")
	_action.name = &"RoundAction"
	motion_controls([_action])
	column.add_child(_overlay_title)
	column.add_child(_overlay_hint)
	column.add_child(_action)


func _action_pressed() -> void:
	if not can_interact():
		return
	if rules.start():
		physics.reset()
		AudioManager.play(AudioManager.Cue.COUNTDOWN)
	elif not rules.resume():
		return
	_update_controls()


func _physics_process(delta: float) -> void:
	if rules.state in [State.READY, State.PAUSED, State.MATCH_RESULT]:
		return
	_debt += delta
	while _debt + 0.0000001 >= C.STEP:
		_debt = maxf(_debt - C.STEP, 0.0)
		_step()
		if rules.state == State.MATCH_RESULT:
			_debt = 0.0
			break
	_arena.queue_redraw()


func _step() -> void:
	var previous := rules.state
	var previous_second := _visible_second()
	var previous_tactic := int(cpu.tactic) if cpu != null else -1
	if previous == State.PLAYING:
		var two_move := controls.movement(Player.TWO)
		if cpu != null:
			two_move = cpu.movement(physics.two, physics.one, physics.one_velocity, C.radius_at(rules.active_ticks))
		physics.step(controls.movement(Player.ONE), two_move)
		rules.step(physics.one, physics.two)
		_contact_cooldown = maxi(_contact_cooldown - 1, 0)
		if physics.collided and _contact_cooldown == 0 and rules.state == State.PLAYING:
			AudioManager.play(AudioManager.Cue.SUMO_CONTACT)
			_ring_fx.burst(_arena.size * 0.5 + (physics.one + physics.two) * 0.5 * _arena.arena_scale(),
				Color("#9d683e"), 43.0)
			_contact_cooldown = 14
	else:
		rules.advance_intermission()
	var transitioned := rules.state != previous
	if transitioned:
		match rules.state:
			State.COUNTDOWN:
				physics.reset()
				if cpu != null:
					cpu.reset()
				AudioManager.play(AudioManager.Cue.COUNTDOWN)
			State.PLAYING:
				AudioManager.play(AudioManager.Cue.START)
			State.ROUND_RESULT, State.MATCH_RESULT:
				controls.clear()
				var ended_in_draw := rules.outcome == Outcome.TIMEOUT or rules.outcome == Outcome.DOUBLE_EXIT
				AudioManager.play(AudioManager.Cue.DRAW if ended_in_draw else AudioManager.Cue.RING_OUT)
				if not ended_in_draw:
					var out := physics.two if rules.outcome == Outcome.ONE_WINS else physics.one
					_ring_fx.burst(_arena.size * 0.5 + out * _arena.arena_scale(), BattleUI.GOLD, 60.0)
				AudioManager.vibrate_round_end()
				if rules.state == State.MATCH_RESULT:
					show_match_result.call_deferred(rules.result())
		_stick_one.queue_redraw()
		_stick_two.queue_redraw()
	if transitioned or previous_second != _visible_second() or (cpu != null and previous_tactic != int(cpu.tactic)):
		_update_controls()


func _input(event: InputEvent) -> void:
	if is_node_ready() and can_interact():
		controls.route(event, _stick_one.get_global_rect(), _stick_two.get_global_rect(), rules.state == State.PLAYING, not solo())
		_stick_one.queue_redraw()
		_stick_two.queue_redraw()


func _pause_match() -> void:
	controls.clear()
	if rules.pause():
		if cpu != null:
			cpu.reset()
		AudioManager.stop()
		_ring_fx.clear()
		_update_controls()
		_redraw()


func _exit_tree() -> void:
	controls.clear()


func _redraw() -> void:
	_arena.queue_redraw()
	_stick_one.queue_redraw()
	_stick_two.queue_redraw()


func _visible_second() -> int:
	if rules.state == State.COUNTDOWN:
		return ceili(float(rules.remaining) / C.HZ)
	return ceili(float(C.ROUND_TICKS - rules.active_ticks) / C.HZ)


func _update_controls() -> void:
	_one_score.text = "%s    %d" % [player_caption(1), rules.one_score]
	_two_score.text = "%s    %d" % [player_caption(2), rules.two_score]
	if _cpu_status != null:
		_cpu_status.text = CPU_CAPTIONS[cpu.tactic] if rules.state == State.PLAYING else ""
	_timer.text = "%d s" % ceili(float(C.ROUND_TICKS - rules.active_ticks) / C.HZ)
	if rules.state == State.PLAYING and rules.active_ticks >= C.SHRINK_START:
		_timer.text += " · Ring shrinking"
	_overlay.visible = rules.state != State.PLAYING
	_action.visible = rules.state in [State.READY, State.PAUSED]
	_action.disabled = not can_interact()
	_menu.visible = _action.visible
	_pause.visible = not _menu.visible and rules.state != State.MATCH_RESULT
	match rules.state:
		State.READY:
			_overlay_title.text = "Sumo Battle"
			_overlay_hint.text = "Drag your joystick to push your rival out of the ring. First to 3 wins."
			BattleUI.set_button_caption(_action, "Start")
		State.COUNTDOWN:
			_overlay_title.text = str(_visible_second())
			_overlay_hint.text = "Get ready"
		State.PAUSED:
			_overlay_title.text = "Paused"
			_overlay_hint.text = "The ring and timer are frozen."
			BattleUI.set_button_caption(_action, "Resume")
		State.ROUND_RESULT, State.MATCH_RESULT:
			if rules.outcome == Outcome.TIMEOUT or rules.outcome == Outcome.DOUBLE_EXIT:
				_overlay_title.text = "Round draw"
				_overlay_hint.text = "Time’s up" if rules.outcome == Outcome.TIMEOUT else "Both left the ring"
			else:
				var winner := 1 if rules.outcome == Outcome.ONE_WINS else 2
				_overlay_title.text = "You win!" if solo() and winner == 1 else "%s wins!" % player_name(winner)
				_overlay_hint.text = "Round point" if rules.state == State.ROUND_RESULT else "Match complete"


class Stick extends Control:
	var player: GameSession.Player
	var accent: Color
	var controller: SumoInput

	func _init() -> void:
		custom_minimum_size.y = 138
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		if controller == null:
			return
		var center := size * 0.5
		var direction := controller.movement(player)
		draw_circle(center, 64, Color("#f5e4ce"), true, -1, true)
		draw_circle(center, 58, BattleUI.LINE, false, 4, true)
		for axis: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_circle(center + axis * 47, 3.5, BattleUI.MUTED, true, -1, true)
		draw_circle(center + direction * 31, 31, BattleUI.NAVY, true, -1, true)
		draw_circle(center + direction * 31, 27, accent, true, -1, true)
		draw_arc(center + direction * 31, 21, 3.3, 5.5, 18, accent.lightened(0.65), 3, true)
