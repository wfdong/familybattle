class_name TicTacToeBoardInput
extends RefCounted

const NO_CELL := -1
const MOUSE := -1
const DRAG_DISTANCE := 16.0

var _held: Dictionary[int, bool] = {}
var _candidate := NO_CELL
var _origin := Vector2.ZERO
var _accepted_cycle := -1


func route(event: InputEvent, cell_at: Callable, cycle: int) -> int:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return NO_CELL
	if event is InputEventScreenTouch:
		return _contact(event.index, event.position, event.pressed, event.canceled, cell_at, cycle)
	if event is InputEventScreenDrag and _held.has(event.index):
		_drag(event.position, cell_at)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		return _contact(MOUSE, event.position, event.pressed, event.canceled, cell_at, cycle)
	if event is InputEventMouseMotion and _held.has(MOUSE):
		_drag(event.position, cell_at)
	return NO_CELL


func clear(cycle: int) -> void:
	_held.clear()
	_candidate = NO_CELL
	_accepted_cycle = cycle


func _contact(
	index: int, position: Vector2, pressed: bool, cancelled: bool, cell_at: Callable, cycle: int
) -> int:
	if cancelled or not pressed:
		if not _held.erase(index):
			return NO_CELL
		var cell := _candidate
		_candidate = NO_CELL
		if cancelled or cell == NO_CELL or cell != cell_at.call(position) or _accepted_cycle == cycle:
			return NO_CELL
		if position.distance_to(_origin) > DRAG_DISTANCE:
			return NO_CELL
		return cell
	if _held.has(index):
		return NO_CELL
	_held[index] = true
	_origin = position
	# An overlapping contact invalidates the whole gesture. The next turn also
	# needs a new down event in a later Godot processing cycle.
	_candidate = cell_at.call(position) if _held.size() == 1 and _accepted_cycle != cycle else NO_CELL
	return NO_CELL


func accept_move(cycle: int) -> void:
	_accepted_cycle = cycle


func _drag(position: Vector2, cell_at: Callable) -> void:
	if position.distance_to(_origin) > DRAG_DISTANCE or cell_at.call(position) != _candidate:
		_candidate = NO_CELL
