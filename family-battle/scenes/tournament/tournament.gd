extends MenuPage

var _random := RandomNumberGenerator.new()
var _controls: VBoxContainer
var _error: Label
var _resume_locked: Button
var _unlock_locked: Button
var _restore_locked: Button


func _ready() -> void:
	super._ready()
	_random.randomize()
	match SceneRouter.cup_page:
		SceneRouter.CupPage.SETUP:
			_build_setup()
		SceneRouter.CupPage.PREVIEW:
			_build_preview()
		SceneRouter.CupPage.STANDINGS:
			_build_standings()
		SceneRouter.CupPage.FINAL:
			_build_final()
		SceneRouter.CupPage.LOCKED:
			_build_locked()


func _build_setup() -> void:
	body.add_child(GameIcon.new(&"trophy", 115))
	add_heading("Tournament", "Choose a cup and how to play.")
	_controls = VBoxContainer.new()
	_controls.add_theme_constant_override("separation", 14)
	body.add_child(_controls)
	_setup_choices()
	PurchaseManager.entitlement_updated.connect(func() -> void: _refresh_choices.call_deferred(&""))
	_add_error()
	_action("Preview Games", _preview_games, &"PreviewGames")
	add_menu_button()


func _setup_choices() -> void:
	for child in _controls.get_children():
		_controls.remove_child(child)
		child.queue_free()
	_choices("Cup Length", ["Quick Cup · 3", "Family Cup · 5", "Grand Cup · 6"], int(SceneRouter.cup_type),
		func(index: int) -> void: SceneRouter.cup_type = index as TournamentConfig.Cup, true)
	_choices("Gameplay Mode", TournamentConfig.MODE_TITLES, int(SceneRouter.cup_mode),
		func(index: int) -> void: SceneRouter.cup_mode = index as GameMode.Kind)
	if SceneRouter.cup_mode == GameMode.Kind.SINGLE_PLAYER:
		_choices("Computer Difficulty", AiDifficulty.LABELS, int(SceneRouter.cup_difficulty),
			func(index: int) -> void: SceneRouter.cup_difficulty = index as AiDifficulty.Level)
	elif SceneRouter.cup_mode == GameMode.Kind.FAMILY:
		_choices("Who Gets Help?", ["Player 1", "Player 2"], SceneRouter.cup_assisted - 1,
			func(index: int) -> void: SceneRouter.cup_assisted = index + 1)
		_choices("Assistance", FamilyModeConfig.TITLES, int(SceneRouter.cup_help),
			func(index: int) -> void: SceneRouter.cup_help = index as FamilyModeConfig.Level)


func _choices(title: String, options: Array, selected: int, choose: Callable, cups := false) -> void:
	var group_title := BattleUI.display(title, 25)
	group_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_controls.add_child(group_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_controls.add_child(row)
	var group := ButtonGroup.new()
	for index in options.size():
		var locked := cups and not PurchaseManager.can_access_cup(index)
		var caption: String = options[index]
		var action := SceneRouter.request_purchase.bind(false, "%s is part of Full Game." % TournamentConfig.TITLES[index]) \
			if locked else _choose.bind(choose, index)
		var button := BattleUI.button(caption, action, &"QuietButton")
		button.name = StringName(title.replace(" ", "").replace("?", "") + str(index))
		if not locked:
			button.toggle_mode = true
			button.button_group = group
			button.set_pressed_no_signal(index == selected)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 22)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.accessibility_name = caption
		if locked:
			button.text = caption + "\nFull Game"
			var lock := GameIcon.new(&"lock", 25)
			button.add_child(lock)
			lock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			lock.offset_left = -28
			lock.offset_top = 2
			lock.offset_right = -3
			lock.offset_bottom = 27
			button.accessibility_name = caption + ", Full Game required"
		elif index == selected:
			button.text = "✓ " + caption
		row.add_child(button)
		BattleUI.motion_button(button)


func _choose(choose: Callable, index: int) -> void:
	choose.call(index)
	var focused := get_viewport().gui_get_focus_owner()
	var focused_name := focused.name if focused != null else &""
	_refresh_choices.call_deferred(focused_name)


func _refresh_choices(focused_name: StringName) -> void:
	if not is_inside_tree():
		return
	_setup_choices()
	if focused_name != &"":
		var replacement := _controls.find_child(focused_name, true, false) as Button
		if replacement != null:
			replacement.grab_focus()


func _config() -> TournamentConfig:
	match SceneRouter.cup_mode:
		GameMode.Kind.SINGLE_PLAYER:
			return TournamentConfig.new(SceneRouter.cup_type, SceneRouter.cup_mode, SceneRouter.cup_difficulty)
		GameMode.Kind.FAMILY:
			return TournamentConfig.new(SceneRouter.cup_type, SceneRouter.cup_mode, AiDifficulty.Level.NONE, SceneRouter.cup_assisted, SceneRouter.cup_help)
	return TournamentConfig.new(SceneRouter.cup_type, SceneRouter.cup_mode)


func _preview_games() -> void:
	if not SceneRouter.can_submit_cup_action(self):
		return
	if not PurchaseManager.can_access_cup(SceneRouter.cup_type):
		SceneRouter.request_purchase(false, "This cup is part of Full Game.")
		return
	var games := PurchaseManager.tournament_sequence(_config(), AppState.registry, _random)
	if games.is_empty():
		_show_error("There aren’t enough games available for this cup.")
		return
	SceneRouter.cup_preview = games
	SceneRouter.show_tournament(SceneRouter.CupPage.PREVIEW)


func _build_preview() -> void:
	add_heading(TournamentConfig.TITLES[SceneRouter.cup_type], _config().description())
	_controls = VBoxContainer.new()
	body.add_child(_controls)
	_render_preview()
	_add_error()
	_action("Start Tournament", _start, &"StartTournament")
	_action("Reshuffle Games", _reshuffle, &"Reshuffle", &"QuietButton")
	_action("Back to Setup", SceneRouter.show_tournament.bind(SceneRouter.CupPage.SETUP),
		&"BackToSetup", &"QuietButton")


func _render_preview() -> void:
	for child in _controls.get_children():
		_controls.remove_child(child)
		child.queue_free()
	for index in SceneRouter.cup_preview.size():
		_game_row(_controls, SceneRouter.cup_preview[index], "", str(index + 1))


func _reshuffle() -> void:
	if not SceneRouter.can_submit_cup_action(self):
		return
	if not PurchaseManager.can_access_cup(SceneRouter.cup_type):
		SceneRouter.request_purchase(false, "This cup is part of Full Game.")
		return
	var games := PurchaseManager.tournament_sequence(_config(), AppState.registry, _random)
	if games.is_empty():
		_show_error("There aren’t enough games available for this cup.")
		return
	SceneRouter.cup_preview = games
	_render_preview()
	BattleUI.reveal(_controls, BattleUI.SELECT_SECONDS)


func _start() -> void:
	if not SceneRouter.can_submit_cup_action(self):
		return
	var error := TournamentManager.start(_config(), SceneRouter.cup_preview)
	if error == ERR_UNAUTHORIZED:
		SceneRouter.request_purchase(false, "This cup or game sequence requires Full Game.")
		return
	if error != OK:
		_show_error("Couldn’t start the cup. Check device storage and try again.")
		return
	if SceneRouter.launch_tournament_game() != OK:
		SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)


func _build_standings() -> void:
	var cup := TournamentManager.active
	if cup == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	add_heading(TournamentConfig.TITLES[cup.config.cup], cup.config.description())
	_summary(cup)
	if cup.index() > 0:
		AudioManager.play(AudioManager.Cue.CUP_STEP)
		tree_exiting.connect(AudioManager.stop)
	var progress := ProgressBar.new()
	progress.max_value = cup.games().size()
	progress.value = cup.index()
	progress.show_percentage = false
	progress.custom_minimum_size.y = 24
	progress.accessibility_name = "%d of %d games completed" % [cup.index(), cup.games().size()]
	body.add_child(progress)
	body.add_child(BattleUI.label(progress.accessibility_name, 24, BattleUI.MUTED))
	_history(cup)
	var interrupted := cup.status == TournamentSession.Status.IN_PROGRESS
	if interrupted:
		_wrapped("Your current game will restart from the beginning.")
	_game_row(body, cup.next_game(), "Next up", "", true)
	_add_error()
	if TournamentManager.save_error != OK:
		_show_error("Couldn’t open the next game. Check device storage and try again.")
	_action("Restart Current Game" if interrupted else "Next Game", _next, &"NextGame")
	_action("Exit Tournament", SceneRouter.confirm_tournament_exit, &"ExitTournament", &"QuietButton")


func _build_locked() -> void:
	var cup := TournamentManager.active
	body.add_child(GameIcon.new(&"lock", 92))
	add_heading("Full Game required", "Your %s is saved with its completed games." % TournamentConfig.TITLES[cup.config.cup])
	_summary(cup)
	_history(cup)
	_resume_locked = _action("Resume Tournament", SceneRouter.open_tournament, &"ResumeUnlockedCup")
	_unlock_locked = _action(FullGameProduct.DISPLAY_NAME, SceneRouter.request_purchase, &"UnlockSavedCup")
	_restore_locked = _action("Restore Purchases", SceneRouter.request_purchase.bind(true), &"RestoreSavedCup", &"QuietButton")
	_action("Leave or End Tournament", SceneRouter.confirm_tournament_exit, &"ExitTournament", &"QuietButton")
	add_menu_button()
	PurchaseManager.entitlement_updated.connect(_refresh_locked)
	_refresh_locked()


func _refresh_locked() -> void:
	var allowed := PurchaseManager.can_resume_tournament(TournamentManager.active)
	_resume_locked.visible = allowed
	_unlock_locked.visible = not allowed
	_restore_locked.visible = not allowed


func _build_final() -> void:
	var cup := TournamentManager.active
	if cup == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	var trophy := GameIcon.new(&"trophy", 134)
	body.add_child(trophy)
	BattleUI.reveal(trophy)
	GameplayFX.attach(trophy).celebrate(BattleUI.GOLD)
	var points := cup.points()
	AudioManager.play(AudioManager.Cue.DRAW if points.x == points.y else AudioManager.Cue.CHAMPION)
	tree_exiting.connect(AudioManager.stop)
	var title := BattleUI.display(cup.headline(), 52)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(title)
	_wrapped("%s · %s" % [TournamentConfig.TITLES[cup.config.cup], cup.config.description()])
	_summary(cup)
	_history(cup)
	_add_error()
	_action("Play Again", _replay, &"ReplayCup")
	_action("New Tournament", SceneRouter.show_tournament.bind(SceneRouter.CupPage.SETUP),
		&"NewTournament", &"QuietButton")
	add_menu_button()


func _summary(cup: TournamentSession) -> void:
	var score := cup.points()
	var totals := cup.counts()
	var row := HBoxContainer.new()
	body.add_child(row)
	for player in [1, 2]:
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.add_theme_stylebox_override("panel", BattleUI.surface(
			BattleUI.CORAL_LIGHT if player == 1 else BattleUI.SKY_LIGHT))
		row.add_child(panel)
		var padding := BattleUI.inset(panel, 10, 11)
		var stack := VBoxContainer.new()
		padding.add_child(stack)
		stack.add_child(BattleUI.label(cup.config.player_name(player), 25))
		stack.add_child(BattleUI.display("%d pts" % (score.x if player == 1 else score.y), 54))
		var stats := "Won %d · Lost %d · Drawn %d" % [
			totals.x if player == 1 else totals.y, totals.y if player == 1 else totals.x, totals.z]
		var caption := BattleUI.label(stats, 19)
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stack.add_child(caption)


func _history(cup: TournamentSession) -> void:
	for result in cup.rounds():
		var outcome := "Draw" if int(result.winner) == GameResult.Winner.DRAW \
			else "%s wins" % cup.config.player_name(int(result.winner))
		_game_row(body, result.game, "%s · %d–%d" % [outcome, int(result.one), int(result.two)])


func _game_row(parent: VBoxContainer, game_id: StringName, detail: String,
		order := "", upcoming := false) -> void:
	var game := AppState.registry.find(game_id)
	if game == null:
		return
	var panel := PanelContainer.new()
	var fill := GameIcon.game_tint(game_id) if upcoming or not order.is_empty() else BattleUI.PAPER
	panel.add_theme_stylebox_override("panel", BattleUI.surface(fill, BattleUI.LINE, 19, 2))
	parent.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	BattleUI.inset(panel, 14, 8).add_child(row)
	if not order.is_empty():
		var number := BattleUI.display(order, 25, BattleUI.MUTED)
		number.custom_minimum_size.x = 32
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(number)
	row.add_child(GameIcon.new(game_id, 51))
	var text := game.display_name
	if not detail.is_empty():
		text += "  ·  " + detail
	var label := BattleUI.display(text, 24)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)


func _wrapped(message: String, font_size := 24) -> Label:
	var label := BattleUI.label(message, font_size, BattleUI.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(label)
	return label


func _add_error() -> void:
	_error = _wrapped("")
	_error.name = &"TournamentError"
	_error.hide()


func _show_error(message: String) -> void:
	_error.text = message
	_error.show()


func _action(caption: String, callback: Callable, id: StringName, style := &"CoralButton") -> Button:
	var button := BattleUI.button(caption, callback, style)
	button.name = id
	body.add_child(button)
	BattleUI.motion_button(button)
	return button


func _next() -> void:
	var error := SceneRouter.launch_tournament_game()
	if error == ERR_UNAUTHORIZED:
		SceneRouter.show_tournament(SceneRouter.CupPage.LOCKED)
	elif error != OK and error != ERR_BUSY and is_inside_tree():
		_show_error("Couldn’t open the next game. Check device storage and try again.")


func _replay() -> void:
	if not SceneRouter.can_submit_cup_action(self):
		return
	var cup := TournamentManager.active
	if cup == null:
		return
	var error := TournamentManager.start(cup.config, cup.games())
	if error == ERR_UNAUTHORIZED:
		SceneRouter.request_purchase(false, "Unlock Full Game to replay this tournament.")
		return
	if error != OK:
		_show_error("Couldn’t save a fresh cup. Check device storage and try again.")
		return
	SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)
