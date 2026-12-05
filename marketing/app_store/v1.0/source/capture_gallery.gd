extends Node
## Use as an autoload in a disposable copy of the game. Never ship this script.

const H := preload("res://games/air_hockey/air_hockey_config.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")
const DEST := "user://family-marketing-captures"
const QUICK_GAMES := ["tap_battle", "tic_tac_toe", "fishing_battle"]

var _now := 1_000_000


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _settle()
	DirAccess.make_dir_recursive_absolute(DEST)
	TournamentManager.save_path = DEST.path_join("capture-cup.json")
	TournamentManager.abandon()
	await _home()
	await _capture("home-free")
	await _hockey()
	await _fishing()
	await _family()
	await _solo()
	await _cup()
	await _home()
	SceneRouter.request_purchase()
	await _settle()
	var panel := get_tree().current_scene.find_child("PurchasePanel", false, false) as PurchasePanel
	var pair := PurchaseManager.gate_problem(panel)
	(panel.find_child("GateAnswer", true, false) as LineEdit).text = str(pair.x + pair.y)
	_press("SubmitGate")
	for retry in 50:
		if PurchaseManager.product_status == PurchaseProvider.ProductStatus.AVAILABLE:
			break
		if PurchaseManager.product_status != PurchaseProvider.ProductStatus.LOADING:
			PurchaseManager.load_product(panel)
		await get_tree().create_timer(0.30).timeout
	if PurchaseManager.product_status != PurchaseProvider.ProductStatus.AVAILABLE:
		await _capture("paywall-unavailable")
		push_error("Xcode-local StoreKit did not return product information.")
		return
	await _capture("iap-review")
	_marker("buy-ready")
	for retry in 100:
		if PurchaseManager.entitlement == PurchaseProvider.Entitlement.FULL_GAME:
			break
		await get_tree().create_timer(0.15).timeout
	if PurchaseManager.entitlement != PurchaseProvider.Entitlement.FULL_GAME:
		push_error("The isolated local StoreKit test did not deliver ownership.")
		return
	panel.close()
	await _settle()
	await _capture("home-full")
	SceneRouter.open_tournament()
	await _capture("cup-full")
	_marker("capture-done")


func _hockey() -> void:
	await _mode(&"air_hockey", GameMode.Kind.LOCAL_TWO_PLAYER)
	var hockey := get_tree().current_scene as AirHockey
	hockey.set_physics_process(false)
	hockey._action_pressed()
	for step in 375:
		if hockey.rules.state == AirHockeyRules.State.PLAYING:
			break
		hockey._step()
	hockey.physics.puck = Vector2(H.CENTER.x - 36.0, H.CENTER.y + 15.0)
	hockey.physics.velocity = Vector2(580.0, -840.0)
	hockey._step()
	hockey._arena.queue_redraw()
	await _capture("air-hockey-active")


func _fishing() -> void:
	await _mode(&"fishing_battle", GameMode.Kind.LOCAL_TWO_PLAYER)
	var fishing := get_tree().current_scene as FishingBattle
	fishing.set_process(false)
	fishing.clock = _clock
	fishing.match_seed = func() -> int: return 781
	fishing._action_pressed()
	_now += F.START_USEC
	fishing._sync()
	fishing._act(GameSession.Player.ONE)
	fishing._act(GameSession.Player.TWO)
	_now += fishing.rules.one.deadline
	fishing._sync()
	await _capture("fishing-bite")
	fishing._act(GameSession.Player.ONE)
	fishing._update_controls()
	await _capture("fishing-catch")


func _family() -> void:
	await _home()
	SceneRouter.show_modes(&"tap_battle")
	await _settle()
	_press("FamilyMode")
	_press("AssistPlayer1")
	_press("HelpLevel1")
	await _capture("family-setup")
	_press("StartFamily")
	await _settle()
	var tap := get_tree().current_scene as TapBattle
	tap.set_process(false)
	tap._start_round()
	tap._advance_round(3.0)
	for point in 7:
		tap._score(GameSession.Player.ONE)
	for point in 5:
		tap._score(GameSession.Player.TWO)
	await _capture("family-active")


func _solo() -> void:
	await _home()
	SceneRouter.show_modes(&"tic_tac_toe")
	await _settle()
	_press("SinglePlayer")
	await _capture("computer-difficulty")
	_press("Normal")
	await _settle()
	var board := get_tree().current_scene as TicTacToe
	board._place(0)
	await get_tree().create_timer(1.0).timeout
	if board.rules.turn == GameSession.Player.ONE:
		board._place(4)
	await get_tree().create_timer(0.70).timeout
	await _capture("computer-active")


func _cup() -> void:
	await _home()
	SceneRouter.open_tournament()
	await _capture("quick-cup-setup")
	_press("PreviewGames")
	await _capture("quick-cup-preview")
	TournamentManager.start(TournamentConfig.new(TournamentConfig.Cup.QUICK, GameMode.Kind.LOCAL_TWO_PLAYER),
		PackedStringArray(QUICK_GAMES))
	var attempt := TournamentManager.launch()
	TournamentManager.accept(attempt, GameResult.new(14, 11))
	SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)
	await _capture("tournament-standings")
	for score in [Vector2i(1, 0), Vector2i(450, 300)]:
		attempt = TournamentManager.launch()
		TournamentManager.accept(attempt, GameResult.new(score.x, score.y))
	SceneRouter.show_tournament(SceneRouter.CupPage.FINAL)
	await _capture("championship")
	TournamentManager.abandon()


func _mode(id: StringName, mode: GameMode.Kind) -> void:
	await _home()
	SceneRouter.show_modes(id)
	await _settle()
	SceneRouter.start_game(mode)
	await _settle()


func _home() -> void:
	SceneRouter.show_main_menu()
	await _settle()


func _press(id: String) -> void:
	var button := get_tree().current_scene.find_child(id, true, false) as Button
	assert(button != null and button.is_visible_in_tree(), "Missing visible button: " + id)
	button.pressed.emit()


func _settle() -> void:
	for frame in 3:
		await get_tree().process_frame


func _capture(name: String) -> void:
	await _settle()
	await get_tree().create_timer(0.27).timeout
	await RenderingServer.frame_post_draw
	var viewport := get_viewport()
	var image := viewport.get_texture().get_image()
	var error := image.save_png(DEST.path_join(name + ".png"))
	if error != OK:
		push_error("Capture failed: " + name)
	else:
		print("MARKETING CAPTURE ", name, " ", image.get_size())
	if name == "home-free" or name == "home-full":
		var cards := {}
		var grid := get_tree().current_scene.find_child("GameGrid", true, false) as GridContainer
		for child: Control in grid.get_children():
			var transform := child.get_global_transform_with_canvas()
			var box: Rect2 = transform * Rect2(Vector2.ZERO, child.size)
			cards[String(child.name)] = [box.position.x, box.position.y, box.size.x, box.size.y]
		var data := FileAccess.open(DEST.path_join(name + "-cards.json"), FileAccess.WRITE)
		data.store_string(JSON.stringify(cards))


func _marker(name: String) -> void:
	var file := FileAccess.open(DEST.path_join(name), FileAccess.WRITE)
	file.store_line(name)


func _clock() -> int:
	return _now
