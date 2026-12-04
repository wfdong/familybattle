class_name ReactionBattleAI
extends RefCounted

const DELAYS := [Vector2i(700_000, 1_300_000), Vector2i(350_000, 650_000), Vector2i(180_000, 320_000)]

var schedule: AiSchedule
var _delay: Vector2i


func _init(level: int, seed_value: Variant = null) -> void:
	schedule = AiSchedule.new(seed_value)
	_delay = DELAYS[level]


func see_green(issued_at: int) -> void:
	schedule.arm(issued_at, _delay)


func take_response(now: int) -> int:
	return schedule.take(now)


func clear() -> void:
	schedule.clear()
