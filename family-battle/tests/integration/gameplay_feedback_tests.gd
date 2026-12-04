extends RefCounted

const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const H := preload("res://games/air_hockey/air_hockey_config.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")
const P := GameSession.Player
const Touch := preload("res://tests/unit/touch_tests.gd")

class TestClock extends RefCounted:
	var now := 1_000_000

	func read() -> int:
		return now


static func run(tree: SceneTree, check: Callable) -> void:
	var original_motion := SettingsManager.preferences.reduced_motion
	SettingsManager.preferences.reduced_motion = false
	_audio(check)
	_hockey_sample(check)
	await _tap(tree, check)
	await _reaction(tree, check)
	await _board(tree, check)
	await _fishing(tree, check)
	await _sumo_hud(tree, check)
	await _geometry(tree, check)
	await _committed_result(tree, check)
	SettingsManager.preferences.reduced_motion = original_motion


static func _audio(check: Callable) -> void:
	var sound := SettingsManager.preferences.sound_enabled
	var focus := AppState.application_focused
	var suspended := AppState.application_suspended
	SettingsManager.preferences.sound_enabled = false
	AppState.application_focused = true
	AppState.application_suspended = false
	check.call("The sound setting blocks even high-priority win and bite playback",
		not AudioManager.sound_allowed())
	SettingsManager.preferences.sound_enabled = true
	AppState.application_suspended = true
	check.call("Audio is blocked for a suspended application", not AudioManager.sound_allowed())
	AppState.application_suspended = false
	AppState.application_focused = false
	check.call("Audio is blocked without app focus and uses at most one output voice",
		not AudioManager.sound_allowed() and AudioManager.get_child_count() <= 1)
	var previous_contact: int = AudioManager._last_contact
	var previous_tap: int = AudioManager._last_tap
	AudioManager._last_contact = -AudioManager.CONTACT_GAP_USEC
	AudioManager._last_tap = -AudioManager.TAP_GAP_USEC
	check.call("Collision playback shares one rate cap while urgent signals bypass it",
		AudioManager._allow_rate(AudioManager.Cue.PUCK_WALL, 0)
		and not AudioManager._allow_rate(AudioManager.Cue.PUCK_PADDLE, 1000)
		and not AudioManager._allow_rate(AudioManager.Cue.SUMO_CONTACT, 2000)
		and AudioManager._allow_rate(AudioManager.Cue.BITE, 2000)
		and AudioManager._allow_rate(AudioManager.Cue.SUMO_CONTACT, AudioManager.CONTACT_GAP_USEC))
	check.call("Tap playback has its own rate cap independent of contact playback",
		AudioManager._allow_rate(AudioManager.Cue.TAP, 0)
		and not AudioManager._allow_rate(AudioManager.Cue.TAP, 1000)
		and AudioManager._allow_rate(AudioManager.Cue.TAP, AudioManager.TAP_GAP_USEC))
	AudioManager._last_contact = previous_contact
	AudioManager._last_tap = previous_tap
	AppState.application_focused = focus
	AppState.application_suspended = suspended
	SettingsManager.preferences.sound_enabled = sound


static func _tap(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"tap_battle")
	var game := tree.current_scene as TapBattle
	var clock := TestClock.new()
	game.clock = clock.read
	game._start_round()
	game._advance_round(TapBattleRules.COUNTDOWN_SECONDS)
	var fx := game._one_fx
	var point := game._player_one.get_global_rect().get_center()
	tree.root.push_input(Touch.touch(0, point), true)
	tree.root.push_input(Touch.touch(0, point, false), true)
	check.call("The input-transparent tap layer shows an accepted tap immediately",
		fx.mouse_filter == Control.MOUSE_FILTER_IGNORE and game.rules.player_one_taps == 1 and fx.live_count() == 1)
	for i in 40:
		game._score(P.ONE)
	var score := game.rules.player_one_score
	var time := game.rules.round_left
	check.call("Tap visual and sound caps do not cap accepted rapid scores",
		game.rules.player_one_taps == 41 and fx.live_count() == GameplayFX.CAPACITY)
	fx._process(0.4)
	check.call("Effect expiry leaves tap scoring and the authoritative timer unchanged",
		fx.live_count() == 0 and not fx.is_processing() and game.rules.player_one_score == score
		and game.rules.round_left == time)
	SettingsManager.preferences.reduced_motion = true
	game._score(P.ONE)
	check.call("Reduced Motion keeps tap acknowledgement stationary without scaling the score",
		game.rules.player_one_taps == 42 and game._one_score.scale == Vector2.ONE and fx.live_count() == 1)
	SettingsManager.preferences.reduced_motion = false
	game._pause_match()
	check.call("Pausing cancels accumulated tap accents", fx.live_count() == 0 and not fx.is_processing())
	var old_fx: WeakRef = weakref(fx)
	SceneRouter.show_results(GameResult.new(42, 0), game.session)
	await _layout(tree)
	SceneRouter.play_again()
	await _layout(tree)
	var replay := tree.current_scene as TapBattle
	check.call("Replay starts with a fresh effect pool and releases the previous pool",
		old_fx.get_ref() == null and replay._one_fx.live_count() == 0)


static func _reaction(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"reaction_battle")
	var game := tree.current_scene as ReactionBattle
	var clock := TestClock.new()
	var original_sound := SettingsManager.preferences.sound_enabled
	SettingsManager.preferences.sound_enabled = true
	game.clock = clock.read
	game.draw_ready_delay = func() -> int: return R.MIN_ARMED_USEC
	game._start_round()
	clock.now += R.WAIT_USEC
	game._process(0)
	var stream: AudioStream = AudioManager._player.stream if AudioManager._player != null else null
	clock.now += R.MIN_ARMED_USEC
	game._process(0)
	check.call("Reaction green, TAP text and the authoritative timestamp update in the same callback",
		game._light.phase == R.State.GO and game._heading.text == "TAP!" and game.rules._go_at == clock.now
		and game._light.modulate.a == 1.0 and game._light.mouse_filter == Control.MOUSE_FILTER_IGNORE)
	check.call("Green does not replace the wait sound with an anticipatory cue",
		AudioManager._player == null or (stream == AudioManager._tones[AudioManager.Cue.COUNTDOWN]
			and AudioManager._player.stream == stream))
	SettingsManager.preferences.sound_enabled = original_sound


static func _board(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"tic_tac_toe")
	var game := tree.current_scene as TicTacToe
	var square := game._board.square()
	game._place(0)
	var turn := game.rules.turn
	var occupied := game._place(0)
	check.call("A legal mark animates on the square board without postponing or repeating the turn",
		not occupied and turn == P.TWO and game.rules.turn == P.TWO and game._board._pop_cell == 0
		and square.size.x == square.size.y)
	game._pause_for_exit()
	check.call("Board pause settles the mark animation without clearing the move",
		not game._board.is_processing() and game.rules.board[0] == P.ONE)


static func _fishing(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"fishing_battle")
	var game := tree.current_scene as FishingBattle
	var clock := TestClock.new()
	game.clock = clock.read
	game.match_seed = func() -> int: return 781
	game._action_pressed()
	clock.now += F.START_USEC
	game._sync()
	game._act(P.ONE)
	var pond := game._one_view.pond as FishingPond
	var bite_at := game.rules.one.deadline
	game._update_controls()
	var previous_heading := game._heading.text
	game._heading.text = "unchanged sentinel"
	clock.now += 125_000
	game._sync()
	check.call("Fishing skips HUD writes between display boundaries while advancing gameplay",
		game._heading.text == "unchanged sentinel" and game.rules.elapsed == 125_000)
	game._heading.text = previous_heading
	bite_at -= 125_000
	check.call("Casting keeps the future fish out of the visible artwork", pond.visible_fish_kind() == -1)
	SettingsManager.preferences.reduced_motion = true
	clock.now += bite_at
	game._sync()
	check.call("Fishing displays the bite immediately even with ambient motion disabled",
		game.rules.one.state == FishingPlayer.State.BITE and game._one_view.action.text == "REEL IN!"
		and not pond.is_processing() and pond.visible_fish_kind() == -1)
	game._act(P.ONE)
	check.call("Only an accepted catch exposes the fish art and adds the configured points",
		pond.visible_fish_kind() == game.rules.one.fish and game.rules.one.caught == 1
		and game.rules.one.score == F.POINTS[game.rules.one.fish])
	SettingsManager.preferences.reduced_motion = false


static func _sumo_hud(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"sumo_battle")
	var game := tree.current_scene as SumoBattle
	game._action_pressed()
	for tick in SumoConfig.START_TICKS:
		game._step()
	game._timer.text = "unchanged sentinel"
	game._step()
	check.call("Sumo advances physics without rewriting the HUD inside a displayed second",
		game.rules.active_ticks == 1 and game._timer.text == "unchanged sentinel")
	game.rules.active_ticks = SumoConfig.SHRINK_START - 1
	game._step()
	check.call("Sumo updates its HUD at the exact shrinking boundary",
		game.rules.active_ticks == SumoConfig.SHRINK_START and "Ring shrinking" in game._timer.text)


static func _geometry(tree: SceneTree, check: Callable) -> void:
	await _open(tree, &"air_hockey", true)
	var game := tree.current_scene as AirHockey
	var geometry := game.physics.geometry
	var transform := game._arena.rink_transform()
	check.call("Family Hockey renders from the live asymmetric production geometry",
		game._arena.physics.geometry == geometry and geometry.paddle_radius(P.TWO) > geometry.paddle_radius(P.ONE)
		and transform.basis_xform(Vector2(1, 0)).length() == transform.basis_xform(Vector2(0, 1)).length())


static func _hockey_sample(check: Callable) -> void:
	var goals := 0
	var resets := 0
	for direction in [-1.0, 1.0]:
		for offset in [-38.0, -23.0, -8.0, 8.0, 23.0, 38.0]:
			var physics := AirHockeyPhysics.new()
			physics.one.x = 115.0
			physics.two.x = H.SIZE.x - 115.0
			physics.puck = H.CENTER + Vector2(offset, 0)
			physics.velocity = Vector2(-offset * 0.22, direction * 715.0)
			for tick in 360:
				physics.step(physics.one, physics.two)
				if physics.goal != P.NONE or physics.recovery != AirHockeyPhysics.Recovery.NONE:
					goals += int(physics.goal == (P.ONE if direction < 0.0 else P.TWO))
					resets += int(physics.recovery != AirHockeyPhysics.Recovery.NONE)
					break
	check.call("Representative open-lane shots resolve without unnecessary neutral recovery", goals == 12 and resets == 0)
	print("HOCKEY OPEN LANES: 12 scripted standard shots, %d intended goals, %d recoveries" % [goals, resets])


static func _committed_result(tree: SceneTree, check: Callable) -> void:
	var save := TournamentManager.save_path
	TournamentManager.save_path = OS.get_temp_dir().path_join("family-v08b-cup-%d.json" % OS.get_process_id())
	TournamentManager.abandon()
	SceneRouter.show_main_menu()
	await _layout(tree)
	TournamentManager.start(TournamentConfig.new(0, GameMode.Kind.LOCAL_TWO_PLAYER),
		PackedStringArray(["tap_battle", "tic_tac_toe", "fishing_battle"]))
	SceneRouter.show_tournament(SceneRouter.CupPage.STANDINGS)
	await _layout(tree)
	SceneRouter.launch_tournament_game()
	await _layout(tree)
	DirAccess.make_dir_absolute(TournamentManager.save_path + ".tmp")
	SceneRouter.show_results(GameResult.new(3, 2), AppState.session)
	await _layout(tree)
	var result := tree.current_scene
	check.call("An uncommitted tournament result displays retry without celebration",
		TournamentManager.result_pending() and not result._celebrated and TournamentManager.active.index() == 0)
	DirAccess.remove_absolute(TournamentManager.save_path + ".tmp")
	TournamentManager.retry()
	result.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var disk := TournamentSave.read(TournamentManager.save_path, AppState.registry)
	check.call("Tournament celebration starts only after the recorded score is on disk",
		result._celebrated and disk != null and disk.index() == 1 and disk.points() == Vector2i(3, 0))
	var next := result.find_child("ViewTournament", true, false) as Button
	next.pressed.emit()
	next.pressed.emit()
	await _layout(tree)
	check.call("Rapid progression during celebration opens standings only once",
		SceneRouter.cup_page == SceneRouter.CupPage.STANDINGS and TournamentManager.active.index() == 1)
	TournamentManager.abandon()
	TournamentManager.save_path = save
	TournamentManager.load_progress()
	SceneRouter.show_main_menu()
	await _layout(tree)


static func _open(tree: SceneTree, game: StringName, family := false) -> void:
	SceneRouter.show_modes(game)
	await _layout(tree)
	if family:
		SceneRouter.start_family(2, FamilyModeConfig.Level.SUPER)
	else:
		SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
	await _layout(tree)
	tree.current_scene.set_process(false)
	tree.current_scene.set_physics_process(false)


static func _layout(tree: SceneTree) -> void:
	for frame in 4:
		await tree.process_frame
