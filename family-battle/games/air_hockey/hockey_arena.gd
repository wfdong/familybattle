class_name HockeyArena
extends Control

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player
const ICE := Color("#effbff")
const MARKING := Color("#96bdca")
const STEEL := Color("#48627a")
const CORAL_INK := Color("#a44235")
const BLUE_INK := Color("#236d9c")

var physics: AirHockeyPhysics
var controls: HockeyInput
var _surface := BattleUI.box(ICE, 0)
var _enclosure := BattleUI.box(Color("#cfe4ee"), 30, BattleUI.NAVY, 3)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 340
	resized.connect(queue_redraw)


func rink_transform() -> Transform2D:
	var extent := C.SIZE + Vector2(20, (C.GOAL_DEPTH + 8.0) * 2.0)
	var factor := maxf(0.001, minf(size.x / extent.x, size.y / extent.y))
	var origin := (size - C.SIZE * factor) * 0.5
	return Transform2D(0.0, Vector2(factor, factor), 0.0, origin)


func _draw() -> void:
	if physics == null:
		return
	var transform := rink_transform()
	draw_set_transform_matrix(transform)
	draw_style_box(_enclosure, Rect2(Vector2(-8, -C.GOAL_DEPTH - 6), C.SIZE + Vector2(16, 2 * C.GOAL_DEPTH + 12)))
	draw_style_box(_surface, Rect2(Vector2.ZERO, C.SIZE))
	_draw_goal(0, 0.0, -1.0, BattleUI.SKY, BLUE_INK)
	_draw_goal(1, C.SIZE.y, 1.0, BattleUI.CORAL, CORAL_INK)
	_draw_markings()
	_draw_rails()
	_draw_paddle(physics.one, Player.ONE, BattleUI.CORAL, CORAL_INK)
	_draw_paddle(physics.two, Player.TWO, BattleUI.SKY, BLUE_INK)
	draw_circle(physics.puck, C.PUCK_RADIUS, BattleUI.NAVY, true, -1.0, true)
	draw_circle(physics.puck, C.PUCK_RADIUS - 4, Color("#344662"), true, -1, true)
	draw_arc(physics.puck, C.PUCK_RADIUS - 5, PI + 0.18, TAU - 0.36, 32, Color("#91b4d6"), 3, true)
	draw_circle(physics.puck, 5, BattleUI.PAPER, true, -1.0, true)


func _draw_markings() -> void:
	draw_line(Vector2(0, C.CENTER.y), Vector2(C.SIZE.x, C.CENTER.y), MARKING, 3.0, true)
	draw_circle(C.CENTER, 102, Color("#daeff7"), true, -1.0, true)
	draw_arc(C.CENTER, 104.0, 0, TAU, 64, MARKING, 3.0, true)
	draw_circle(C.CENTER, 6.0, MARKING, true, -1.0, true)
	for spot: Vector2 in [C.ONE_START, C.TWO_START]:
		draw_arc(spot, 76.0, 0, TAU, 48, MARKING, 2.5, true)


func _draw_goal(goal_end: int, y: float, side: float, fill: Color, ink: Color) -> void:
	var left := physics.geometry.mouth_left(goal_end)
	var right := physics.geometry.mouth_right(goal_end)
	var end := y + side * C.GOAL_DEPTH
	draw_rect(Rect2(Vector2(left, minf(y, end)), Vector2(right - left, C.GOAL_DEPTH)), fill)
	for x in range(ceili(left + 12), floori(right), 16):
		draw_line(Vector2(x, y), Vector2(x, end), Color(ink, 0.34), 1.5, true)
	draw_line(Vector2(left, end), Vector2(right, end), ink, 4.0, true)
	for x in [left, right]:
		draw_line(Vector2(x, y), Vector2(x, end), ink, 4.0, true)
	draw_dashed_line(Vector2(left, y), Vector2(right, y), ink, 3.0, 11.0, true, true)


func _draw_rails() -> void:
	draw_line(Vector2.ZERO, Vector2(0, C.SIZE.y), STEEL, 5.0, true)
	draw_line(Vector2(C.SIZE.x, 0), C.SIZE, STEEL, 5.0, true)
	for end in 2:
		var y := 0.0 if end == 0 else C.SIZE.y
		draw_line(Vector2(0, y), Vector2(physics.geometry.goal_left(end), y), STEEL, 5.0, true)
		draw_line(Vector2(physics.geometry.goal_right(end), y), Vector2(C.SIZE.x, y), STEEL, 5.0, true)
	for post: Vector2 in physics.geometry.posts():
		draw_circle(post, C.POST_RADIUS, BattleUI.NAVY, true, -1.0, true)


func _draw_paddle(point: Vector2, player: GameSession.Player, fill: Color, ink: Color) -> void:
	var radius := physics.geometry.paddle_radius(player)
	if controls.controlled(player):
		draw_circle(point, radius + 8.0, Color(ink, 0.45), false, 4.0, true)
	draw_circle(point, radius, BattleUI.NAVY, true, -1.0, true)
	draw_circle(point, radius - 4.0, fill.darkened(0.13), true, -1.0, true)
	draw_circle(point - Vector2(0, 3), radius - 8.0, fill, true, -1.0, true)
	draw_arc(point, radius - 10, 3.5, 5.45, 24, fill.lightened(0.65), 4.0, true)
	draw_circle(point, radius * 0.55, ink, false, 3.0, true)
	draw_circle(point, 7, BattleUI.PAPER, true, -1.0, true)
	if player == Player.TWO:
		draw_circle(point - Vector2(17, 0), 4, BattleUI.PAPER, true, -1.0, true)
		draw_circle(point + Vector2(17, 0), 4, BattleUI.PAPER, true, -1.0, true)
