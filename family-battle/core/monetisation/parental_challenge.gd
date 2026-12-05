class_name ParentalChallenge
extends RefCounted

var left: int
var right: int
var _attempts := 0


func _init(random: RandomNumberGenerator) -> void:
	left = random.randi_range(12, 39)
	right = random.randi_range(17, 48)


func check(answer: String) -> bool:
	if spent():
		return false
	_attempts += 1
	var value := answer.strip_edges()
	return value.length() <= 3 and value.is_valid_int() and int(value) == left + right


func spent() -> bool:
	return _attempts >= 3
