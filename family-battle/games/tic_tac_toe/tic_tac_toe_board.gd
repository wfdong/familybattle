class_name TicTacToeBoard
extends Control

const X_COLOR := Color("#b23427")
const O_COLOR := Color("#10658e")
const HIGHLIGHT := Color("#ffecb2")
const LINE_DURATION := 0.28
const MARK_DURATION := 0.17

var _board := PackedInt32Array()
var _line := PackedInt32Array()
var _line_progress := 1.0
var _hint := -1
var _pop_cell := -1
var _pop_progress := 1.0
var _frame_style := BattleUI.surface(BattleUI.NAVY, Color("#1c2a3e"), 30, 6)
var _cell_style := BattleUI.box(BattleUI.PAPER, 22)
var _winning_style := BattleUI.box(HIGHLIGHT, 22)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 396
	resized.connect(queue_redraw)


func _ready() -> void:
	set_process(_line_progress < 1.0 or _pop_progress < 1.0)


func show_position(board: PackedInt32Array, line := PackedInt32Array()) -> void:
	_hint = -1
	_board = board.duplicate()
	_line = line.duplicate()
	_line_progress = 0.0 if _line.size() == 3 and not BattleUI.reduced_motion() else 1.0
	set_process(_line_progress < 1.0 or _pop_progress < 1.0)
	queue_redraw()


func mark_played(cell: int) -> void:
	_pop_cell = cell
	_pop_progress = 1.0 if BattleUI.reduced_motion() else 0.0
	set_process(_line_progress < 1.0 or _pop_progress < 1.0)
	queue_redraw()


func settle_marks() -> void:
	_pop_progress = 1.0
	_line_progress = 1.0
	set_process(false)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		settle_marks()


func show_hint(cell: int) -> void:
	_hint = cell if cell >= 0 and cell < _board.size() and _board[cell] == GameSession.Player.NONE else -1
	queue_redraw()


func square() -> Rect2:
	var side := minf(minf(size.x, size.y), 680.0)
	var extent := Vector2(side, side)
	return Rect2((size - extent) * 0.5, extent)


func cell_rect(index: int) -> Rect2:
	var area := square()
	var edge := area.size.x / 3.0
	var cell := Vector2(index % 3, floori(index / 3.0))
	return Rect2(area.position + cell * edge, Vector2(edge, edge)).grow(-4.0)


func cell_at(viewport_position: Vector2) -> int:
	var local := get_global_transform_with_canvas().affine_inverse() * viewport_position
	for index in TicTacToeRules.CELL_COUNT:
		if cell_rect(index).has_point(local):
			return index
	return TicTacToeBoardInput.NO_CELL


func _process(delta: float) -> void:
	_line_progress = minf(_line_progress + delta / LINE_DURATION, 1.0)
	_pop_progress = minf(_pop_progress + delta / MARK_DURATION, 1.0)
	queue_redraw()
	if _line_progress >= 1.0 and _pop_progress >= 1.0:
		set_process(false)


func _draw() -> void:
	var area := square()
	if area.size.x < 30.0:
		return
	draw_style_box(_frame_style, area)
	for index in TicTacToeRules.CELL_COUNT:
		var style := _winning_style if index in _line or index == _hint else _cell_style
		draw_style_box(style, cell_rect(index))
	if _hint >= 0:
		var cell := cell_rect(_hint)
		var star := PackedVector2Array()
		for point in 10:
			var radius := cell.size.x * (0.18 if point % 2 == 0 else 0.08)
			star.append(cell.get_center() + Vector2.from_angle(-PI * 0.5 + point * TAU / 10) * radius)
		draw_colored_polygon(star, BattleUI.NAVY)
	if _line.size() == 3:
		var start := cell_rect(_line[0]).get_center()
		var finish := cell_rect(_line[2]).get_center()
		if _line_progress > 0.0:
			draw_line(start, start.lerp(finish, _line_progress), Color("#d89a2d"), 9.0, true)
	for index in _board.size():
		var marker_scale := lerpf(0.76, 1.0, ease(_pop_progress, 0.44)) if index == _pop_cell else 1.0
		_draw_mark(_board[index], cell_rect(index), marker_scale)


func _draw_mark(player: int, area: Rect2, marker_scale: float) -> void:
	var center := area.get_center()
	var half := area.size.x * 0.23 * marker_scale
	var stroke := maxf(area.size.x * 0.085, 4.0)
	var shadow := center + Vector2(0, stroke * 0.3)
	if player == GameSession.Player.ONE:
		draw_line(shadow - Vector2(half, half), shadow + Vector2(half, half), BattleUI.CORAL_LIGHT, stroke * 1.12, true)
		draw_line(shadow - Vector2(half, -half), shadow + Vector2(half, -half), BattleUI.CORAL_LIGHT, stroke * 1.12, true)
		draw_line(center - Vector2(half, half), center + Vector2(half, half), X_COLOR, stroke, true)
		draw_line(center - Vector2(half, -half), center + Vector2(half, -half), X_COLOR, stroke, true)
	elif player == GameSession.Player.TWO:
		draw_arc(shadow, half, 0, TAU, 48, BattleUI.SKY_LIGHT, stroke * 1.16, true)
		draw_arc(center, half, 0.0, TAU, 48, O_COLOR, stroke, true)
		draw_arc(center, half, 3.6, 4.82, 14, Color("#63b5dc"), maxf(2.0, stroke * 0.27), true)
