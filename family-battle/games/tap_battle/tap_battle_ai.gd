class_name TapBattleAI
extends RefCounted

const INTERVALS := [Vector2i(335_000, 490_000), Vector2i(170_000, 245_000), Vector2i(112_000, 142_000)]

var schedule: AiSchedule
var _interval: Vector2i


func _init(level: int, seed_value: Variant = null) -> void:
	schedule = AiSchedule.new(seed_value)
	_interval = INTERVALS[level]
	schedule.arm(0, _interval)


func tap_due(elapsed: int) -> bool:
	var planned := schedule.take(elapsed)
	if planned == AiSchedule.NONE:
		return false
	schedule.arm(planned, _interval)
	if schedule.deadline <= elapsed:
		# Discard backlog after a stall. Emit at most one tap this update.
		schedule.arm(elapsed, _interval)
	return true


func discard_overdue(elapsed: int) -> void:
	if schedule.take(elapsed) != AiSchedule.NONE:
		schedule.arm(elapsed, _interval)
