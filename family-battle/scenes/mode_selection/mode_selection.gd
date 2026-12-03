extends MenuPage


func _ready() -> void:
	super._ready()
	var game := AppState.selected_game
	if game == null:
		SceneRouter.show_main_menu.call_deferred()
		return
	body.add_child(GameIcon.new(game.id, 140))
	add_heading(game.display_name, game.description)
	if game.supports(GameMode.Kind.LOCAL_TWO_PLAYER):
		var play := BattleUI.button(
			"Local Two-Player", SceneRouter.start_game.bind(GameMode.Kind.LOCAL_TWO_PLAYER)
		)
		play.name = &"LocalTwoPlayer"
		body.add_child(play)
	add_menu_button("Back to Games")
