class_name TouchRouter
extends RefCounted

const Player := GameSession.Player

const MOUSE_CONTACT := -1
const KEY_ONE_CONTACT := -2
const KEY_TWO_CONTACT := -3

# Keep every origin until release, including contacts that did not score.
# Only accepted contacts hold a player slot.
var _contacts: Dictionary[int, GameSession.Player] = {}
var _player_contacts: Dictionary[GameSession.Player, int] = {}


func route(
	event: InputEvent, player_one: Rect2, player_two: Rect2,
	accept_new_presses: bool = true, allow_two: bool = true
) -> GameSession.Player:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return Player.NONE
	if not allow_two:
		player_two = Rect2()
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			release(event.index)
			return Player.NONE
		return _press(
			event.index, _player_at(event.position, player_one, player_two), accept_new_presses
		)
	if event is InputEventScreenDrag:
		# Ownership follows the press index and never changes on motion.
		return Player.NONE
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.canceled or not event.pressed:
			release(MOUSE_CONTACT)
			return Player.NONE
		return _press(
			MOUSE_CONTACT, _player_at(event.position, player_one, player_two), accept_new_presses
		)
	if event is InputEventKey and not event.echo:
		var key: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
		match key:
			KEY_A:
				return _route_key(event, KEY_ONE_CONTACT, Player.ONE, accept_new_presses)
			KEY_L:
				if not allow_two:
					return Player.NONE
				return _route_key(event, KEY_TWO_CONTACT, Player.TWO, accept_new_presses)
	return Player.NONE


func owner_of(contact: int) -> GameSession.Player:
	return _contacts.get(contact, Player.NONE)


func controller_of(contact: int) -> GameSession.Player:
	var player := owner_of(contact)
	if _player_contacts.has(player) and _player_contacts[player] == contact:
		return player
	return Player.NONE


func clear() -> void:
	_contacts.clear()
	_player_contacts.clear()


func _route_key(
	event: InputEventKey, contact: int, player: GameSession.Player, accept_new_presses: bool
) -> GameSession.Player:
	if not event.pressed:
		release(contact)
		return Player.NONE
	return _press(contact, player, accept_new_presses)


func _press(contact: int, player: GameSession.Player, accept_new_presses: bool) -> GameSession.Player:
	if _contacts.has(contact):
		return Player.NONE
	_contacts[contact] = player
	if not accept_new_presses or player == Player.NONE or _player_contacts.has(player):
		return Player.NONE
	_player_contacts[player] = contact
	return player


func release(contact: int) -> void:
	var owner := owner_of(contact)
	_contacts.erase(contact)
	if _player_contacts.has(owner) and _player_contacts[owner] == contact:
		_player_contacts.erase(owner)


func _player_at(position: Vector2, player_one: Rect2, player_two: Rect2) -> GameSession.Player:
	if player_one.has_point(position):
		return Player.ONE
	if player_two.has_point(position):
		return Player.TWO
	return Player.NONE
