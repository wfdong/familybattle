class_name HockeyInput
extends RefCounted

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player
const KEY_DIRECTIONS := {
	KEY_W: Vector2.UP, KEY_A: Vector2.LEFT, KEY_S: Vector2.DOWN, KEY_D: Vector2.RIGHT,
	KEY_UP: Vector2.UP, KEY_LEFT: Vector2.LEFT, KEY_DOWN: Vector2.DOWN, KEY_RIGHT: Vector2.RIGHT,
}

var router := TouchRouter.new()
var _geometry: HockeyGeometry
var _offsets: Dictionary[GameSession.Player, Vector2] = {}
var _targets: Dictionary[GameSession.Player, Vector2] = {}
var _keys: Dictionary[Key, GameSession.Player] = {}


func _init(rink: HockeyGeometry = null) -> void:
	_geometry = rink if rink != null else HockeyGeometry.new()


# Positional events must be transformed from the viewport to rink units.
func route(event: InputEvent, one: Vector2, two: Vector2, live: bool, allow_two: bool = true) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey:
		_route_key(event, live, allow_two)
	elif event is InputEventScreenTouch:
		_contact(event, event.index, event.position, one, two, live, allow_two)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_contact(event, TouchRouter.MOUSE_CONTACT, event.position, one, two, live, allow_two)
	elif live and event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseMotion:
		var mouse := TouchRouter.MOUSE_CONTACT
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_drop_drag(router.controller_of(mouse))
			router.release(mouse)
		elif live:
			_drag(mouse, event.position)


func target(player: GameSession.Player, position: Vector2) -> Vector2:
	if _targets.has(player):
		return _targets[player]
	var direction := Vector2.ZERO
	for key in _keys:
		if _keys[key] == player:
			direction += Vector2(KEY_DIRECTIONS[key])
	return position + direction.normalized() * C.MAX_PADDLE_SPEED * C.STEP


func controlled(player: GameSession.Player) -> bool:
	return _targets.has(player) or player in _keys.values()


func clear() -> void:
	router.clear()
	_offsets.clear()
	_targets.clear()
	_keys.clear()


func _contact(
	event: InputEvent, index: int, point: Vector2, one: Vector2, two: Vector2, live: bool, allow_two: bool
) -> void:
	var origin := router.controller_of(index)
	var acquired := router.route(event, C.ONE_REGION, C.TWO_REGION,
		live and _can_acquire(point, one, two), allow_two)
	if origin != Player.NONE and router.controller_of(index) == Player.NONE:
		_drop_drag(origin)
	if acquired != Player.NONE:
		var center := one if acquired == Player.ONE else two
		_offsets[acquired] = center - point
		_targets[acquired] = center


func _drop_drag(player: GameSession.Player) -> void:
	_targets.erase(player)
	_offsets.erase(player)


func _can_acquire(point: Vector2, one: Vector2, two: Vector2) -> bool:
	if C.ONE_REGION.has_point(point):
		return not controlled(Player.ONE) and point.distance_squared_to(one) <= _geometry.grab_radius(Player.ONE) ** 2
	if C.TWO_REGION.has_point(point):
		return not controlled(Player.TWO) and point.distance_squared_to(two) <= _geometry.grab_radius(Player.TWO) ** 2
	return false


func _drag(index: int, point: Vector2) -> void:
	var player := router.controller_of(index)
	if _targets.has(player):
		_targets[player] = point + _offsets[player]


func _route_key(event: InputEventKey, live: bool, allow_two: bool) -> void:
	var key := event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if not KEY_DIRECTIONS.has(key) or event.echo:
		return
	if not event.pressed:
		_keys.erase(key)
	elif not _keys.has(key):
		var player := Player.ONE if key in [KEY_W, KEY_A, KEY_S, KEY_D] else Player.TWO
		# Keep rejected keys until release so a held key cannot take over later.
		_keys[key] = player if live and (allow_two or player == Player.ONE) and not _targets.has(player) else Player.NONE
