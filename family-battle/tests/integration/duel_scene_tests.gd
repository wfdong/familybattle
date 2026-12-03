extends RefCounted

const S := SumoRules.State
const F := FishingRules.State
const P := FishingPlayer.State
const SC := preload("res://games/sumo_battle/sumo_config.gd")
const FC := preload("res://games/fishing_battle/fishing_config.gd")
const InputFixtures := preload("res://tests/unit/touch_tests.gd")
const Player := GameSession.Player


class Clock extends RefCounted:
	var time := 1_000_000

	func read() -> int:
		return time


static func run(tree: SceneTree, check: Callable) -> void:
	SceneRouter.show_main_menu()
	await _layout(tree)
	var initial_orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var resize_connections := tree.root.size_changed.get_connections().size()
	var accumulation := Input.use_accumulated_input
	for attempt in 5:
		var sumo := await _open(tree, &"sumo_battle") as SumoBattle
		check.call("Sumo menu and local mode open a ready game, cycle %d" % (attempt + 1),
			sumo != null and sumo.rules.state == S.READY)
		if sumo == null:
			return
		sumo.set_physics_process(false)
		if attempt == 0:
			await _sumo_input_and_pause(tree, sumo, check)
			_sumo_clock_and_mouse(tree, sumo, check)
		else:
			_button(tree, &"RoundAction").pressed.emit()
			_sumo_advance(sumo, SC.START_TICKS)
		for round_number in SC.WINS:
			sumo.physics.two = Vector2(0, SC.ARENA_RADIUS + 4)
			sumo._step()
			if round_number < SC.WINS - 1:
				_sumo_advance(sumo, SC.FEEDBACK_TICKS + SC.NEXT_TICKS)
		await _layout(tree)
		var old_sumo: WeakRef = weakref(sumo)
		if not await _replay(tree, check, &"sumo_battle", 3, 0):
			return
		var fresh_sumo := tree.current_scene as SumoBattle
		check.call("Sumo replay frees old nodes, clears motion and restores the full ring",
			old_sumo.get_ref() == null and fresh_sumo.rules.state == S.READY
			and fresh_sumo.physics.one == Vector2(0, SC.SPAWN_DISTANCE) and fresh_sumo.physics.one_velocity == Vector2.ZERO
			and fresh_sumo.rules.active_ticks == 0)
		_button(tree, &"MainMenu").pressed.emit()
		await _layout(tree)

		var fishing := await _open(tree, &"fishing_battle") as FishingBattle
		check.call("Fishing menu and local mode open a ready game, cycle %d" % (attempt + 1),
			fishing != null and fishing.rules.state == F.READY)
		if fishing == null:
			return
		var clock := Clock.new()
		fishing.clock = clock.read
		fishing.match_seed = func() -> int: return 431
		fishing.set_process(false)
		_button(tree, &"RoundAction").pressed.emit()
		if attempt == 0:
			_fishing_input_and_pause(tree, fishing, clock, check)
		elif attempt == 1:
			_fishing_mouse_and_cutoff(tree, fishing, clock, check)
		else:
			_shift(fishing, clock, FC.START_USEC)
		var one := fishing.rules.one.score
		var two := fishing.rules.two.score
		if fishing.rules.state != F.FINISHED:
			_shift(fishing, clock, FC.MATCH_USEC)
		await _layout(tree)
		if tree.current_scene.scene_file_path == SceneRouter.RESULTS:
			var detail: String = AppState.result.detail
			check.call("Fishing shared Results renders both players' catch statistics",
				"Player 1" in detail and "Player 2" in detail and "Best catch" in detail
				and ("1 caught" in detail if attempt < 2 else "No fish caught" in detail))
		var old_fishing: WeakRef = weakref(fishing)
		if not await _replay(tree, check, &"fishing_battle", one, two):
			return
		var fresh_fishing := tree.current_scene as FishingBattle
		check.call("Fishing replay frees old nodes and resets time, catches and score",
			old_fishing.get_ref() == null and fresh_fishing.rules.state == F.READY
			and fresh_fishing.rules.elapsed == 0 and fresh_fishing.rules.one.caught == 0
			and fresh_fishing.rules.two.score == 0 and fresh_fishing.rules.one.best == -1)
		_button(tree, &"MainMenu").pressed.emit()
		await _layout(tree)

	await _exit_while_playing(tree, check)
	await _exit_during_feedback(tree, check)
	check.call("V0.4 navigation keeps the global input setting and resize connection count",
		Input.use_accumulated_input == accumulation
		and tree.root.size_changed.get_connections().size() == resize_connections)
	check.call("V0.4 navigation and replay leave no orphan nodes or stale sessions",
		Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == initial_orphans
		and AppState.session == null and tree.current_scene.scene_file_path == SceneRouter.MENU)


static func _sumo_input_and_pause(tree: SceneTree, game: SumoBattle, check: Callable) -> void:
	var bottom := _point(tree, &"StickOne")
	var top := _point(tree, &"StickTwo")
	_button(tree, &"RoundAction").pressed.emit()
	tree.root.push_input(InputFixtures.touch(1, bottom), true)
	_sumo_advance(game, SC.START_TICKS)
	_drag(tree, 1, bottom + Vector2(50, 0))
	check.call("Sumo viewport rejects a joystick touch held from countdown",
		game.controls.movement(Player.ONE) == Vector2.ZERO)
	tree.root.push_input(InputFixtures.touch(1, bottom, false), true)
	tree.root.push_input(InputFixtures.touch(1, bottom), true)
	tree.root.push_input(InputFixtures.touch(2, top), true)
	_drag(tree, 1, bottom + Vector2(50, 0))
	_drag(tree, 2, top + Vector2(-50, 0))
	var one_before := game.physics.one
	var two_before := game.physics.two
	game.set_physics_process(true)
	for frame in 5:
		await tree.physics_frame
	game.set_physics_process(false)
	check.call("Sumo live Godot physics callbacks move both viewport-controlled fighters",
		game.physics.one.x > one_before.x and game.physics.two.x < two_before.x)

	game.rules.active_ticks = 21 * SC.HZ
	var tick := game.rules.active_ticks
	var pose := game.physics.one
	var speed := game.physics.one_velocity
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	game.set_physics_process(true)
	for frame in 5:
		await tree.physics_frame
	game.set_physics_process(false)
	check.call("Sumo queued Resume cannot change pose, velocity or shrink time while unfocused",
		game.rules.state == S.PAUSED and game.rules.active_ticks == tick and game.physics.one == pose
		and game.physics.one_velocity == speed and game.controls.movement(Player.TWO) == Vector2.ZERO)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"RoundAction").pressed.emit()
	_drag(tree, 2, top + Vector2(-70, 0))
	check.call("Sumo needs a fresh touch after both foreground conditions clear",
		game.rules.state == S.PLAYING and game.controls.movement(Player.TWO) == Vector2.ZERO)


static func _sumo_clock_and_mouse(tree: SceneTree, game: SumoBattle, check: Callable) -> void:
	var bottom := _point(tree, &"StickOne")
	var top := _point(tree, &"StickTwo")
	_mouse(tree, bottom, true)
	_mouse_motion(tree, bottom + Vector2(55, 0), MOUSE_BUTTON_MASK_LEFT)
	var mouse_drives := game.controls.movement(Player.ONE).x > 0.5
	_mouse_motion(tree, bottom + Vector2(55, 0), 0)
	_mouse(tree, top, true)
	_mouse_motion(tree, top - Vector2(55, 0), MOUSE_BUTTON_MASK_LEFT)
	check.call("Sumo mouse motion with no button releases a lost press and permits either stick",
		mouse_drives and game.controls.movement(Player.ONE) == Vector2.ZERO
		and game.controls.movement(Player.TWO).x < -0.5)
	_mouse(tree, top, false)

	game.physics.reset()
	var ticks := game.rules.active_ticks
	game._physics_process(0.25)
	check.call("Sumo consumes all delivered callback time during a long frame",
		game.rules.active_ticks == ticks + 30)
	ticks = game.rules.active_ticks
	game._physics_process(SC.STEP * 0.5)
	_button(tree, &"Pause").pressed.emit()
	game._physics_process(0.25)
	_button(tree, &"RoundAction").pressed.emit()
	game._physics_process(SC.STEP * 0.5)
	check.call("Sumo pause preserves a partial simulation step and ignores paused time",
		game.rules.active_ticks == ticks + 1)

	game.physics.one = Vector2(-50, 0)
	game.physics.two = Vector2(50, 0)
	game.physics.one_velocity = Vector2(300, 0)
	game.physics.two_velocity = Vector2(-300, 0)
	var collision_tick := game.rules.active_ticks
	_button(tree, &"Pause").pressed.emit()
	game._physics_process(0.25)
	check.call("Sumo explicit Pause freezes an imminent collision and both velocities",
		not game.physics.collided and game.physics.one == Vector2(-50, 0)
		and game.physics.two == Vector2(50, 0) and game.physics.one_velocity == Vector2(300, 0)
		and game.physics.two_velocity == Vector2(-300, 0) and game.rules.active_ticks == collision_tick)
	_button(tree, &"RoundAction").pressed.emit()
	game._physics_process(SC.STEP)
	check.call("Sumo resolves the imminent collision on the first resumed physics step",
		game.physics.collided and game.physics.one_velocity.x < 0.0
		and game.physics.two_velocity.x > 0.0 and game.rules.active_ticks == collision_tick + 1)


static func _fishing_input_and_pause(tree: SceneTree, game: FishingBattle, clock: Clock, check: Callable) -> void:
	var bottom := _point(tree, &"PondOne")
	var top := _point(tree, &"PondTwo")
	tree.root.push_input(InputFixtures.touch(4, bottom), true)
	game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_shift(game, clock, FC.START_USEC * 2)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"RoundAction").pressed.emit()
	check.call("Fishing countdown is frozen until background and focus conditions both clear",
		game.rules.state == F.PAUSED and game.rules.countdown == FC.START_USEC)
	game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_button(tree, &"RoundAction").pressed.emit()
	_shift(game, clock, FC.START_USEC)
	_drag(tree, 4, top)
	tree.root.push_input(InputFixtures.touch(4, top, false), true)
	check.call("Fishing rejects a held pre-round touch and its cross-pond motion",
		game.rules.one.state == P.READY_TO_CAST and game.rules.two.state == P.READY_TO_CAST)
	tree.root.push_input(InputFixtures.touch(4, bottom), true)
	tree.root.push_input(InputFixtures.touch(5, top), true)
	var emulated := InputEventMouseButton.new()
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.position = bottom
	emulated.pressed = true
	tree.root.push_input(emulated, true)
	tree.root.push_input(InputFixtures.key(KEY_A), true)
	tree.root.push_input(InputFixtures.touch(6, bottom), true)
	check.call("Fishing simultaneous touches cast once per pond despite emulated mouse, keys and extra fingers",
		game.rules.one.state == P.WAITING and game.rules.two.state == P.WAITING
		and game.rules.one.deadline == game.rules.two.deadline)
	tree.root.push_input(InputFixtures.touch(5, top, false), true)
	_shift(game, clock, game.rules.one.deadline - game.rules.elapsed)
	_drag(tree, 4, top)
	tree.root.push_input(InputFixtures.touch(5, top), true)
	check.call("Fishing held cast cannot reel, while the other player can catch independently",
		game.rules.one.state == P.BITE and game.rules.one.score == 0 and game.rules.two.caught == 1)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var elapsed := game.rules.elapsed
	_shift(game, clock, 10_000_000)
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_button(tree, &"RoundAction").pressed.emit()
	_drag(tree, 4, bottom)
	tree.root.push_input(InputFixtures.touch(4, bottom, false), true)
	check.call("Fishing resumed bite consumes one miss without points or stale input",
		game.rules.elapsed == elapsed and game.rules.one.missed == 1 and game.rules.one.score == 0
		and game.rules.two.caught == 1 and game.rules.one.state == P.FEEDBACK)


static func _fishing_mouse_and_cutoff(tree: SceneTree, game: FishingBattle, clock: Clock, check: Callable) -> void:
	var point := _point(tree, &"PondOne")
	_shift(game, clock, FC.START_USEC)
	_mouse(tree, point, true)
	var cast := game.touch_router.controller_of(TouchRouter.MOUSE_CONTACT) == Player.ONE
	_mouse_motion(tree, point, MOUSE_BUTTON_MASK_LEFT, InputEvent.DEVICE_ID_EMULATION)
	_mouse_motion(tree, point, 0, InputEvent.DEVICE_ID_EMULATION)
	check.call("Fishing ignores emulated motion when a physical mouse owns the pond",
		cast and game.touch_router.controller_of(TouchRouter.MOUSE_CONTACT) == Player.ONE)
	_mouse_motion(tree, point, 0)
	_shift(game, clock, game.rules.one.deadline - game.rules.elapsed)
	_mouse(tree, point, true)
	check.call("Fishing recovers a missed desktop release and accepts the next reel exactly once",
		game.rules.one.caught == 1 and game.rules.one.attempts == 1 and game.rules.one.score > 0)
	_mouse(tree, point, false)
	clock.time += FC.MATCH_USEC - game.rules.elapsed
	tree.root.push_input(InputFixtures.touch(15, point), true)
	check.call("Fishing cutoff triggered inside input leaves no new owner or post-match score",
		game.rules.state == F.FINISHED and game.rules.one.caught == 1
		and game.touch_router.owner_of(15) == Player.NONE)


static func _exit_while_playing(tree: SceneTree, check: Callable) -> void:
	var sumo := await _open(tree, &"sumo_battle") as SumoBattle
	if sumo == null:
		check.call("Sumo opens for an active exit", false)
		return
	sumo.set_physics_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	_sumo_advance(sumo, SC.START_TICKS)
	var bottom := _point(tree, &"StickOne")
	tree.root.push_input(InputFixtures.touch(4, bottom), true)
	_drag(tree, 4, bottom + Vector2(60, 0))
	var owners := sumo.controls
	var old: WeakRef = weakref(sumo)
	SceneRouter.show_main_menu()
	await _layout(tree)
	check.call("Sumo active exit releases ownership and frees the scene",
		old.get_ref() == null and owners.movement(Player.ONE) == Vector2.ZERO)

	var fishing := await _open(tree, &"fishing_battle") as FishingBattle
	if fishing == null:
		check.call("Fishing opens for an active exit", false)
		return
	var clock := Clock.new()
	fishing.clock = clock.read
	fishing.set_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	_shift(fishing, clock, FC.START_USEC)
	tree.root.push_input(InputFixtures.touch(4, _point(tree, &"PondOne")), true)
	var router := fishing.touch_router
	old = weakref(fishing)
	_shift(fishing, clock, FC.MATCH_USEC)
	SceneRouter.show_main_menu()
	await _layout(tree)
	check.call("Fishing exit clears ownership and suppresses a pending Results callback",
		old.get_ref() == null and router.owner_of(4) == Player.NONE and tree.current_scene.scene_file_path == SceneRouter.MENU
		and AppState.result == null)


static func _exit_during_feedback(tree: SceneTree, check: Callable) -> void:
	var sumo := await _open(tree, &"sumo_battle") as SumoBattle
	if sumo == null:
		check.call("Sumo opens for feedback exit", false)
		return
	sumo.set_physics_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	_sumo_advance(sumo, SC.START_TICKS)
	sumo.physics.two = Vector2(SC.ARENA_RADIUS + 5, 0)
	sumo._step()
	sumo._physics_process(0.25)
	var remaining := sumo.rules.remaining
	sumo.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	sumo._physics_process(0.75)
	sumo.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	check.call("Sumo foreground restoration holds round feedback until Resume",
		sumo.rules.state == S.PAUSED and sumo.rules.remaining == remaining and sumo.rules.one_score == 1)
	_button(tree, &"RoundAction").pressed.emit()
	var sumo_ref: WeakRef = weakref(sumo)
	var sumo_rules := sumo.rules
	SceneRouter.show_main_menu()
	await _layout(tree)
	check.call("Sumo leaving round feedback frees the scene without starting the next round",
		sumo_ref.get_ref() == null and sumo_rules.state == S.ROUND_RESULT
		and sumo_rules.remaining == remaining and AppState.result == null)

	var fishing := await _open(tree, &"fishing_battle") as FishingBattle
	if fishing == null:
		check.call("Fishing opens for feedback exit", false)
		return
	var clock := Clock.new()
	fishing.clock = clock.read
	fishing.set_process(false)
	_button(tree, &"RoundAction").pressed.emit()
	_shift(fishing, clock, FC.START_USEC)
	var point := _point(tree, &"PondTwo")
	_mouse(tree, point, true)
	_mouse(tree, point, false)
	_shift(fishing, clock, fishing.rules.two.deadline - fishing.rules.elapsed)
	_mouse(tree, point, true)
	var fishing_ref: WeakRef = weakref(fishing)
	var fishing_rules := fishing.rules
	var router := fishing.touch_router
	SceneRouter.show_main_menu()
	await _layout(tree)
	check.call("Fishing leaving catch feedback frees the scene and clears the held reel",
		fishing_ref.get_ref() == null and fishing_rules.two.state == P.FEEDBACK and fishing_rules.two.caught == 1
		and router.owner_of(TouchRouter.MOUSE_CONTACT) == Player.NONE and AppState.result == null)


static func _replay(tree: SceneTree, check: Callable, game_id: StringName, one: int, two: int) -> bool:
	var results := tree.current_scene.scene_file_path == SceneRouter.RESULTS and AppState.result != null
	check.call("%s renders the final scores in shared Results" % game_id,
		results and AppState.result.player_one_score == one and AppState.result.player_two_score == two)
	if not results:
		return false
	var replay := _button(tree, &"PlayAgain")
	replay.pressed.emit()
	var session := AppState.session
	replay.pressed.emit()
	await _layout(tree)
	check.call("%s ignores rapid Replay duplication" % game_id,
		AppState.session == session and AppState.result == null)
	return true


static func _open(tree: SceneTree, game_id: StringName) -> Node:
	_button(tree, game_id).pressed.emit()
	await _layout(tree)
	if tree.current_scene.scene_file_path != SceneRouter.MODES:
		return null
	_button(tree, &"LocalTwoPlayer").pressed.emit()
	await _layout(tree)
	return tree.current_scene


static func _layout(tree: SceneTree) -> void:
	await tree.process_frame
	await tree.process_frame


static func _sumo_advance(game: SumoBattle, ticks: int) -> void:
	for step in ticks:
		game._step()


static func _shift(game: FishingBattle, clock: Clock, delta: int) -> void:
	clock.time += delta
	game._sync()


static func _drag(tree: SceneTree, index: int, point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = point
	tree.root.push_input(event, true)


static func _mouse(tree: SceneTree, point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = pressed
	tree.root.push_input(event, true)


static func _mouse_motion(tree: SceneTree, point: Vector2, mask: int, device: int = 0) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.button_mask = mask
	event.device = device
	tree.root.push_input(event, true)


static func _point(tree: SceneTree, name: StringName) -> Vector2:
	var control := tree.current_scene.find_child(name, true, false) as Control
	return control.get_global_rect().get_center()


static func _button(tree: SceneTree, name: StringName) -> Button:
	return tree.current_scene.find_child(name, true, false) as Button
