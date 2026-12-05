extends MenuPage

var _modes: VBoxContainer
var _difficulty: VBoxContainer
var _family: VBoxContainer
var _game: GameDefinition
var _icon: GameIcon
var _selected_player := GameSession.Player.NONE
var _level := FamilyModeConfig.Level.MORE
var _player_buttons: Array[Button] = []
var _level_buttons: Array[Button] = []
var _preview: Label
var _start: Button


func _ready() -> void:
	super._ready()
	_game = AppState.selected_game
	if _game == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	_icon = GameIcon.new(_game.id, 102)
	body.add_child(_icon)
	add_heading(_game.display_name, _game.description)
	_modes = VBoxContainer.new()
	_modes.add_theme_constant_override("separation", 12)
	body.add_child(_modes)
	if _game.supports(GameMode.Kind.SINGLE_PLAYER):
		_mode_choice("1 Player", "Play against the computer.", &"SinglePlayer", &"computer", _choose_difficulty)
	if _game.supports(GameMode.Kind.LOCAL_TWO_PLAYER):
		_mode_choice("2 Players", "Play together on one device.", &"LocalTwoPlayer", &"local",
			_play_local)
	if _game.supports(GameMode.Kind.FAMILY):
		_mode_choice("Family Mode", "Choose extra help for one player.", &"FamilyMode", &"family", _choose_family)
	_make_difficulty()
	_make_family()
	add_menu_button("Back to Games")
	var setup := AppState.family_setup
	AppState.family_setup = null
	if setup != null and _game.supports(GameMode.Kind.FAMILY):
		_selected_player = setup.assisted_player as GameSession.Player
		_level = setup.level as FamilyModeConfig.Level
		_choose_family()


func _mode_choice(title: String, summary: String, node_name: StringName, icon: StringName,
		action: Callable) -> void:
	var button := BattleUI.button(title, action, &"QuietButton")
	button.name = node_name
	button.accessibility_name = "%s. %s" % [title, summary]
	button.custom_minimum_size.y = 119
	BattleUI.card_content(button, title, summary, GameIcon.new(icon, 73))
	_modes.add_child(button)


func _make_difficulty() -> void:
	_difficulty = VBoxContainer.new()
	_difficulty.name = &"DifficultySelection"
	_difficulty.add_theme_constant_override("separation", 14)
	body.add_child(_difficulty)
	_difficulty.add_child(GameIcon.new(&"computer", 84))
	_difficulty.add_child(BattleUI.display("Choose difficulty", 39))
	var preferred := SettingsManager.preferences.ai_difficulty
	for level in AiDifficulty.LABELS.size():
		var title: String = AiDifficulty.LABELS[level]
		var choice := BattleUI.button(title, _play_solo.bind(level), &"AquaButton" if level == preferred else &"QuietButton")
		choice.name = StringName(title)
		choice.accessibility_name = "%s. %s" % [title, AiDifficulty.DESCRIPTIONS[level]]
		choice.custom_minimum_size.y = 124
		var caption := title
		if level == preferred:
			caption += "  ✓"
			choice.accessibility_name += " Last used."
		BattleUI.card_content(choice, caption, AiDifficulty.DESCRIPTIONS[level],
			GameIcon.new(StringName(title.to_lower()), 66))
		_difficulty.add_child(choice)
	_difficulty.add_child(BattleUI.button("Back to Modes", _choose_mode, &"QuietButton"))
	_difficulty.hide()


func _make_family() -> void:
	_family = VBoxContainer.new()
	_family.name = &"FamilySetup"
	_family.add_theme_constant_override("separation", 7)
	body.add_child(_family)
	var heading := BattleUI.display("Who gets a little help?", 37)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_family.add_child(heading)
	var players := HBoxContainer.new()
	players.alignment = BoxContainer.ALIGNMENT_CENTER
	_family.add_child(players)
	for player: GameSession.Player in [GameSession.Player.ONE, GameSession.Player.TWO]:
		var choice := BattleUI.button("Player %d" % player, _choose_player.bind(player), &"QuietButton")
		choice.name = StringName("AssistPlayer%d" % player)
		choice.accessibility_name = "Player %d" % player
		choice.toggle_mode = true
		choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		choice.add_theme_stylebox_override("pressed",
			BattleUI.box(BattleUI.CORAL_LIGHT if player == GameSession.Player.ONE else BattleUI.SKY_LIGHT, 20, BattleUI.NAVY, 3))
		choice.add_theme_color_override("font_pressed_color", BattleUI.NAVY)
		choice.add_theme_color_override("font_hover_pressed_color", BattleUI.NAVY)
		players.add_child(choice)
		BattleUI.motion_button(choice)
		_player_buttons.append(choice)
	_family.add_child(BattleUI.display("Choose assistance", 31))
	for level in FamilyModeConfig.TITLES.size():
		var choice := BattleUI.button(FamilyModeConfig.TITLES[level], _choose_level.bind(level), &"QuietButton")
		choice.name = StringName("HelpLevel%d" % level)
		choice.toggle_mode = true
		choice.accessibility_name = "%s. %s" % [FamilyModeConfig.TITLES[level], FamilyModeConfig.DESCRIPTIONS[level]]
		choice.custom_minimum_size.y = BattleUI.TAP_HEIGHT
		choice.add_theme_stylebox_override("pressed", BattleUI.box(BattleUI.SKY_LIGHT, 20, BattleUI.NAVY, 3))
		choice.add_theme_color_override("font_pressed_color", BattleUI.NAVY)
		choice.add_theme_color_override("font_hover_pressed_color", BattleUI.NAVY)
		_family.add_child(choice)
		_level_buttons.append(choice)
		BattleUI.motion_button(choice)
	var preview_panel := PanelContainer.new()
	preview_panel.add_theme_stylebox_override("panel", BattleUI.surface(BattleUI.GOLD_LIGHT))
	_family.add_child(preview_panel)
	var preview_content := VBoxContainer.new()
	BattleUI.inset(preview_panel, 18, 14).add_child(preview_content)
	preview_content.add_child(BattleUI.display("In this game", 25))
	_preview = BattleUI.label("", 25)
	_preview.name = &"AssistancePreview"
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_content.add_child(_preview)
	_start = BattleUI.button("Start", _play_family, &"CoralButton")
	_start.name = &"StartFamily"
	_family.add_child(_start)
	_family.add_child(BattleUI.button("Back to Modes", _choose_mode, &"QuietButton"))
	_family.hide()


func _choose_difficulty() -> void:
	_modes.hide()
	_family.hide()
	_icon.hide()
	_difficulty.show()
	BattleUI.reveal(_difficulty, BattleUI.SELECT_SECONDS)


func _choose_mode() -> void:
	_difficulty.hide()
	_family.hide()
	_icon.show()
	_modes.show()
	BattleUI.reveal(_modes, BattleUI.SELECT_SECONDS)


func _choose_family() -> void:
	_modes.hide()
	_difficulty.hide()
	_icon.hide()
	_family.show()
	_refresh_setup()
	BattleUI.reveal(_family, BattleUI.SELECT_SECONDS)


func _choose_player(player: GameSession.Player) -> void:
	_selected_player = player
	_refresh_setup()


func _choose_level(level: int) -> void:
	_level = level as FamilyModeConfig.Level
	_refresh_setup()


func _refresh_setup() -> void:
	for index in _player_buttons.size():
		var selected := index + 1 == _selected_player
		var button := _player_buttons[index]
		button.set_pressed_no_signal(selected)
		button.text = ("✓  " if selected else "") + button.accessibility_name
	for index in _level_buttons.size():
		_level_buttons[index].set_pressed_no_signal(index == _level)
		var marker := "✓  " if index == _level else ""
		_level_buttons[index].text = marker + FamilyModeConfig.TITLES[index]
	_start.disabled = _selected_player == GameSession.Player.NONE
	var preview_player := GameSession.Player.ONE if _start.disabled else _selected_player
	var preview := FamilyModeConfig.new(preview_player, _level)
	_preview.text = preview.preview(_game.id)


func _play_family() -> void:
	_offer_access(SceneRouter.start_family(_selected_player, _level))


func _play_local() -> void:
	_offer_access(SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER))


func _play_solo(level: int) -> void:
	var result := SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, level)
	if result == OK:
		SettingsManager.set_ai_difficulty(level)
	_offer_access(result)


func _offer_access(result: Error) -> void:
	if result == ERR_UNAUTHORIZED:
		SceneRouter.request_purchase(false, "%s is part of Full Game." % _game.display_name)
