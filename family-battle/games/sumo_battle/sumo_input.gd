class_name SumoInput
extends RefCounted

const C := preload("res://games/sumo_battle/sumo_config.gd")
const Player := GameSession.Player
const KEYS := {
	KEY_W: Vector2.UP, KEY_A: Vector2.LEFT, KEY_S: Vector2.DOWN, KEY_D: Vector2.RIGHT,
	KEY_UP: Vector2.UP, KEY_LEFT: Vector2.LEFT, KEY_DOWN: Vector2.DOWN, KEY_RIGHT: Vector2.RIGHT,
}

var router := TouchRouter.new()
var _anchor: Dictionary[GameSession.Player, Vector2] = {}
var _stick: Dictionary[GameSession.Player, Vector2] = {}
var _keys: Dictionary[Key, GameSession.Player] = {}


func route(event: InputEvent, one: Rect2, two: Rect2, live: bool, allow_two: bool = true) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey:
		_key(event, live, allow_two)
	elif event is InputEventScreenTouch:
		_contact(event, event.index, event.position, one, two, live, allow_two)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_contact(event, TouchRouter.MOUSE_CONTACT, event.position, one, two, live, allow_two)
	elif live and event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
			_release(TouchRouter.MOUSE_CONTACT)
		elif live:
			_drag(TouchRouter.MOUSE_CONTACT, event.position)


func movement(player: GameSession.Player) -> Vector2:
	if _stick.has(player):
		return _stick[player]
	var movement_vector := Vector2.ZERO
	for key in _keys:
		if _keys[key] == player:
			movement_vector += Vector2(KEYS[key])
	return movement_vector.limit_length()


func clear() -> void:
	router.clear()
	_anchor.clear()
	_stick.clear()
	_keys.clear()


func _contact(event: InputEvent, index: int, point: Vector2, one: Rect2, two: Rect2, live: bool, allow_two: bool) -> void:
	var previous := router.controller_of(index)
	var origin := Player.ONE if one.has_point(point) else Player.TWO
	var acquired := router.route(event, one, two, live and origin not in _keys.values(), allow_two)
	if previous != Player.NONE and router.controller_of(index) == Player.NONE:
		_anchor.erase(previous)
		_stick.erase(previous)
	if acquired != Player.NONE:
		_anchor[acquired] = point
		_stick[acquired] = Vector2.ZERO


func _release(index: int) -> void:
	var player := router.controller_of(index)
	router.release(index)
	_anchor.erase(player)
	_stick.erase(player)


func _drag(index: int, point: Vector2) -> void:
	var player := router.controller_of(index)
	if not _anchor.has(player):
		return
	var offset := point - _anchor[player]
	var normalized_length := minf(offset.length() / C.JOYSTICK_RADIUS, 1.0)
	var strength := maxf((normalized_length - C.DEAD_ZONE) / (1.0 - C.DEAD_ZONE), 0.0)
	_stick[player] = offset.normalized() * strength


func _key(event: InputEventKey, live: bool, allow_two: bool) -> void:
	var key := event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if not KEYS.has(key) or event.echo:
		return
	if not event.pressed:
		_keys.erase(key)
	elif not _keys.has(key):
		var player := Player.ONE if key in [KEY_W, KEY_A, KEY_S, KEY_D] else Player.TWO
		_keys[key] = player if live and (allow_two or player == Player.ONE) and not _stick.has(player) else Player.NONE
