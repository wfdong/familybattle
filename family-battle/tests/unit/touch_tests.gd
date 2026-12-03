extends RefCounted

const Player := GameSession.Player
const ONE := Rect2(0, 120, 100, 100)
const TWO := Rect2(0, 0, 100, 100)
const ONE_POINT := Vector2(50, 170)
const TWO_POINT := Vector2(50, 50)


static func run(check: Callable) -> void:
	var router := TouchRouter.new()
	check.call("Simultaneous indices acquire independent player locks",
		router.route(touch(0, ONE_POINT), ONE, TWO) == Player.ONE
		and router.route(touch(1, TWO_POINT), ONE, TWO) == Player.TWO
		and router.owner_of(0) == Player.ONE and router.owner_of(1) == Player.TWO)
	check.call("Duplicate press events do not score",
		router.route(touch(0, ONE_POINT), ONE, TWO) == Player.NONE)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = TWO_POINT
	check.call("Held drag across centre keeps origin and does not score",
		router.route(drag, ONE, TWO) == Player.NONE and router.owner_of(0) == Player.ONE)
	check.call("Extra finger on either player is rejected",
		router.route(touch(2, ONE_POINT), ONE, TWO) == Player.NONE
		and router.route(touch(3, TWO_POINT), ONE, TWO) == Player.NONE
		and router.owner_of(2) == Player.ONE and router.owner_of(3) == Player.TWO)
	router.route(touch(0, TWO_POINT, false), ONE, TWO)
	check.call("Cross-region release unlocks the origin only",
		router.owner_of(0) == Player.NONE and router.owner_of(1) == Player.TWO)
	check.call("Held secondary contact cannot take over after release",
		router.route(touch(2, ONE_POINT), ONE, TWO) == Player.NONE
		and router.route(touch(4, ONE_POINT), ONE, TWO) == Player.ONE)
	var cancelled := touch(1, TWO_POINT, false)
	cancelled.canceled = true
	check.call("Cancellation clears the owner and frees the player slot",
		router.route(cancelled, ONE, TWO) == Player.NONE and router.owner_of(1) == Player.NONE
		and router.route(touch(5, TWO_POINT), ONE, TWO) == Player.TWO)
	router.clear()
	check.call("Clear drops all active and rejected contacts", router.owner_of(4) == Player.NONE
		and router.owner_of(5) == Player.NONE
		and router.route(touch(2, ONE_POINT), ONE, TWO) == Player.ONE)
	router.clear()
	check.call("Shared controls do not belong to either player",
		router.route(touch(6, Vector2(50, 110)), ONE, TWO) == Player.NONE
		and router.owner_of(6) == Player.NONE)
	check.call("Pre-round input records the origin without holding a scoring slot",
		router.route(touch(7, ONE_POINT), ONE, TWO, false) == Player.NONE
		and router.owner_of(7) == Player.ONE
		and router.route(touch(7, ONE_POINT), ONE, TWO) == Player.NONE
		and router.route(touch(8, ONE_POINT), ONE, TWO) == Player.ONE)
	router.route(touch(7, ONE_POINT, false), ONE, TWO)
	check.call("Releasing a non-scoring finger leaves the scoring finger locked",
		router.route(touch(9, ONE_POINT), ONE, TWO) == Player.NONE)
	router.clear()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = ONE_POINT
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	check.call("Touch-generated mouse events are ignored",
		router.route(mouse, ONE, TWO) == Player.NONE)
	mouse.device = 0
	check.call("Desktop mouse scores once per press",
		router.route(mouse, ONE, TWO) == Player.ONE and router.route(mouse, ONE, TWO) == Player.NONE)
	mouse.pressed = false
	router.route(mouse, ONE, TWO)
	var first := key(KEY_A)
	var second := key(KEY_L)
	check.call("A and L simulate both players independently",
		router.route(first, ONE, TWO) == Player.ONE and router.route(second, ONE, TWO) == Player.TWO)
	first.echo = true
	check.call("Desktop auto-repeat never scores", router.route(first, ONE, TWO) == Player.NONE)
	first.echo = false
	first.pressed = false
	router.route(first, ONE, TWO)
	first.pressed = true
	check.call("Desktop key release allows the next press",
		router.route(first, ONE, TWO) == Player.ONE)


	router.clear()
	router.route(touch(10, ONE_POINT), ONE, TWO)
	router.route(touch(11, TWO_POINT), ONE, TWO)
	check.call("Unmatched release does not unlock either held player",
		router.route(touch(99, ONE_POINT, false), ONE, TWO) == Player.NONE
		and router.owner_of(10) == Player.ONE and router.owner_of(11) == Player.TWO
		and router.route(touch(12, ONE_POINT), ONE, TWO) == Player.NONE)
	router.route(touch(10, TWO_POINT, false), ONE, TWO)
	check.call("Released index can be reused while the other player is held",
		router.route(touch(10, ONE_POINT), ONE, TWO) == Player.ONE
		and router.owner_of(11) == Player.TWO)
	router.route(touch(11, TWO_POINT, false), ONE, TWO)
	router.route(touch(10, ONE_POINT, false), ONE, TWO)
	check.call("Both releases free their slots and reused indices can switch sides",
		router.route(touch(10, TWO_POINT), ONE, TWO) == Player.TWO
		and router.route(touch(11, ONE_POINT), ONE, TWO) == Player.ONE)
	var pressed_cancellation := touch(10, ONE_POINT)
	pressed_cancellation.canceled = true
	check.call("Cancellation takes precedence over pressed and uses index, not position",
		router.route(pressed_cancellation, ONE, TWO) == Player.NONE
		and router.owner_of(10) == Player.NONE and router.owner_of(11) == Player.ONE
		and router.route(touch(10, TWO_POINT), ONE, TWO) == Player.TWO)

	router.clear()
	router.route(touch(20, ONE_POINT), ONE, TWO)
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.pressed = true
	mouse.position = TWO_POINT
	var emulated_press := router.route(mouse, ONE, TWO)
	mouse.pressed = false
	var emulated_release := router.route(mouse, ONE, TWO)
	check.call("Touch-generated mouse pair cannot score or unlock a held touch",
		emulated_press == Player.NONE and emulated_release == Player.NONE
		and router.owner_of(20) == Player.ONE
		and router.route(touch(21, ONE_POINT), ONE, TWO) == Player.NONE)


static func touch(index: int, point: Vector2, pressed: bool = true) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	return event


static func key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event
