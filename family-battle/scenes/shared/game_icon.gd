class_name GameIcon
extends Control

var symbol: StringName

const MARK_SIZE := 100.0
const TROPHY := preload("res://assets/illustrations/championship.svg")


static func game_tint(game_id: StringName) -> Color:
	match game_id:
		&"tap_battle": return Color("#ffe1d6")
		&"air_hockey": return Color("#d9edff")
		&"tic_tac_toe": return Color("#efe3fb")
		&"reaction_battle": return Color("#ffedc5")
		&"sumo_battle": return Color("#e4f2d9")
		&"fishing_battle": return Color("#d8f1ec")
	return BattleUI.PAPER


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
		&"lock":
			_draw_lock()
		&"trophy":
			draw_texture_rect(TROPHY, Rect2(0, 0, MARK_SIZE, MARK_SIZE), false)
		&"local":
			_draw_people(false)
		&"family":
			_draw_people(true)
		&"easy", &"normal", &"hard":
			_draw_difficulty()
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
	draw_arc(Vector2(44, 45), 29, PI * 0.93, PI * 1.79, 24, Color("#d16b65"), 4, true)
	_disc(Vector2(34, 52), 22, BattleUI.CORAL)
	_disc(Vector2(69, 63), 20, BattleUI.SKY)
	draw_circle(Vector2(34, 52), 7, Color("#fff1e3"), true, -1, true)
	_line(Vector2(64, 63), Vector2(74, 63))
	_line(Vector2(69, 58), Vector2(69, 68))
	_line(Vector2(73, 21), Vector2(69, 33))
	_line(Vector2(87, 29), Vector2(81, 39))


func _draw_hockey() -> void:
	draw_style_box(BattleUI.surface(Color("#fffafa"), BattleUI.NAVY, 14, 3), Rect2(15, 14, 70, 72))
	draw_line(Vector2(17, 50), Vector2(83, 50), Color("#bdcbe9"), 4, true)
	draw_arc(Vector2(50, 50), 13, 0, TAU, 24, Color("#bdcbe9"), 2, true)
	_disc(Vector2(62, 35), 12, BattleUI.SKY)
	_disc(Vector2(35, 66), 13, BattleUI.CORAL)
	draw_circle(Vector2(57, 56), 5, BattleUI.NAVY, true, -1.0, true)


func _draw_grid() -> void:
	draw_style_box(BattleUI.surface(Color("#fdf7ff"), BattleUI.NAVY, 14, 4), Rect2(14, 14, 72, 72))
	for offset in [39, 61]:
		draw_line(Vector2(offset, 21), Vector2(offset, 79), BattleUI.LAVENDER, 3, true)
		draw_line(Vector2(21, offset), Vector2(79, offset), BattleUI.LAVENDER, 3, true)
	for point in [Vector2(28, 28), Vector2(50, 50), Vector2(72, 72)]:
		draw_line(point - Vector2(5, 5), point + Vector2(5, 5), Color("#af4d51"), 4, true)
		draw_line(point - Vector2(5, -5), point + Vector2(5, -5), Color("#af4d51"), 4, true)
	for point in [Vector2(72, 28), Vector2(28, 72)]:
		draw_arc(point, 6, 0, TAU, 20, Color("#376598"), 4, true)


func _draw_reaction() -> void:
	_disc(Vector2(51, 51), 33, Color("#ffdd87"))
	var points := PackedVector2Array([Vector2(57, 19), Vector2(36, 52), Vector2(50, 52),
		Vector2(44, 76), Vector2(67, 43), Vector2(53, 43)])
	draw_colored_polygon(points, Color("#fff6d4"))
	points.append(points[0])
	draw_polyline(points, BattleUI.NAVY, 3.5, true)
	_line(Vector2(16, 23), Vector2(22, 28))
	_line(Vector2(78, 20), Vector2(73, 26))


func _draw_sumo() -> void:
	draw_circle(Vector2(50, 56), 34, Color("#b6cb9b"), true, -1, true)
	draw_circle(Vector2(50, 48), 34, Color("#fcf4da"), true, -1, true)
	draw_arc(Vector2(50, 48), 34, 0, TAU, 40, BattleUI.NAVY, 4, true)
	draw_arc(Vector2(50, 48), 28, 0, TAU, 34, Color("#bbab83"), 2, true)
	_disc(Vector2(37, 51), 13, BattleUI.CORAL)
	_disc(Vector2(64, 44), 13, BattleUI.SKY)
	draw_line(Vector2(48, 26), Vector2(54, 31), Color("#d68b54"), 4, true)


func _draw_fish() -> void:
	_disc(Vector2(48, 54), 32, Color("#a7e0d6"))
	var tail := PackedVector2Array([Vector2(59, 49), Vector2(78, 38), Vector2(78, 64), Vector2(59, 54)])
	draw_colored_polygon(tail, BattleUI.SKY)
	tail.append(tail[0])
	draw_polyline(tail, BattleUI.NAVY, 3.5, true)
	_disc(Vector2(43, 53), 20, Color("#8fcaff"))
	draw_circle(Vector2(34, 50), 3, BattleUI.NAVY, true, -1, true)
	draw_arc(Vector2(44, 62), 8, 3.9, 4.9, 12, Color("#fff3df"), 2.5, true)
	_line(Vector2(58, 16), Vector2(58, 31))
	draw_arc(Vector2(52, 31), 6, 0, PI, 12, BattleUI.NAVY, 3, true)


func _disc(center: Vector2, radius: float, fill: Color) -> void:
	draw_circle(center + Vector2(0, 4), radius, Color("#29364e27"), true, -1, true)
	draw_circle(center, radius, BattleUI.NAVY, true, -1, true)
	draw_circle(center, radius - 3, fill, true, -1, true)
	draw_arc(center, radius - 6, 3.42, 4.65, 14, fill.lightened(0.64), 3, true)


func _draw_people(family: bool) -> void:
	_disc(Vector2(35, 56), 22, BattleUI.CORAL)
	_disc(Vector2(66, 57), 20, BattleUI.SKY)
	for x in [30, 42, 61, 73]:
		draw_circle(Vector2(x, 55), 2.4, BattleUI.NAVY, true, -1, true)
	if family:
		_line(Vector2(50, 15), Vector2(50, 32))
		_line(Vector2(42, 23), Vector2(58, 23))


func _draw_difficulty() -> void:
	var level := [&"easy", &"normal", &"hard"].find(symbol)
	for index in 3:
		var height := 21 + 12 * index
		var fill := BattleUI.AQUA if index <= level else Color("#e0d7db")
		draw_style_box(BattleUI.box(fill, 7, BattleUI.NAVY, 2), Rect2(20 + 21 * index, 74 - height, 17, height))


func _line(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, BattleUI.NAVY, 4.0, true)

func _draw_computer() -> void:
	draw_line(Vector2(50, 29), Vector2(50, 17), BattleUI.NAVY, 5.0, true)
	draw_circle(Vector2(50, 15), 6, BattleUI.CORAL, true, -1, true)
	draw_style_box(BattleUI.box(BattleUI.SKY_LIGHT, 15, BattleUI.NAVY, 4), Rect2(15, 28, 70, 52))
	for eye in [36, 64]:
		draw_circle(Vector2(eye, 48), 5, BattleUI.NAVY, true, -1, true)
	draw_arc(Vector2(50, 57), 11, 0.18, PI - 0.18, 20, BattleUI.NAVY, 4.0, true)


func _draw_lock() -> void:
	draw_arc(Vector2(50, 44), 22, PI, TAU, 24, BattleUI.NAVY, 8, true)
	draw_style_box(BattleUI.surface(BattleUI.GOLD_LIGHT, BattleUI.NAVY, 11, 3), Rect2(20, 42, 60, 45))
	draw_circle(Vector2(50, 62), 6, BattleUI.NAVY, true, -1, true)
	draw_line(Vector2(50, 66), Vector2(50, 74), BattleUI.NAVY, 4, true)
