class_name GameIcon
extends Control

var symbol: StringName

const MARK_SIZE := 100.0


func _init(game_id: StringName, display_size: float = 76.0) -> void:
	symbol = game_id
	custom_minimum_size = Vector2.ONE * display_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var scale_factor := minf(size.x, size.y) / MARK_SIZE
	draw_set_transform((size - Vector2.ONE * MARK_SIZE * scale_factor) * 0.5,
		0.0, Vector2.ONE * scale_factor)
	match symbol:
		&"trophy":
			_draw_trophy()
		&"computer":
			_draw_computer()
		&"tap_battle":
			_draw_tap()
		&"air_hockey":
			_draw_hockey()
		&"tic_tac_toe":
			_draw_grid()
		&"reaction_battle":
			_draw_reaction()
		&"sumo_battle":
			_draw_sumo()
		&"fishing_battle":
			_draw_fish()


func _draw_tap() -> void:
	draw_circle(Vector2(41, 52), 26, BattleUI.NAVY, true, -1.0, true)
	draw_circle(Vector2(41, 52), 22, BattleUI.CORAL, true, -1.0, true)
	draw_circle(Vector2(66, 64), 23, BattleUI.NAVY, true, -1.0, true)
	draw_circle(Vector2(66, 64), 19, BattleUI.SKY, true, -1.0, true)
	draw_circle(Vector2(37, 51), 4, BattleUI.NAVY, true, -1.0, true)
	_line(Vector2(59, 64), Vector2(73, 64))
	_line(Vector2(66, 57), Vector2(66, 71))
	_line(Vector2(69, 18), Vector2(69, 32))
	_line(Vector2(62, 25), Vector2(76, 25))


func _draw_hockey() -> void:
	draw_arc(Vector2(50, 50), 31, 0, TAU, 40, BattleUI.NAVY, 4.0, true)
	_line(Vector2(22, 61), Vector2(78, 39))
	draw_circle(Vector2(40, 39), 10, BattleUI.SKY, true, -1.0, true)
	draw_circle(Vector2(60, 62), 10, BattleUI.CORAL, true, -1.0, true)


func _draw_grid() -> void:
	for offset in [39, 61]:
		_line(Vector2(offset, 20), Vector2(offset, 80))
		_line(Vector2(20, offset), Vector2(80, offset))
	draw_arc(Vector2(28, 28), 5, 0, TAU, 20, BattleUI.NAVY, 3.0, true)
	_line(Vector2(45, 45), Vector2(55, 55))
	_line(Vector2(45, 55), Vector2(55, 45))
	draw_arc(Vector2(72, 72), 5, 0, TAU, 20, BattleUI.NAVY, 3.0, true)


func _draw_reaction() -> void:
	var points := PackedVector2Array([
		Vector2(55, 14), Vector2(28, 55), Vector2(48, 55),
		Vector2(40, 86), Vector2(74, 44), Vector2(53, 44),
	])
	draw_colored_polygon(points, BattleUI.GOLD)
	points.append(points[0])
	draw_polyline(points, BattleUI.NAVY, 4.0, true)


func _draw_sumo() -> void:
	draw_arc(Vector2(50, 52), 34, 0, TAU, 40, BattleUI.NAVY, 4.0, true)
	draw_circle(Vector2(39, 52), 13, BattleUI.CORAL, true, -1.0, true)
	draw_circle(Vector2(62, 52), 13, BattleUI.SKY, true, -1.0, true)
	_line(Vector2(49, 42), Vector2(49, 61))


func _draw_fish() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(57, 50), Vector2(80, 34), Vector2(80, 66),
	]), BattleUI.NAVY)
	draw_circle(Vector2(41, 50), 22, BattleUI.NAVY, true, -1.0, true)
	draw_circle(Vector2(41, 50), 18, BattleUI.SKY, true, -1.0, true)
	draw_circle(Vector2(34, 48), 3, BattleUI.NAVY, true, -1.0, true)
	draw_arc(Vector2(54, 26), 6, 0, TAU, 16, BattleUI.NAVY, 3.0, true)


func _line(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, BattleUI.NAVY, 4.0, true)

func _draw_computer() -> void:
	draw_line(Vector2(50, 29), Vector2(50, 17), BattleUI.NAVY, 5.0, true)
	draw_circle(Vector2(50, 15), 6, BattleUI.CORAL, true, -1, true)
	draw_style_box(BattleUI.box(BattleUI.SKY_LIGHT, 15, BattleUI.NAVY, 4), Rect2(15, 28, 70, 52))
	for eye in [36, 64]:
		draw_circle(Vector2(eye, 48), 5, BattleUI.NAVY, true, -1, true)
	draw_arc(Vector2(50, 57), 11, 0.18, PI - 0.18, 20, BattleUI.NAVY, 4.0, true)


func _draw_trophy() -> void:
	draw_arc(Vector2(25, 35), 15, TAU * 0.25, TAU * 0.77, 22, BattleUI.NAVY, 5.0, true)
	draw_arc(Vector2(75, 35), 15, -TAU * 0.27, TAU * 0.25, 22, BattleUI.NAVY, 5.0, true)
	var cup := PackedVector2Array([Vector2(22, 14), Vector2(78, 14), Vector2(73, 46),
		Vector2(66, 60), Vector2(53, 66), Vector2(53, 79), Vector2(68, 79), Vector2(72, 87),
		Vector2(28, 87), Vector2(32, 79), Vector2(47, 79), Vector2(47, 66), Vector2(34, 60),
		Vector2(27, 46)])
	draw_colored_polygon(cup, BattleUI.GOLD)
	cup.append(cup[0])
	draw_polyline(cup, BattleUI.NAVY, 4.0, true)
	draw_circle(Vector2(50, 39), 8, BattleUI.CREAM, true, -1.0, true)
