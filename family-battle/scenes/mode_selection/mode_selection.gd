extends MenuPage

var _modes: VBoxContainer
var _difficulty: VBoxContainer


func _ready() -> void:
	super._ready()
	var game := AppState.selected_game
	if game == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	body.add_child(GameIcon.new(game.id, 140))
	add_heading(game.display_name, game.description)
	_modes = VBoxContainer.new()
	_modes.add_theme_constant_override("separation", 16)
	body.add_child(_modes)
	if game.supports(GameMode.Kind.SINGLE_PLAYER):
		var solo_button := BattleUI.button("Single Player", _choose_difficulty)
		solo_button.name = &"SinglePlayer"
		_modes.add_child(solo_button)
	if game.supports(GameMode.Kind.LOCAL_TWO_PLAYER):
		var play := BattleUI.button(
			"Local Two-Player", SceneRouter.start_game.bind(GameMode.Kind.LOCAL_TWO_PLAYER)
		)
		play.name = &"LocalTwoPlayer"
		_modes.add_child(play)
	_make_difficulty()
	add_menu_button("Back to Games")


func _make_difficulty() -> void:
	_difficulty = VBoxContainer.new()
	_difficulty.name = &"DifficultySelection"
	_difficulty.add_theme_constant_override("separation", 10)
	body.add_child(_difficulty)
	_difficulty.add_child(BattleUI.label("Choose difficulty", 38))
	var preferred := SettingsManager.preferences.ai_difficulty
	for level in AiDifficulty.LABELS.size():
		var title: String = AiDifficulty.LABELS[level]
		var style := &"CoralButton" if level == preferred else &"QuietButton"
		var choice := BattleUI.button(title, _play_solo.bind(level), style)
		choice.name = StringName(title)
		choice.custom_minimum_size.y = 74
		_difficulty.add_child(choice)
		var hint := BattleUI.label(AiDifficulty.DESCRIPTIONS[level], 24, BattleUI.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_difficulty.add_child(hint)
	var back := BattleUI.button("Back to Modes", _choose_mode, &"QuietButton")
	_difficulty.add_child(back)
	_difficulty.hide()


func _choose_difficulty() -> void:
	_modes.hide()
	_difficulty.show()


func _choose_mode() -> void:
	_difficulty.hide()
	_modes.show()


func _play_solo(level: int) -> void:
	if SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, level) == OK:
		SettingsManager.set_ai_difficulty(level)
