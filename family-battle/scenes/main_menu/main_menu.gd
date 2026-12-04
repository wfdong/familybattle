extends MenuPage

const LOGO := preload("res://assets/icons/family_battle.svg")

var _grid: GridContainer


func _ready() -> void:
	maximum_body_width = 920.0
	super._ready()
	var logo := TextureRect.new()
	logo.texture = LOGO
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(0, 132)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(logo)
	add_heading("Family Battle", "Play solo or share a screen.")

	_make_tournament_entry()
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 16)
	_grid.add_theme_constant_override("v_separation", 16)
	body.add_child(_grid)
	for game in AppState.registry.all():
		_grid.add_child(_make_card(game))
	body.resized.connect(_update_columns)
	_update_columns()

	var settings := BattleUI.button("Settings", SceneRouter.show_settings, &"QuietButton")
	settings.name = &"OpenSettings"
	body.add_child(settings)


func _update_columns() -> void:
	_grid.columns = 3 if body.custom_minimum_size.x >= 820.0 else 2


func _make_card(game: GameDefinition) -> Button:
	var playable := game.availability == GameDefinition.Availability.PLAYABLE
	var card := Button.new()
	card.name = game.id
	card.disabled = not playable
	card.focus_mode = Control.FOCUS_ALL if playable else Control.FOCUS_NONE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(204, 176)
	var status := "Play  ›" if playable else "Coming Soon"
	card.accessibility_name = "%s, %s" % [game.display_name, status]
	if playable:
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("normal", BattleUI.box(Color("#ffe0d4"), 30, BattleUI.NAVY, 3))
		card.add_theme_stylebox_override("hover", BattleUI.box(Color("#ffcdbb"), 30, BattleUI.NAVY, 3))
		card.add_theme_stylebox_override("pressed", BattleUI.box(BattleUI.CORAL_LIGHT, 30, BattleUI.NAVY, 3))
		card.pressed.connect(SceneRouter.show_modes.bind(game.id))
	else:
		card.add_theme_stylebox_override("disabled", BattleUI.box(BattleUI.PAPER, 30, BattleUI.LINE))

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack := VBoxContainer.new()
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override("separation", 2)
	center.add_child(stack)
	stack.add_child(GameIcon.new(game.id))
	stack.add_child(BattleUI.label(game.display_name, 26))
	stack.add_child(BattleUI.label(status, 22, BattleUI.MUTED))
	return card


func _make_tournament_entry() -> void:
	var caption := "Tournament"
	if TournamentManager.has_unfinished():
		caption = "Resume Tournament"
	elif TournamentManager.active != null:
		caption = "View Tournament Results"
	var card := BattleUI.button("", SceneRouter.open_tournament, &"CoralButton")
	card.name = &"OpenTournament"
	card.custom_minimum_size.y = 100
	card.accessibility_name = caption
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.add_child(row)
	row.add_child(GameIcon.new(&"trophy", 76))
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.add_theme_constant_override("separation", 0)
	row.add_child(labels)
	labels.add_child(BattleUI.label(caption, 32))
	if caption == "Tournament":
		labels.add_child(BattleUI.label("Multiple games. One champion.", 21, BattleUI.NAVY))
	body.add_child(card)
	if TournamentManager.active != null and not TournamentManager.has_unfinished():
		var fresh := BattleUI.button("New Tournament",
			SceneRouter.show_tournament.bind(SceneRouter.CupPage.SETUP), &"QuietButton")
		fresh.name = &"NewTournament"
		body.add_child(fresh)
