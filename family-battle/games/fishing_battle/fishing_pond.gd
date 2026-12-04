class_name FishingPond
extends Control

const C := preload("res://games/fishing_battle/fishing_config.gd")
const State := FishingPlayer.State
const Outcome := FishingPlayer.Outcome
const WATER := Color("#c7efea")
const INK := Color("#246779")

var player: FishingPlayer
var animation := 0.0
var score_label: Label
var _pond := BattleUI.box(WATER, 25)
var _fx: GameplayFX
var _last_state := State.READY_TO_CAST
var _cast_age := 1.0


func _ready() -> void:
	_fx = GameplayFX.attach(self, score_label)


func present(fisher: FishingPlayer, live: bool) -> void:
	if not live:
		_fx.clear()
		_cast_age = 1.0
	if player != fisher:
		player = fisher
		_last_state = State.READY_TO_CAST
	if fisher.state != _last_state and live:
		match fisher.state:
			State.WAITING:
				_cast_age = 0.0
				_fx.burst(size * Vector2(0.53, 0.49), BattleUI.PAPER, 32.0, false)
			State.FEEDBACK:
				if fisher.outcome == Outcome.CAUGHT:
					_fx.burst(size * Vector2(0.71, 0.44), BattleUI.GOLD, 58.0)
				elif fisher.outcome == Outcome.ESCAPED:
					_fx.burst(size * Vector2(0.53, 0.49), INK, 27.0, false)
	_last_state = fisher.state
	set_process(live and not BattleUI.reduced_motion())
	queue_redraw()


func visible_fish_kind() -> int:
	return player.fish if player != null and player.state == State.FEEDBACK and player.outcome == Outcome.CAUGHT else -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 188
	resized.connect(queue_redraw)
	set_process(false)


func _process(delta: float) -> void:
	animation = fmod(animation + delta, 1000.0)
	_cast_age = minf(_cast_age + delta, 1.0)
	queue_redraw()


func _draw() -> void:
	if player == null:
		return
	draw_style_box(_pond, Rect2(Vector2.ZERO, size))
	var center := size * Vector2(0.53, 0.48)
	for index in 3:
		var shore := Vector2(size.x * (0.12 + index * 0.36), size.y * 0.88)
		draw_arc(shore, 14.0 + index * 3, 3.2, 5.8, 15, Color("#77bdb1"), 3, true)
		draw_circle(shore + Vector2(17, 2), 4, Color("#8cc8bd"), true, -1, true)
	for index in 4:
		var start := Vector2(size.x * (0.12 + index * 0.22), size.y * (0.25 + 0.13 * (index % 3)))
		draw_line(start, start + Vector2(size.x * 0.09, 0), Color("#82cbd2"), 3, true)

	var bobber := center + Vector2(0, sin(animation * 4) * 5)
	if player.state == State.WAITING and _cast_age < 0.21 and not BattleUI.reduced_motion():
		var flight := clampf(_cast_age / 0.21, 0, 1)
		bobber = (size * Vector2(0.28, 0.27)).lerp(bobber, flight)
		bobber.y -= sin(flight * PI) * 27.0
	if player.state == State.BITE:
		bobber.y += sin(animation * 23) * 9
		var pulse := fmod(animation * 3.0, 1.0) * 20
		draw_arc(bobber, 27 + pulse, 0, TAU, 40, INK, 4, true)
		draw_arc(bobber, 36, 0, TAU, 40, BattleUI.PAPER, 3, true)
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
	var fish_kind := visible_fish_kind()
	if fish_kind >= 0:
		fish_position.y = size.y * 0.45 - sin(animation * 9.0) * 14.0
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
	var body_radius := 19.0 if kind == 1 else (25.0 if kind == 3 else 22.0)
	draw_circle(point, body_radius + 3, INK, true, -1, true)
	draw_circle(point, body_radius, fill, true, -1, true)
	draw_arc(point, body_radius - 5, 3.45, 5.18, 16, fill.lightened(0.66), 3, true)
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
