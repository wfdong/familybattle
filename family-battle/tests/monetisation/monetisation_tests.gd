extends RefCounted

const Mock := preload("res://tests/monetisation/mock_purchase_provider.gd")
const Store := preload("res://core/monetisation/purchase_provider.gd")
const Cup := preload("res://core/tournament/tournament_config.gd")
const FREE := ["tap_battle", "air_hockey", "tic_tac_toe", "fishing_battle"]
const HOME := [&"tap_battle", &"air_hockey", &"tic_tac_toe", &"fishing_battle", &"reaction_battle", &"sumo_battle"]
const TOURNAMENT_POOL := ["tap_battle", "air_hockey", "tic_tac_toe", "reaction_battle", "sumo_battle", "fishing_battle"]
const GRAND := ["reaction_battle", "tap_battle", "air_hockey", "tic_tac_toe", "fishing_battle", "sumo_battle"]
const SAVE := "user://monetisation-test-cup.json"
const MODES := [GameMode.Kind.SINGLE_PLAYER, GameMode.Kind.LOCAL_TWO_PLAYER, GameMode.Kind.FAMILY]


static func run(tree: SceneTree, check: Callable) -> void:
	var previous_save := TournamentManager.save_path
	var previous_size := tree.root.size
	var previous_focused := AppState.application_focused
	var previous_suspended := AppState.application_suspended
	AppState.application_focused = true
	AppState.application_suspended = false
	TournamentManager.save_path = SAVE
	TournamentManager.abandon()
	var capture := OS.get_environment("FAMILY_V09A_CAPTURE_DIR") if DisplayServer.get_name() != "headless" else ""
	if not capture.is_empty():
		DirAccess.make_dir_recursive_absolute(capture)
		tree.root.size = Vector2i(430, 845)
	await _unavailable(tree, check, capture)
	var mock := Mock.new()
	PurchaseManager.install_debug_provider(mock)
	_policy(check)
	await _free_screens(tree, check, capture)
	await _commercial_flow(tree, check, capture, mock)
	await _saved_cups(tree, check, mock)
	TournamentManager.abandon()
	TournamentManager.save_path = previous_save
	TournamentManager.load_progress()
	PurchaseManager.reset_debug_provider()
	tree.root.size = previous_size
	AppState.application_focused = previous_focused
	AppState.application_suspended = previous_suspended
	await _menu(tree)


static func _policy(check: Callable) -> void:
	var registry := AppState.registry
	check.call("Home presentation leaves the ordered tournament input pools unchanged in every mode",
		MODES.all(func(mode: GameMode.Kind) -> bool:
			return AccessPolicy.eligible_tournament_games(Cup.Cup.QUICK, mode, registry,
				Store.Entitlement.FREE) == PackedStringArray(FREE) \
				and [Cup.Cup.QUICK, Cup.Cup.FAMILY, Cup.Cup.GRAND].all(func(cup: int) -> bool:
					return AccessPolicy.eligible_tournament_games(cup, mode, registry,
						Store.Entitlement.FULL_GAME) == PackedStringArray(TOURNAMENT_POOL))))
	check.call("Commercial status leaves all six production definitions playable in the registry",
		registry.all().size() == 6 and AccessPolicy.locked_content(Store.Entitlement.FREE).games.size() == 2)
	for game in registry.all():
		check.call("Free and unknown allow exactly the same base access for %s" % game.id,
			PurchaseManager.can_access_game(game.id) == (String(game.id) in FREE)
			and AccessPolicy.can_access_game(game.id, registry, Store.Entitlement.UNKNOWN) == (String(game.id) in FREE)
			and AccessPolicy.can_access_game(game.id, registry, Store.Entitlement.FULL_GAME))
		if String(game.id) in FREE:
			for mode in MODES:
				check.call("Free %s supports mode %d" % [game.id, mode], PurchaseManager.can_access_game_mode(game.id, mode))
	check.call("Invalid game, mode and cup identifiers are denied even with ownership",
		not AccessPolicy.can_access_game(&"invalid", registry, Store.Entitlement.FULL_GAME)
		and not AccessPolicy.can_access_game_mode(&"tap_battle", 99 as GameMode.Kind, registry, Store.Entitlement.FULL_GAME)
		and not AccessPolicy.can_access_cup(-1, Store.Entitlement.FULL_GAME)
		and not AccessPolicy.can_access_cup(3, Store.Entitlement.FULL_GAME))
	check.call("Free and unknown entitlements deny both larger cups, while verified full unlocks both",
		not PurchaseManager.can_access_cup(Cup.Cup.FAMILY) and not PurchaseManager.can_access_cup(Cup.Cup.GRAND)
		and not AccessPolicy.can_access_cup(Cup.Cup.FAMILY, Store.Entitlement.UNKNOWN)
		and AccessPolicy.can_access_cup(Cup.Cup.FAMILY, Store.Entitlement.FULL_GAME)
		and AccessPolicy.can_access_cup(Cup.Cup.GRAND, Store.Entitlement.FULL_GAME))
	for mode in MODES:
		var config := _quick(mode)
		var seen := {}
		var valid := true
		var random := RandomNumberGenerator.new()
		for seed_value in 128:
			random.seed = seed_value
			var games := PurchaseManager.tournament_sequence(config, registry, random)
			var unique := {}
			for id in games:
				valid = valid and id in FREE and not unique.has(id)
				unique[id] = true
				seen[id] = true
			valid = valid and games.size() == 3
		check.call("128 seeded free Quick Cups in mode %d only use three unique free games and reach all four" % mode,
			valid and seen.size() == 4)
		check.call("Full Game Quick and larger cups have six eligible games in mode %d" % mode,
			AccessPolicy.eligible_tournament_games(Cup.Cup.QUICK, mode, registry, Store.Entitlement.FULL_GAME).size() == 6
			and AccessPolicy.eligible_tournament_games(Cup.Cup.FAMILY, mode, registry, Store.Entitlement.FULL_GAME).size() == 6
			and AccessPolicy.eligible_tournament_games(Cup.Cup.GRAND, mode, registry, Store.Entitlement.FULL_GAME).size() == 6)
	var grand_config := Cup.new(Cup.Cup.GRAND, GameMode.Kind.LOCAL_TWO_PLAYER)
	check.call("Authoritative start rejects a locked, valid Grand Cup and leaves no active save",
		PurchaseManager.tournament_sequence(grand_config, registry, RandomNumberGenerator.new()).is_empty()
		and TournamentManager.start(grand_config, PackedStringArray(GRAND)) == ERR_UNAUTHORIZED
		and TournamentManager.active == null)
	check.call("Free Quick Cup start rejects a valid sequence containing a premium game",
		TournamentManager.start(_quick(), PackedStringArray(GRAND.slice(0, 3))) == ERR_UNAUTHORIZED)


static func _unavailable(tree: SceneTree, check: Callable, capture: String) -> void:
	PurchaseManager.reset_debug_provider()
	await _menu(tree)
	check.call("Default provider has free access on startup and never shows a purchase prompt",
		PurchaseManager.entitlement == Store.Entitlement.UNKNOWN and not PurchaseManager.simulated
		and _panel(tree) == null and _button(tree, "tap_battle").visible and _button(tree, "UnlockFullGame").visible)
	_press(tree, "reaction_battle")
	check.call("Production fallback gate requires adult confirmation and cannot initiate a purchase",
		_panel(tree) != null and _button(tree, "BuyFullGame") == null
		and not PurchaseManager.begin_operation(_panel(tree), Store.Operation.PURCHASE))
	_unlock_gate(tree)
	check.call("Production fallback price is absent, Buy disabled, and Restore does not grant ownership",
		_button(tree, "BuyFullGame").disabled and PurchaseManager.localized_price.is_empty()
		and _button(tree, "RestorePurchases") != null)
	await _capture(tree, capture, "10-purchase-unavailable-phone")
	_press(tree, "RestorePurchases")
	check.call("Unavailable restore keeps the four free games playable", _status(tree).contains("unavailable")
		and PurchaseManager.can_access_game(&"tap_battle") and not PurchaseManager.can_access_game(&"reaction_battle"))
	_press(tree, "ClosePurchase")
	await _settle(tree)


static func _free_screens(tree: SceneTree, check: Callable, capture: String) -> void:
	await _menu(tree)
	check.call("Free Home displays all six cards in the required visual order", _home_has_order(tree))
	check.call("Free Home marks only the final two cards as requiring Full Game", _home_has_locks(tree, true))
	check.call("Free Home keyboard focus follows the visible card order in both directions", _home_focus_order(tree))
	await _capture(tree, capture, "01-free-home-locked-reaction-and-sumo-phone")
	if not capture.is_empty():
		tree.root.size = Vector2i(375, 700)
		await _capture(tree, capture, "18-free-home-narrow-phone")
		tree.root.size = Vector2i(430, 845)
		await _settle(tree)
	for id in ["reaction_battle", "sumo_battle"]:
		var card := _button(tree, id)
		card.grab_focus()
		check.call("Direct routing blocks %s before any session mutation" % id,
			SceneRouter.show_modes(StringName(id)) == ERR_UNAUTHORIZED and
			SceneRouter._change_scene(AppState.registry.find(StringName(id)).scene_path) == ERR_UNAUTHORIZED
			and AppState.session == null)
		_press(tree, id)
		_press(tree, id)
		check.call("Locked %s keeps its artwork and opens just one protected gate" % id,
			card.find_child("CommercialLock", true, false).visible
			and tree.current_scene.find_children("PurchasePanel", "", false, false).size() == 1)
		if id == "reaction_battle":
			await _capture(tree, capture, "08-parental-gate-phone")
		_press(tree, "CancelGate")
		check.call("Gate cancellation clears authorization and restores focus to %s" % id,
			tree.root.gui_get_focus_owner() == card and not PurchaseManager.has_gate_access(_panel(tree)))
		await _settle(tree)
	check.call("Each free Home card routes to the correct game mode screen", await _home_routes(tree, FREE))
	_press(tree, "tap_battle")
	await _settle(tree)
	check.call("Free Home card opens mode selection without a gate", tree.current_scene.scene_file_path == SceneRouter.MODES and _panel(tree) == null)
	await _capture(tree, capture, "02-free-game-modes-phone")
	_press(tree, "FamilyMode")
	_press(tree, "AssistPlayer2")
	await _capture(tree, capture, "03-free-family-phone")
	for id in FREE:
		var game := StringName(id)
		var all_difficulties := true
		for level in [AiDifficulty.Level.EASY, AiDifficulty.Level.NORMAL, AiDifficulty.Level.HARD]:
			await _menu(tree)
			SceneRouter.show_modes(game)
			await _settle(tree)
			all_difficulties = SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, level) == OK \
				and AppState.session.difficulty == level and all_difficulties
			await _settle(tree)
		check.call("Free %s launches every Computer difficulty" % id, all_difficulties)
		var all_help := true
		for player in [1, 2]:
			for level in [FamilyModeConfig.Level.LITTLE, FamilyModeConfig.Level.MORE, FamilyModeConfig.Level.SUPER]:
				await _menu(tree)
				SceneRouter.show_modes(game)
				await _settle(tree)
				all_help = SceneRouter.start_family(player, level) == OK and AppState.session.family.assisted_player == player \
					and AppState.session.family.level == level and all_help
				await _settle(tree)
		check.call("Free %s launches every Family player and assistance combination" % id, all_help)
	await _menu(tree)
	SceneRouter.cup_type = Cup.Cup.QUICK
	SceneRouter.cup_mode = GameMode.Kind.LOCAL_TWO_PLAYER
	_press(tree, "OpenTournament")
	await _settle(tree)
	check.call("Locked Family and Grand Cups remain visible and cannot silently change the selected cup",
		_button(tree, "CupLength1").text.contains("Full Game") and _button(tree, "CupLength2").text.contains("Full Game"))
	await _capture(tree, capture, "04-quick-setup-locked-family-and-grand-phone")
	for id in ["CupLength1", "CupLength2"]:
		_press(tree, id)
		check.call("%s opens a gate while Quick Cup selection remains unchanged" % id,
			_panel(tree) != null and SceneRouter.cup_type == Cup.Cup.QUICK)
		_press(tree, "CancelGate")
		await _settle(tree)
	_press(tree, "PreviewGames")
	await _settle(tree)
	check.call("Free Quick Cup UI renders three free games", SceneRouter.cup_preview.size() == 3
		and Array(SceneRouter.cup_preview).all(func(id: String) -> bool: return id in FREE))
	await _capture(tree, capture, "05-quick-sequence-phone")
	SceneRouter.request_purchase()
	_press(tree, "StartTournament")
	check.call("A queued Start callback behind the parental gate cannot create a cup",
		TournamentManager.active == null and SceneRouter.cup_page == SceneRouter.CupPage.PREVIEW)
	_press(tree, "CancelGate")
	await _settle(tree)
	var selected := SceneRouter.cup_preview
	SceneRouter.cup_preview = PackedStringArray(GRAND.slice(0, 3))
	check.call("Direct preview routing rejects a stale Quick Cup sequence with a premium title",
		SceneRouter.show_tournament(SceneRouter.CupPage.PREVIEW) == ERR_UNAUTHORIZED)
	SceneRouter.cup_preview = selected
	if not capture.is_empty():
		tree.root.size = Vector2i(768, 1024)
		await _capture(tree, capture, "06-quick-sequence-tablet")
		tree.root.size = Vector2i(430, 845)
	await _menu(tree)


static func _commercial_flow(tree: SceneTree, check: Callable, capture: String, mock: Mock) -> void:
	_press(tree, "UnlockFullGame")
	var panel := _panel(tree)
	var answer := panel.find_child("GateAnswer", true, false) as LineEdit
	var pair := PurchaseManager.gate_problem(panel)
	for attempt in 3:
		answer.text = "0"
		_press(tree, "SubmitGate")
	check.call("Three wrong answers clear the field and apply retry delay without revealing the answer",
		answer.text.is_empty() and PurchaseManager.retry_waiting() and _button(tree, "BuyFullGame") == null
		and not PurchaseManager.has_gate_access(panel) and pair.x >= 12)
	_press(tree, "CancelGate")
	await _settle(tree)
	_press(tree, "UnlockFullGame")
	_unlock_gate(tree)
	check.call("Closing and reopening cannot skip the retry delay", _button(tree, "BuyFullGame") == null)
	PurchaseManager._retry_at = 0
	mock.defer_product = true
	_unlock_gate(tree)
	check.call("Loading a delayed localized price disables Buy and leaves the paywall dismissible",
		_status(tree).contains("Loading") and _button(tree, "BuyFullGame").disabled
		and _button(tree, "ClosePurchase").visible)
	mock.defer_product = false
	mock.load_product(FullGameProduct.ID)
	check.call("Correct gate answer shows only the provider's identified mock price",
		_button(tree, "BuyFullGame").text.contains("A$2.99") and PurchaseManager.has_gate_access(_panel(tree)))
	await _capture(tree, capture, "09-purchase-mock-phone")
	if not capture.is_empty():
		tree.root.size = Vector2i(375, 700)
		await _capture(tree, capture, "17-purchase-mock-narrow-phone")
		tree.root.size = Vector2i(430, 845)
	var interrupted := _panel(tree)
	PurchaseManager.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check.call("Application interruption closes the purchase UI and invalidates the correct answer",
		not interrupted.visible and not PurchaseManager.has_gate_access(interrupted)
		and not PurchaseManager.begin_operation(interrupted, Store.Operation.PURCHASE))
	await _settle(tree)
	_press(tree, "UnlockFullGame")
	_unlock_gate(tree)
	mock.next_purchase = Store.Outcome.CANCELLED
	mock.deferred = true
	_press(tree, "BuyFullGame")
	_press(tree, "BuyFullGame")
	_press(tree, "RestorePurchases")
	check.call("Rapid Buy and Restore signals initiate exactly one active purchase",
		mock.purchase_count == 1 and mock.restore_count == 0 and _button(tree, "BuyFullGame").disabled
		and _status(tree).contains("in progress"))
	mock.release_operation()
	mock.deferred = false
	check.call("Purchase cancellation is graceful and leaves Buy available",
		_status(tree) == "Purchase cancelled." and not _button(tree, "BuyFullGame").disabled)
	mock.next_purchase = Store.Outcome.FAILED
	_press(tree, "BuyFullGame")
	check.call("A failed purchase keeps free access and does not grant premium access",
		_status(tree).contains("try again") and PurchaseManager.can_access_game(&"fishing_battle")
		and not PurchaseManager.can_access_game(&"sumo_battle"))
	mock.next_purchase = Store.Outcome.SUCCESS
	mock.verify_success = false
	_press(tree, "BuyFullGame")
	check.call("An operation reporting success alone cannot grant ownership",
		_status(tree).contains("Checking access") and not PurchaseManager.can_access_game(&"sumo_battle"))
	mock.verify_success = true
	mock.next_purchase = Store.Outcome.PENDING
	_press(tree, "BuyFullGame")
	check.call("Pending purchase neither grants ownership nor permits duplicate Buy",
		PurchaseManager.purchase_pending and _status(tree).contains("pending") and _button(tree, "BuyFullGame").disabled
		and not PurchaseManager.can_access_game(&"sumo_battle"))
	mock.next_restore = Store.Outcome.NOTHING_TO_RESTORE
	_press(tree, "RestorePurchases")
	check.call("No restore result leaves approval pending and Full Game locked",
		_status(tree).contains("No previous") and PurchaseManager.purchase_pending
		and PurchaseManager.entitlement == Store.Entitlement.FREE)
	var original_cards := _home_grid(tree).get_children()
	mock.resolve_pending()
	check.call("Verified pending resolution updates the paywall and Home immediately",
		_status(tree) == "Full Game unlocked." and not _button(tree, "BuyFullGame").visible
		and not _button(tree, "UnlockFullGame").visible
		and not _button(tree, "reaction_battle").find_child("CommercialLock", true, false).visible)
	check.call("Mock purchase retains the same Home card nodes in the same order",
		_home_grid(tree).get_children() == original_cards and _home_has_order(tree))
	check.call("Full Game Home removes commercial locks and their accessible labels from both paid cards",
		_home_has_locks(tree, false))
	await _capture(tree, capture, "11-verified-mock-purchase-phone")
	_press(tree, "ClosePurchase")
	await _capture(tree, capture, "12-full-game-mock-home-phone")
	check.call("Full Game Home keyboard focus still follows the visible card order", _home_focus_order(tree))
	if not capture.is_empty():
		tree.root.size = Vector2i(768, 1024)
		await _capture(tree, capture, "19-full-game-mock-home-tablet")
		tree.root.size = Vector2i(430, 845)
		await _settle(tree)
	check.call("Every card opens the correct game from a freshly opened Full Game Home",
		await _home_routes(tree, HOME))
	_press(tree, "OpenSettings")
	await _capture(tree, capture, "13-settings-full-game-mock-phone")
	_press(tree, "SettingsRestore")
	_unlock_gate(tree)
	check.call("Settings Restore moves focus to the separately confirmed restore control",
		tree.root.gui_get_focus_owner() == _button(tree, "RestorePurchases"))
	_press(tree, "ClosePurchase")
	mock.offline = true
	mock.refresh_entitlement()
	check.call("Unknown refresh from offline provider preserves verified ownership",
		PurchaseManager.can_access_game(&"reaction_battle"))
	mock.revoke()
	check.call("Verified revocation locks new premium access and updates Settings",
		not PurchaseManager.can_access_game(&"reaction_battle") and _button(tree, "UnlockFullGame").visible)
	await _capture(tree, capture, "07-settings-free-phone")
	if not capture.is_empty():
		tree.root.size = Vector2i(768, 1024)
		await _menu(tree)
		await _capture(tree, capture, "14-free-home-tablet")
		_press(tree, "UnlockFullGame")
		await _capture(tree, capture, "15-parental-gate-tablet")
		_unlock_gate(tree)
		await _capture(tree, capture, "16-purchase-unavailable-mock-tablet")
		_press(tree, "ClosePurchase")
	mock.offline = false
	await _menu(tree)
	_press(tree, "UnlockFullGame")
	_unlock_gate(tree)
	mock.next_purchase = Store.Outcome.SUCCESS
	_press(tree, "BuyFullGame")
	check.call("A verified successful purchase grants all six games and removes the Home purchase entry",
		PurchaseManager.can_access_game(&"reaction_battle") and PurchaseManager.can_access_game(&"sumo_battle")
		and not _button(tree, "UnlockFullGame").visible)
	_press(tree, "ClosePurchase")
	mock.revoke()
	await _settle(tree)


static func _saved_cups(tree: SceneTree, check: Callable, mock: Mock) -> void:
	var free_sequence := PackedStringArray(FREE.slice(0, 3))
	TournamentManager.start(_quick(), free_sequence)
	var origin := TournamentManager.launch()
	TournamentManager.accept(origin, GameResult.new(7, 3))
	var snapshot := TournamentManager.active.encode()
	SceneRouter.request_purchase(true)
	_unlock_gate(tree)
	mock.next_restore = Store.Outcome.SUCCESS
	_press(tree, "RestorePurchases")
	check.call("Restore grants verified ownership without changing the active free sequence or result",
		PurchaseManager.can_access_cup(Cup.Cup.GRAND) and TournamentManager.active.encode() == snapshot)
	_press(tree, "ClosePurchase")
	await _settle(tree)
	TournamentManager.abandon()
	var grand := Cup.new(Cup.Cup.GRAND, GameMode.Kind.LOCAL_TWO_PLAYER)
	var family := Cup.new(Cup.Cup.FAMILY, GameMode.Kind.LOCAL_TWO_PLAYER)
	var random := RandomNumberGenerator.new()
	random.seed = 403
	var family_games := PurchaseManager.tournament_sequence(family, AppState.registry, random)
	var grand_games := PurchaseManager.tournament_sequence(grand, AppState.registry, random)
	check.call("Paid Family and Grand Cup select exactly five and six unique games",
		family_games.size() == 5 and grand_games.size() == 6
		and Array(family_games).all(func(id: String) -> bool: return Array(family_games).count(id) == 1)
		and Array(grand_games).all(func(id: String) -> bool: return Array(grand_games).count(id) == 1))
	TournamentManager.start(grand, PackedStringArray(GRAND))
	SceneRouter.open_tournament()
	await _settle(tree)
	_press(tree, "NextGame")
	await _settle(tree)
	origin = AppState.session
	mock.revoke()
	check.call("Revocation leaves the active premium production scene and attempt alive",
		origin != null and origin.game_id == &"reaction_battle" and AppState.session == origin
		and tree.current_scene.scene_file_path == AppState.registry.find(&"reaction_battle").scene_path
		and SceneRouter.request_purchase() == ERR_UNAVAILABLE)
	check.call("Revoked active match still commits one result with the existing attempt identity",
		SceneRouter.show_results(GameResult.new(3, 0), origin) == OK
		and SceneRouter.show_results(GameResult.new(3, 0), origin) == ERR_UNAVAILABLE
		and TournamentManager.active.index() == 1)
	await _settle(tree)
	_press(tree, "ViewTournament")
	await _settle(tree)
	var saved := TournamentManager.active.encode()
	check.call("Revoked cup advances to protected saved standings instead of launching its free next game",
		SceneRouter.cup_page == SceneRouter.CupPage.LOCKED and _button(tree, "RestoreSavedCup").visible
		and not _button(tree, "ResumeUnlockedCup").visible and TournamentManager.launch() == null)
	await _menu(tree)
	TournamentManager.load_progress()
	SceneRouter.open_tournament()
	await _settle(tree)
	check.call("Reloading the revoked saved cup preserves the ID, immutable sequence, result and attempt",
		SceneRouter.cup_page == SceneRouter.CupPage.LOCKED and TournamentManager.active.encode() == saved)
	_press(tree, "RestoreSavedCup")
	_unlock_gate(tree)
	_press(tree, "RestorePurchases")
	_press(tree, "ClosePurchase")
	await _settle(tree)
	check.call("Restoration exposes an explicit Resume without implicitly starting a match",
		_button(tree, "ResumeUnlockedCup").visible and AppState.session == null and TournamentManager.active.encode() == saved)
	_press(tree, "ResumeUnlockedCup")
	await _settle(tree)
	check.call("Restored saved cup resumes its original next game from standings", SceneRouter.cup_page == SceneRouter.CupPage.STANDINGS
		and TournamentManager.active.next_game() == &"tap_battle")
	TournamentManager.abandon()
	await _menu(tree)
	SceneRouter.show_modes(&"sumo_battle")
	await _settle(tree)
	SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
	await _settle(tree)
	mock.revoke()
	SceneRouter.show_results(GameResult.new(5, 1), AppState.session)
	await _settle(tree)
	check.call("Standalone premium result stays visible and replay cannot launch after revocation",
		AppState.result != null and SceneRouter.play_again() == ERR_UNAUTHORIZED)
	_press(tree, "PlayAgain")
	check.call("Result replay offers the guarded purchase flow after revocation", _panel(tree) != null)
	_press(tree, "CancelGate")
	await _settle(tree)


static func _home_grid(tree: SceneTree) -> GridContainer:
	return tree.current_scene.find_child("GameGrid", true, false) as GridContainer


static func _home_has_order(tree: SceneTree) -> bool:
	var cards := _home_grid(tree).get_children()
	cards.sort_custom(func(a: Control, b: Control) -> bool:
		if is_equal_approx(a.position.y, b.position.y):
			return a.position.x < b.position.x
		return a.position.y < b.position.y)
	return cards.map(func(card: Control) -> StringName: return card.name) == HOME


static func _home_has_locks(tree: SceneTree, free_edition: bool) -> bool:
	for id: StringName in HOME:
		var card := _button(tree, String(id))
		var lock := card.get_node_or_null("CommercialLock") as Control
		var locked := free_edition and String(id) not in FREE
		if (lock != null and lock.visible) != locked or card.accessibility_name.ends_with("Full Game required") != locked:
			return false
	return true


static func _home_focus_order(tree: SceneTree) -> bool:
	for index in range(HOME.size() - 1):
		var card := _button(tree, String(HOME[index]))
		var next := _button(tree, String(HOME[index + 1]))
		if card.find_next_valid_focus() != next or next.find_prev_valid_focus() != card:
			return false
	return true


static func _home_routes(tree: SceneTree, ids: Array) -> bool:
	var correct := true
	for id in ids:
		_press(tree, String(id))
		await _settle(tree)
		correct = correct and tree.current_scene.scene_file_path == SceneRouter.MODES and _panel(tree) == null \
			and AppState.selected_game != null and AppState.selected_game.id == StringName(id)
		await _menu(tree)
	return correct and _home_has_order(tree)


static func _quick(mode := GameMode.Kind.LOCAL_TWO_PLAYER) -> TournamentConfig:
	return Cup.new(Cup.Cup.QUICK, mode, AiDifficulty.Level.HARD if mode == GameMode.Kind.SINGLE_PLAYER else AiDifficulty.Level.NONE,
		2 if mode == GameMode.Kind.FAMILY else 0, FamilyModeConfig.Level.SUPER if mode == GameMode.Kind.FAMILY else -1)


static func _menu(tree: SceneTree) -> void:
	if tree.current_scene == null:
		await _settle(tree)
	SceneRouter.show_main_menu()
	await _settle(tree)


static func _panel(tree: SceneTree) -> PurchasePanel:
	return tree.current_scene.find_child("PurchasePanel", false, false) as PurchasePanel


static func _button(tree: SceneTree, id: String) -> Button:
	return tree.current_scene.find_child(id, true, false) as Button


static func _press(tree: SceneTree, id: String) -> void:
	var button := _button(tree, id)
	if button == null:
		push_error("Missing monetisation test control: " + id)
		return
	button.pressed.emit()


static func _status(tree: SceneTree) -> String:
	var label := tree.current_scene.find_child("PurchaseStatus", true, false) as Label
	return label.text if label != null else ""


static func _unlock_gate(tree: SceneTree) -> void:
	var panel := _panel(tree)
	var pair := PurchaseManager.gate_problem(panel)
	var answer := panel.find_child("GateAnswer", true, false) as LineEdit
	answer.text = str(pair.x + pair.y)
	_press(tree, "SubmitGate")


static func _settle(tree: SceneTree) -> void:
	for frame in 3:
		await tree.process_frame


static func _capture(tree: SceneTree, directory: String, filename: String) -> void:
	await _settle(tree)
	if directory.is_empty():
		return
	await tree.create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var result := tree.root.get_texture().get_image().save_png(directory.path_join(filename + ".png"))
	if result != OK:
		push_error("Cannot save monetisation capture: " + filename)
