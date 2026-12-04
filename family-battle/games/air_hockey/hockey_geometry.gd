class_name HockeyGeometry
extends RefCounted
## Local geometry for one match, shared by the solver, input and drawing.
## End indices are 0 for the top (Player 2) and 1 for the bottom (Player 1).

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player

var _radii := Vector2(C.PADDLE_RADIUS, C.PADDLE_RADIUS)
var _grabs := Vector2(C.GRAB_RADIUS, C.GRAB_RADIUS)
var _left := Vector2(C.GOAL_LEFT, C.GOAL_LEFT)
var _posts: PackedVector2Array


func _init(family: FamilyModeConfig = null) -> void:
	if family != null:
		var slot := family.assisted_player - 1
		var end := 1 - slot
		var scale: float = FamilyModeConfig.HOCKEY_PADDLE[family.level] / 100.0
		_radii[slot] *= scale
		_grabs[slot] *= scale
		# Scale the visible opening between the inner post faces.
		var half_opening := C.CENTER.x - C.GOAL_LEFT - C.POST_RADIUS
		_left[end] = C.CENTER.x - C.POST_RADIUS - half_opening * FamilyModeConfig.HOCKEY_GOAL[family.level] / 100.0
	_posts = PackedVector2Array([
		Vector2(goal_left(0), 0), Vector2(goal_right(0), 0),
		Vector2(goal_left(1), C.SIZE.y), Vector2(goal_right(1), C.SIZE.y),
	])


func paddle_radius(player: GameSession.Player) -> float:
	return _radii[0 if player == Player.ONE else 1]


func grab_radius(player: GameSession.Player) -> float:
	return _grabs[0 if player == Player.ONE else 1]


func clamp_paddle(player: GameSession.Player, point: Vector2) -> Vector2:
	return C.clamp_paddle(player, point, paddle_radius(player))


func goal_left(end: int) -> float:
	return _left[end]


func goal_right(end: int) -> float:
	return C.GOAL_RIGHT if _left[end] == C.GOAL_LEFT else C.SIZE.x - _left[end]


func mouth_left(end: int) -> float:
	return goal_left(end) + C.POST_RADIUS


func mouth_right(end: int) -> float:
	return goal_right(end) - C.POST_RADIUS


func throat_left(end: int) -> float:
	return mouth_left(end) + C.PUCK_RADIUS


func throat_right(end: int) -> float:
	return mouth_right(end) - C.PUCK_RADIUS


func goal_clear(end: int, x: float, tolerance := 0.0) -> bool:
	return x >= throat_left(end) - tolerance and x <= throat_right(end) + tolerance


func posts() -> PackedVector2Array:
	return _posts
