extends Node
## Desktop capture from real game scenes with controlled clocks and solver poses.

const GAMES := [&"tap_battle", &"reaction_battle", &"tic_tac_toe", &"air_hockey", &"sumo_battle", &"fishing_battle"]
const R := preload("res://games/reaction_battle/reaction_battle_rules.gd")
const H := preload("res://games/air_hockey/air_hockey_config.gd")
const S := preload("res://games/sumo_battle/sumo_config.gd")
const F := preload("res://games/fishing_battle/fishing_config.gd")

var _directory: String
var _tree: SceneTree
var _now := 1_000_000
var _draw_msec := 0
var _frames := 0
var _record_dir: String


func _ready() -> void:
	_run.call_deferred()


func _clock() -> int:
	return _now


func _run() -> void:
	_tree = get_tree()
	reparent(_tree.root)
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or DisplayServer.get_name() == "headless":
		push_error("Provide one capture directory and a graphical display.")
		_tree.quit(1)
		return
	_directory = args[0]
	_record_dir = OS.get_environment("FAMILY_GAMEPLAY_RECORD_DIR")
	DirAccess.make_dir_recursive_absolute(_directory)
	SceneRouter.show_main_menu()
	_tree.root.size = Vector2i(430, 845)
	await _settle()
	for id: StringName in GAMES:
		SceneRouter.show_modes(id)
		await _settle()
		if id == &"tap_battle":
			SceneRouter.start_family(1, FamilyModeConfig.Level.MORE)
		elif id == &"tic_tac_toe":
			SceneRouter.start_game(GameMode.Kind.SINGLE_PLAYER, AiDifficulty.Level.HARD)
		else:
			SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
		await _settle()
		var game := _tree.current_scene
		game.set_process(false)
		game.set_physics_process(false)
		await _capture(String(id) + "-ready")
		await _play(id, game)
		await _settle()
		if _tree.current_scene.scene_file_path != SceneRouter.RESULTS:
			push_error("Did not reach results for " + String(id))
			_tree.quit(1)
			return
		await _tree.create_timer(0.31).timeout
		await _capture(String(id) + "-result")
		SceneRouter.show_main_menu()
		await _settle()
	SceneRouter.show_modes(&"air_hockey")
	await _settle()
	SceneRouter.start_family(2, FamilyModeConfig.Level.SUPER)
	_tree.root.size = Vector2i(768, 1024)
	await _settle()
	await _capture("family-hockey-tablet")
	if not _record_dir.is_empty():
		await _measure_hockey(_tree.current_scene as AirHockey)
	SceneRouter.show_main_menu()
	await _settle()
	TournamentManager.save_path = _directory.path_join(".gallery-cup.json")
	TournamentManager.abandon()
	TournamentManager.start(TournamentConfig.new(0, GameMode.Kind.LOCAL_TWO_PLAYER),
		PackedStringArray(["tap_battle", "tic_tac_toe", "fishing_battle"]))
	for score in [Vector2i(6, 4), Vector2i(1, 0), Vector2i(100, 100)]:
		var attempt := TournamentManager.launch()
		TournamentManager.accept(attempt, GameResult.new(score.x, score.y))
	SceneRouter.show_tournament(SceneRouter.CupPage.FINAL)
	await _capture("championship-tablet")
	TournamentManager.abandon()
	SceneRouter.show_main_menu()
	_tree.root.size = Vector2i(375, 700)
	await _settle()
	SceneRouter.show_settings()
	SettingsManager.preferences.reduced_motion = true
	await _capture("reduced-motion-settings-narrow")
	print("GAMEPLAY GALLERY PASS · %d captures · %d ms scripted frame waits" % [_frames, _draw_msec])
	_tree.quit()


func _play(id: StringName, game: Node) -> void:
	match id:
		&"tap_battle":
			game.clock = _clock
			game._start_round()
			game._advance_round(3.0)
			for tap in 9:
				game._score(GameSession.Player.ONE)
			for tap in 6:
				game._score(GameSession.Player.TWO)
			await _capture("tap_battle-active")
			game._advance_round(10.0)
		&"reaction_battle":
			game.clock = _clock
			game.draw_ready_delay = func() -> int: return R.MIN_ARMED_USEC
			for index in R.WIN_POINTS:
				game._start_round()
				_now += R.WAIT_USEC
				game._process(0.0)
				_now += R.MIN_ARMED_USEC
				game._process(0.0)
				if index == 0:
					await _capture("reaction_battle-active")
				game.rules.press(GameSession.Player.ONE, _now + 267_000)
				_now += 1_000_000
				game._process(0.0)
		&"tic_tac_toe":
			for cell in [0, 3, 1]:
				game._place(cell)
			await _capture("tic_tac_toe-active")
			game._place(4)
			game._place(2)
		&"air_hockey":
			game._action_pressed()
			_serve(game)
			game.physics.puck = Vector2(H.PUCK_RADIUS + 2.0, H.CENTER.y - 40.0)
			game.physics.velocity = Vector2(-890, 50)
			game._step()
			game._arena.queue_redraw()
			await _capture("air_hockey-active")
			for goal in H.GOALS_TO_WIN:
				_serve(game)
				game.physics.puck = Vector2(H.CENTER.x, H.SIZE.y + H.PUCK_RADIUS - 2)
				game.physics.velocity = Vector2(0, 680)
				game._step()
				game._arena.queue_redraw()
				if goal == 0:
					await _capture("air_hockey-goal")
					if not _record_dir.is_empty():
						await _record("hockey-goal", func(_frame: int) -> void:
							game._step()
							game._step()
							game._arena.queue_redraw())
		&"sumo_battle":
			game._action_pressed()
			for tick in S.START_TICKS:
				game._step()
			game.rules.active_ticks = S.SHRINK_START + 5 * S.HZ
			game._update_controls()
			game._redraw()
			await _capture("sumo_battle-active")
			for round_index in S.WINS:
				game.physics.two = Vector2(0, -S.ARENA_RADIUS - 4)
				game._step()
				game._redraw()
				if round_index == 0:
					await _capture("sumo_battle-ring-out")
				if round_index < S.WINS - 1:
					for tick in S.FEEDBACK_TICKS + S.NEXT_TICKS:
						game._step()
		&"fishing_battle":
			game.clock = _clock
			game.match_seed = func() -> int: return 781
			game._action_pressed()
			_now += F.START_USEC
			game._sync()
			game._act(GameSession.Player.ONE)
			game._update_controls()
			_now += game.rules.one.deadline
			game._sync()
			await _capture("fishing_battle-active")
			if not _record_dir.is_empty():
				await _record("fishing-catch", func(frame: int) -> void:
					if frame == 28:
						game._act(GameSession.Player.ONE)
						game._update_controls())
			else:
				game._act(GameSession.Player.ONE)
				game._update_controls()
			await _capture("fishing_battle-catch")
			_now += F.MATCH_USEC
			game._sync()


func _record(name: String, advance: Callable) -> void:
	var path := _record_dir.path_join(name)
	DirAccess.make_dir_recursive_absolute(path)
	for frame in 72:
		advance.call(frame)
		await RenderingServer.frame_post_draw
		var image := _tree.root.get_texture().get_image()
		if image.save_png(path.path_join("%03d.png" % frame)) != OK:
			push_error("Could not record frame " + name)


func _measure_hockey(game: AirHockey) -> void:
	game._action_pressed()
	_serve(game)
	game.set_physics_process(true)
	for warmup in 12:
		await RenderingServer.frame_post_draw
	const FRAME_COUNT := 120
	var started := Time.get_ticks_usec()
	for index in FRAME_COUNT:
		await RenderingServer.frame_post_draw
	var elapsed := Time.get_ticks_usec() - started
	print("HOCKEY DESKTOP SAMPLE: %d post-draw frames in %.1f ms, %.2f ms/frame" % [
		FRAME_COUNT, elapsed / 1000.0, elapsed / 1000.0 / FRAME_COUNT])
	game.set_physics_process(false)


func _serve(game: AirHockey) -> void:
	for step in 375:
		if game.rules.state == AirHockeyRules.State.PLAYING:
			return
		game._step()


func _settle() -> void:
	for frame in 3:
		await _tree.process_frame


func _capture(name: String) -> void:
	var start := Time.get_ticks_msec()
	await _settle()
	await RenderingServer.frame_post_draw
	_draw_msec += Time.get_ticks_msec() - start
	_frames += 1
	var result := _tree.root.get_texture().get_image().save_png(_directory.path_join(name + ".png"))
	if result != OK:
		push_error("Could not save gallery capture " + name)
