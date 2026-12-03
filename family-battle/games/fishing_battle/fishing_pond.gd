class_name FishingPond
extends Control

const C := preload("res://games/fishing_battle/fishing_config.gd")
const State := FishingPlayer.State
const Outcome := FishingPlayer.Outcome
const WATER := Color("#bce8e7")
const INK := Color("#246779")

var player: FishingPlayer
var animation := 0.0
var _pond := BattleUI.box(WATER, 25)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 188
	resized.connect(queue_redraw)
	set_process(false)


func _process(delta: float) -> void:
	animation = fmod(animation + delta, 1000.0)
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	draw_style_box(_pond, Rect2(Vector2.ZERO, size))
	var center := Vector2(size.x * 0.53, size.y * 0.48)
	for index in 4:
		var start := Vector2(size.x * (0.12 + index * 0.22), size.y * (0.25 + 0.13 * (index % 3)))
		draw_line(start, start + Vector2(size.x * 0.09, 0), Color("#82cbd2"), 3, true)

	var bobber := center + Vector2(0, sin(animation * 4) * 5)
	if player.state == State.BITE:
		bobber.y += sin(animation * 23) * 9
		var pulse := fmod(animation * 3.0, 1.0) * 20
		draw_arc(bobber, 27 + pulse, 0, TAU, 40, INK, 4, true)
		draw_circle(bobber + Vector2(0, -38), 14, BattleUI.GOLD, true, -1, true)
		draw_line(bobber + Vector2(0, -45), bobber + Vector2(0, -38), BattleUI.NAVY, 3, true)
		draw_circle(bobber + Vector2(0, -33), 2, BattleUI.NAVY, true, -1, true)

	var handle := Vector2(size.x * 0.10, size.y * 0.84)
	var tip := Vector2(size.x * 0.27, size.y * 0.22)
	draw_line(handle, tip, Color("#8c583c"), 9, true)
	draw_line(tip, tip.lerp(bobber, 0.54) + Vector2(0, -17), INK, 2, true)
	draw_line(tip.lerp(bobber, 0.54) + Vector2(0, -17), bobber, INK, 2, true)
	draw_circle(bobber, 13, BattleUI.NAVY, true, -1, true)
	draw_circle(bobber, 10, BattleUI.CORAL, true, -1, true)
	draw_line(bobber + Vector2(-8, -1), bobber + Vector2(8, -1), BattleUI.PAPER, 4, true)

	var fish_position := Vector2(size.x * 0.71 + sin(animation * 2) * size.x * 0.08, size.y * 0.72)
	var fish_kind := -1
	if player.state == State.FEEDBACK and player.outcome == Outcome.CAUGHT:
		fish_position.y = size.y * 0.45 - sin(animation * 9.0) * 14.0
		fish_kind = player.fish
		var shine := fish_position + Vector2(32, -24)
		draw_line(shine - Vector2(9, 0), shine + Vector2(9, 0), BattleUI.PAPER, 4, true)
		draw_line(shine - Vector2(0, 9), shine + Vector2(0, 9), BattleUI.PAPER, 4, true)
	_fish(fish_position, fish_kind)
	draw_arc(center + Vector2(0, 19), 24, 0.2, PI - 0.2, 22, Color("#5caab2"), 2.5, true)


func _fish(point: Vector2, kind: int) -> void:
	var fill: Color = C.COLORS[kind] if kind >= 0 else Color("#5caab2")
	draw_colored_polygon(PackedVector2Array([
		point + Vector2(13, 0), point + Vector2(34, -15), point + Vector2(34, 15),
	]), INK)
	if kind == 2:
		draw_colored_polygon(PackedVector2Array([
			point + Vector2(-17, -12), point + Vector2(-4, -35), point + Vector2(17, -11),
		]), INK)
	draw_circle(point, 24, INK, true, -1, true)
	draw_circle(point, 21, fill, true, -1, true)
	match kind:
		0:
			draw_line(point + Vector2(22, 0), point + Vector2(31, -8), fill, 4, true)
			draw_line(point + Vector2(22, 0), point + Vector2(31, 8), fill, 4, true)
		1:
			draw_line(point + Vector2(-13, 6), point + Vector2(15, 6), BattleUI.PAPER, 4, true)
		3:
			for spot: Vector2 in [Vector2(-3, -10), Vector2(11, -6), Vector2(14, 7), Vector2(-3, 11)]:
				draw_circle(point + spot, 2.8, INK, true, -1, true)
		4:
			draw_colored_polygon(PackedVector2Array([
				point + Vector2(0, -25), point + Vector2(7, -35),
				point + Vector2(14, -24), point + Vector2(7, -15),
			]), BattleUI.GOLD)
	draw_arc(point + Vector2(7, 1), 9, PI * 0.55, PI * 1.42, 22, INK, 2, true)
	draw_circle(point + Vector2(-9, -4), 3.4, BattleUI.NAVY, true, -1, true)
