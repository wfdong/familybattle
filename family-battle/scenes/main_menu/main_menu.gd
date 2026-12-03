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
	add_heading("Family Battle", "Play together. Laugh together.")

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
