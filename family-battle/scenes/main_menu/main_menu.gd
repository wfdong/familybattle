extends MenuPage

const MASCOTS := preload("res://assets/illustrations/mascots.svg")
# Registry order is also used by the seeded tournament shuffle.
const HOME_CARD_ORDER := [
	&"tap_battle", &"air_hockey", &"tic_tac_toe", &"fishing_battle", &"reaction_battle", &"sumo_battle",
]

var _grid: GridContainer
var _unlock: Button


func _ready() -> void:
	maximum_body_width = 920.0
	super._ready()
	_make_toolbar()
	_make_brand()
	_make_tournament_entry()

	var heading := BattleUI.display("Choose a game", 36)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	body.add_child(heading)
	_grid = GridContainer.new()
	_grid.name = &"GameGrid"
	_grid.add_theme_constant_override("h_separation", BattleUI.SPACE)
	_grid.add_theme_constant_override("v_separation", BattleUI.SPACE)
	body.add_child(_grid)
	for id: StringName in HOME_CARD_ORDER:
		var game := AppState.registry.find(id)
		if game != null:
			_grid.add_child(_make_card(game))
	_unlock = BattleUI.button(FullGameProduct.DISPLAY_NAME, SceneRouter.request_purchase, &"QuietButton")
	_unlock.name = &"UnlockFullGame"
	BattleUI.motion_button(_unlock)
	body.add_child(_unlock)
	body.resized.connect(_update_columns)
	PurchaseManager.entitlement_updated.connect(_refresh_access)
	_update_columns()
	_refresh_access()


func _make_toolbar() -> void:
	var row := HBoxContainer.new()
	var caption := BattleUI.label("Offline play  ·  No ads", BattleUI.SMALL_SIZE, BattleUI.MUTED)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	var settings := BattleUI.button("Settings", SceneRouter.show_settings, &"QuietButton")
	settings.name = &"OpenSettings"
	settings.custom_minimum_size.x = 170
	settings.add_theme_font_size_override("font_size", 24)
	BattleUI.motion_button(settings)
	row.add_child(settings)
	body.add_child(row)


func _make_brand() -> void:
	var panel := PanelContainer.new()
	panel.name = &"BrandPanel"
	panel.add_theme_stylebox_override("panel", BattleUI.surface(BattleUI.BRAND_PEACH, BattleUI.BRAND_LINE, 36, 7))
	body.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	BattleUI.inset(panel, 24, 18).add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", -4)
	row.add_child(words)
	for word in ["Family", "Battle"]:
		var line := BattleUI.display(word, 69, BattleUI.NAVY if word == "Family" else BattleUI.BRAND_CLAY)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(line)
	var tagline := BattleUI.label("Play together. Laugh together.", 23, BattleUI.NAVY)
	tagline.name = &"BrandTagline"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tagline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(tagline)
	var art := BattleUI.illustration(MASCOTS, Vector2(260, 222))
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(art)


func _update_columns() -> void:
	_grid.columns = 3 if body.custom_minimum_size.x >= 820.0 else 2


func _make_card(game: GameDefinition) -> Button:
	var playable := game.availability == GameDefinition.Availability.PLAYABLE
	var card := BattleUI.button(game.display_name, SceneRouter.select_home_game.bind(game.id), &"QuietButton")
	card.name = game.id
	card.disabled = not playable
	card.focus_mode = Control.FOCUS_ALL if playable else Control.FOCUS_NONE
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(204, 174)
	card.accessibility_name = "%s, %s" % [game.display_name, "Play" if playable else "Coming Soon"]
	var tint := GameIcon.game_tint(game.id)
	card.add_theme_stylebox_override("normal", BattleUI.surface(tint, tint.darkened(0.12)))
	card.add_theme_stylebox_override("hover", BattleUI.surface(tint.lightened(0.28), tint.darkened(0.15)))
	card.add_theme_stylebox_override("pressed", BattleUI.surface(tint.darkened(0.09), tint.darkened(0.23), BattleUI.CARD_RADIUS, 0))
	BattleUI.card_content(card, game.display_name, "Full Game" if game.id in AccessPolicy.FULL_GAME_ADDITIONS
		else ("" if playable else "Coming Soon"), GameIcon.new(game.id, 91), BattleUI.NAVY, true)
	if game.id in AccessPolicy.FULL_GAME_ADDITIONS:
		var lock := GameIcon.new(&"lock", 37)
		lock.name = &"CommercialLock"
		card.add_child(lock)
		lock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		lock.offset_left = -45
		lock.offset_top = 6
		lock.offset_right = -8
		lock.offset_bottom = 43
	return card


func _refresh_access() -> void:
	_unlock.visible = PurchaseManager.entitlement != PurchaseProvider.Entitlement.FULL_GAME
	for id: StringName in AccessPolicy.FULL_GAME_ADDITIONS:
		var card := _grid.get_node_or_null(NodePath(String(id))) as Button
		if card == null:
			continue
		var locked := not PurchaseManager.can_access_game(id)
		card.get_node("CommercialLock").visible = locked
		var detail := card.find_child("CardDescription", true, false) as Label
		if detail != null:
			detail.visible = locked
		card.accessibility_name = "%s, %s" % [card.text, "Full Game required" if locked else "Play"]


func _make_tournament_entry() -> void:
	var caption := "Tournament"
	var description := "Multiple games. One champion."
	if TournamentManager.has_unfinished():
		caption = "Resume Tournament"
		description = "Pick up your saved cup."
	elif TournamentManager.active != null:
		caption = "View Tournament Results"
		description = ""
	var card := BattleUI.button(caption, SceneRouter.open_tournament)
	card.name = &"OpenTournament"
	card.custom_minimum_size.y = 121
	BattleUI.card_content(card, caption, description, GameIcon.new(&"trophy", 86), BattleUI.ON_NAVY)
	body.add_child(card)
	if TournamentManager.active != null and not TournamentManager.has_unfinished():
		var fresh := BattleUI.button("New Tournament",
			SceneRouter.show_tournament.bind(SceneRouter.CupPage.SETUP), &"QuietButton")
		fresh.name = &"NewTournament"
		body.add_child(fresh)
		BattleUI.motion_button(fresh)
