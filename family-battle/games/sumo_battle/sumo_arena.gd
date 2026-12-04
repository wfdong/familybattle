class_name SumoArena
extends Control

const C := preload("res://games/sumo_battle/sumo_config.gd")
const SAND := Color("#f2d293")
const SAND_EDGE := Color("#8d633e")
const SHRINK_EDGE := Color("#a04b3d")

var rules: SumoRules
var physics: SumoPhysics


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 380
	resized.connect(queue_redraw)


func arena_scale() -> float:
	return minf(size.x, size.y) / (2.0 * (C.ARENA_RADIUS + 36.0))


func _draw() -> void:
	if rules == null or physics == null:
		return
	var factor := arena_scale()
	draw_set_transform(size * 0.5, 0, Vector2(factor, factor))
	var radius := C.radius_at(rules.active_ticks)
	draw_circle(Vector2.ZERO, C.ARENA_RADIUS + 9, Color("#e6dfd0"), true, -1, true)
	draw_circle(Vector2.ZERO, radius, SAND, true, -1, true)
	var edge := SHRINK_EDGE if rules.active_ticks >= C.SHRINK_START else SAND_EDGE
	draw_arc(Vector2.ZERO, radius, 0, TAU, 96, edge, 7.0, true)
	for index in 12:
		var point := Vector2.from_angle(index * TAU / 12.0) * (radius - 30.0)
		draw_circle(point, 2.5, Color("#c3905c"), true, -1, true)
	draw_arc(Vector2.ZERO, radius - 16, 0, TAU, 100, Color("#f9e1ab"), 3.0, true)
	draw_circle(Vector2.ZERO, 8, Color("#c59d61"), true, -1, true)
	for x in [-1, 1]:
		draw_line(Vector2(x * 26, -23), Vector2(x * 26, 23), Color("#c59d61"), 4, true)
	_fighter(physics.two, BattleUI.SKY, true)
	_fighter(physics.one, BattleUI.CORAL, false)


func _fighter(center: Vector2, accent: Color, top: bool) -> void:
	draw_circle(center + Vector2(0, 7), C.BODY_RADIUS, Color(0.18, 0.14, 0.22, 0.15), true, -1, true)
	draw_circle(center, C.BODY_RADIUS, BattleUI.NAVY, true, -1, true)
	draw_circle(center, C.BODY_RADIUS - 4, accent.darkened(0.22), true, -1, true)
	draw_circle(center - Vector2(0, 3), C.BODY_RADIUS - 7, accent, true, -1, true)
	draw_arc(center, C.BODY_RADIUS - 14, PI + 0.45, TAU - 0.45, 42, Color("#fff3d9"), 4, true)
	for x in [-12, 12]:
		draw_circle(center + Vector2(x, -7), 5, BattleUI.NAVY, true, -1, true)
		draw_circle(center + Vector2(x - 1, -9), 1.6, BattleUI.PAPER, true, -1, true)
	for cheek in [-25, 25]:
		draw_circle(center + Vector2(cheek, 5), 5, accent.lightened(0.49), true, -1, true)
	draw_arc(center + Vector2(0, 4), 9, 0.15, PI - 0.15, 22, BattleUI.NAVY, 3.5, true)
	draw_line(center + Vector2(-34, 22), center + Vector2(34, 22), BattleUI.NAVY, 9, true)
	if top:
		draw_circle(center + Vector2(-8, 22), 4, BattleUI.PAPER, true, -1, true)
		draw_circle(center + Vector2(8, 22), 4, BattleUI.PAPER, true, -1, true)
	else:
		draw_circle(center + Vector2(0, 22), 5, BattleUI.PAPER, true, -1, true)
