class_name SafeScreen
extends Control

var content: MarginContainer
var session: GameSession


func solo() -> bool:
	return session != null and session.is_solo()


func player_name(player: int) -> String:
	return session.player_name(player) if session != null else "Player %d" % player


func computer_caption() -> String:
	return "Computer · %s" % AiDifficulty.display_name(session.difficulty)


func player_caption(player: int) -> String:
	if solo() and player == GameSession.Player.TWO:
		return computer_caption()
	var caption := player_name(player).to_upper()
	if session != null and session.family != null and session.family.applies_to(player):
		caption += " · ★ " + session.family.badge(session.game_id)
	return caption


func _ready() -> void:
	session = AppState.session
	theme = BattleUI.theme()
	var background := ColorRect.new()
	background.color = BattleUI.CREAM
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content = MarginContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_apply_safe_area)
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_apply_safe_area.call_deferred()


func _apply_safe_area() -> void:
	if content == null or not OS.has_feature("mobile"):
		return
	var display_area := DisplayServer.get_display_safe_area()
	if display_area.has_area():
		var viewport_from_screen := get_viewport().get_screen_transform().affine_inverse()
		var screen_origin := Vector2(DisplayServer.screen_get_position())
		var safe_start := viewport_from_screen * (screen_origin + Vector2(display_area.position))
		var safe_end := viewport_from_screen * (screen_origin + Vector2(display_area.end))
		content.offset_left = clampf(safe_start.x, 0.0, size.x)
		content.offset_top = clampf(safe_start.y, 0.0, size.y)
		content.offset_right = clampf(safe_end.x, 0.0, size.x) - size.x
		content.offset_bottom = clampf(safe_end.y, 0.0, size.y) - size.y
	else:
		content.set_offsets_preset(Control.PRESET_FULL_RECT)


func tournament_ai_seed() -> Variant:
	return session.tournament_seed("computer") if session != null and session.is_tournament() else null


func motion_controls(buttons: Array[Button]) -> void:
	for button in buttons:
		BattleUI.motion_button(button)


func game_menu_button(pause_before_exit: Callable = Callable()) -> Button:
	if session != null and session.is_tournament():
		return BattleUI.button("Exit Cup", SceneRouter.confirm_tournament_exit.bind(pause_before_exit), &"QuietButton")
	return BattleUI.button("Main Menu", SceneRouter.show_main_menu, &"QuietButton")
