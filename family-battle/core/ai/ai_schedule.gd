class_name AiSchedule
extends RefCounted
## A one-shot deadline on the clock supplied by the game. Owns an independent RNG.

const NONE := -1
var rng: RandomNumberGenerator
var deadline := NONE


func _init(seed_value: Variant = null) -> void:
	rng = make_rng(seed_value)


static func make_rng(seed_value: Variant = null) -> RandomNumberGenerator:
	var source := RandomNumberGenerator.new()
	if seed_value == null:
		source.randomize()
	else:
		source.seed = int(seed_value)
	return source


func arm(now: int, interval: Vector2i) -> void:
	deadline = now + rng.randi_range(interval.x, interval.y)


func take(now: int) -> int:
	if deadline == NONE or now < deadline:
		return NONE
	var due := deadline
	clear()
	return due


func clear() -> void:
	deadline = NONE
