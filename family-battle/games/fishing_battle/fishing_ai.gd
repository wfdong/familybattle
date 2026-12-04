class_name FishingAI
extends RefCounted
## Observes the visible state and match time. The fish, delay and bite expiry stay in the rules.

const State := FishingPlayer.State
const CAST := [Vector2i(700_000, 1_500_000), Vector2i(300_000, 800_000), Vector2i(100_000, 400_000)]
const REEL := [Vector2i(800_000, 1_500_000), Vector2i(400_000, 850_000), Vector2i(180_000, 450_000)]
const EARLY := [0.15, 0.07, 0.02]
const MISS := [0.10, 0.04, 0.01]
const EARLY_DELAY := Vector2i(240_000, 700_000)

var schedule: AiSchedule
var _level: int
var _seen := -1


func _init(level: int, seed_value: Variant = null) -> void:
	_level = level
	schedule = AiSchedule.new(seed_value)


func action_due(visible_state: FishingPlayer.State, elapsed: int) -> bool:
	observe(visible_state, elapsed)
	return schedule.take(elapsed) != AiSchedule.NONE


func observe(visible_state: FishingPlayer.State, elapsed: int) -> void:
	if visible_state == _seen:
		return
	_seen = visible_state
	schedule.clear()
	match visible_state:
		State.READY_TO_CAST:
			schedule.arm(elapsed, CAST[_level])
		State.WAITING:
			if schedule.rng.randf() < EARLY[_level]:
				schedule.arm(elapsed, EARLY_DELAY)
		State.BITE:
			if schedule.rng.randf() >= MISS[_level]:
				schedule.arm(elapsed, REEL[_level])
