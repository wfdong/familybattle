extends Node
## Measures the development executable on a native display with a scripted workload.

const SAMPLE_COUNT := 180
const GAME_IDS := [&"air_hockey", &"sumo_battle", &"fishing_battle"]
const LIVE_STATES := {
	&"air_hockey": AirHockeyRules.State.PLAYING,
	&"sumo_battle": SumoRules.State.PLAYING,
	&"fishing_battle": FishingRules.State.PLAYING,
}

var _tree: SceneTree
var _fishing_offset := 0


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_tree = get_tree()
	reparent(_tree.root)
	if DisplayServer.get_name() == "headless":
		_tree.quit(1)
		return
	_tree.root.size = Vector2i(768, 1024)
	DisplayServer.window_move_to_foreground()
	SettingsManager.preferences.sound_enabled = false
	SceneRouter.show_main_menu()
	await _tree.scene_changed
	await RenderingServer.frame_post_draw
	var launch := OS.get_environment("FAMILY_PERF_LAUNCH_USEC").to_int()
	var boot := roundi(Time.get_unix_time_from_system() * 1_000_000) - launch
	print("PERF startup_engine_ms=%.2f startup_process_ms=%.2f" % [
		Time.get_ticks_usec() / 1000.0, boot / 1000.0 if launch > 0 else -1.0])
	for id: StringName in GAME_IDS:
		var start := Time.get_ticks_usec()
		SceneRouter.show_modes(id)
		await _tree.scene_changed
		await RenderingServer.frame_post_draw
		print("PERF %s menu_to_modes_ms=%.2f" % [id, (Time.get_ticks_usec() - start) / 1000.0])
		start = Time.get_ticks_usec()
		SceneRouter.start_game(GameMode.Kind.LOCAL_TWO_PLAYER)
		await _tree.scene_changed
		await RenderingServer.frame_post_draw
		print("PERF %s modes_to_game_ms=%.2f" % [id, (Time.get_ticks_usec() - start) / 1000.0])
		var game := _tree.current_scene
		match id:
			&"air_hockey":
				game._action_pressed()
				for tick in 375:
					if game.rules.state == AirHockeyRules.State.PLAYING:
						break
					game._step()
			&"sumo_battle":
				game._action_pressed()
				for tick in SumoConfig.START_TICKS:
					game._step()
			&"fishing_battle":
				game.clock = func() -> int: return Time.get_ticks_usec() + _fishing_offset
				game.match_seed = func() -> int: return 781
				game._action_pressed()
				_fishing_offset = FishingConfig.START_USEC
				game._sync()
				game._act(GameSession.Player.ONE)
		if game.rules.state != LIVE_STATES[id]:
			push_error("Performance probe could not start " + id + ". Run with the Godot window focused.")
			_tree.quit(1)
			return
		await _measure(id)
		SceneRouter.show_main_menu()
		await _tree.scene_changed
	print("PERF PASS")
	_tree.quit()


func _measure(id: StringName) -> void:
	for i in 12:
		await RenderingServer.frame_post_draw
	var intervals := PackedFloat32Array()
	var draw_calls := 0.0
	var previous := Time.get_ticks_usec()
	for i in SAMPLE_COUNT:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		intervals.append((now - previous) / 1000.0)
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		previous = now
	intervals.sort()
	print("PERF %s p50_ms=%.2f p95_ms=%.2f draw_calls_mean=%.2f" % [
		id, intervals[floori(SAMPLE_COUNT / 2.0)], intervals[ceili(SAMPLE_COUNT * 0.95) - 1],
		draw_calls / SAMPLE_COUNT])
