class_name AirHockeyPhysics
extends RefCounted

enum Hit { NONE, WALL, ONE_PADDLE, TWO_PADDLE, TOP_GOAL, BOTTOM_GOAL, INVALID_GOAL_EXIT }
enum Recovery { NONE, SLOW, TRAPPED, INVALID }

const C := preload("res://games/air_hockey/air_hockey_config.gd")
const Player := GameSession.Player
const TIME_EPSILON := 0.0000001
const SPEED_EPSILON := 0.001

var geometry: HockeyGeometry:
	get:
		return _geometry

var _geometry: HockeyGeometry
var puck := C.CENTER
var velocity := Vector2.ZERO
var one := C.ONE_START
var two := C.TWO_START

# Outcomes are published for the current fixed step only.
var goal := Player.NONE
var recovery := Recovery.NONE
var wall_hit := false
var paddle_hit := false

var _slow_time := 0.0
var _trap_time := 0.0
var _impact := Hit.NONE
var _impact_time := 0.0
var _normal := Vector2.ZERO


func _init(rink: HockeyGeometry = null) -> void:
	_geometry = rink if rink != null else HockeyGeometry.new()


func reset() -> void:
	puck = C.CENTER
	velocity = Vector2.ZERO
	one = C.ONE_START
	two = C.TWO_START
	_slow_time = 0.0
	_trap_time = 0.0
	_clear_step()


func step(one_target: Vector2, two_target: Vector2) -> void:
	_clear_step()
	if not is_valid_pose():
		recovery = Recovery.INVALID
		return
	velocity = velocity.limit_length(C.MAX_PUCK_SPEED) * exp(-C.DRAG_RATE * C.STEP)
	var one_motion := _paddle_velocity(Player.ONE, one, one_target)
	var two_motion := _paddle_velocity(Player.TWO, two, two_target)
	var remaining := C.STEP
	for impact_index in C.MAX_IMPACTS_PER_STEP:
		_find_impact(remaining, one_motion, two_motion)
		puck += velocity * _impact_time
		one += one_motion * _impact_time
		two += two_motion * _impact_time
		remaining = maxf(remaining - _impact_time, 0.0)

		match _impact:
			Hit.TOP_GOAL, Hit.BOTTOM_GOAL:
				goal = Player.ONE if _impact == Hit.TOP_GOAL else Player.TWO
				velocity = Vector2.ZERO
				return
			Hit.INVALID_GOAL_EXIT:
				recovery = Recovery.INVALID
				velocity = Vector2.ZERO
				return
			Hit.WALL:
				wall_hit = true
				_bounce(Vector2.ZERO, C.WALL_RESTITUTION)
			Hit.ONE_PADDLE:
				paddle_hit = true
				_bounce(one_motion, C.PADDLE_RESTITUTION)
				# The cap can make the puck slower than the moving paddle.
				# Stop that paddle this slice rather than advancing through the puck.
				one_motion = Vector2.ZERO
			Hit.TWO_PADDLE:
				paddle_hit = true
				_bounce(two_motion, C.PADDLE_RESTITUTION)
				two_motion = Vector2.ZERO
		if remaining <= TIME_EPSILON:
			break

	_track_recovery(remaining > TIME_EPSILON)


func is_valid_pose() -> bool:
	var tolerance := C.POSITION_TOLERANCE
	if not puck.is_finite() or not velocity.is_finite() or not one.is_finite() or not two.is_finite():
		return false
	if puck.x < C.PUCK_RADIUS - tolerance or puck.x > C.SIZE.x - C.PUCK_RADIUS + tolerance:
		return false
	if puck.y < -C.PUCK_RADIUS - tolerance or puck.y > C.SIZE.y + C.PUCK_RADIUS + tolerance:
		return false
	var end := 0 if puck.y < C.CENTER.y else 1
	if (puck.y < -tolerance or puck.y > C.SIZE.y + tolerance) and not geometry.goal_clear(end, puck.x, tolerance):
		return false
	var overlaps_end := puck.y < C.PUCK_RADIUS - tolerance or puck.y > C.SIZE.y - C.PUCK_RADIUS + tolerance
	if overlaps_end and (puck.x < geometry.goal_left(end) or puck.x > geometry.goal_right(end)):
		return false
	for post: Vector2 in geometry.posts():
		if puck.distance_to(post) < C.PUCK_RADIUS + C.POST_RADIUS - tolerance:
			return false
	var clearance := C.PUCK_RADIUS - tolerance
	return (
		puck.distance_to(one) >= geometry.paddle_radius(Player.ONE) + clearance
		and puck.distance_to(two) >= geometry.paddle_radius(Player.TWO) + clearance
	)


func _paddle_velocity(player: GameSession.Player, from: Vector2, target: Vector2) -> Vector2:
	return ((geometry.clamp_paddle(player, target) - from) / C.STEP).limit_length(C.MAX_PADDLE_SPEED)


func _clear_step() -> void:
	goal = Player.NONE
	recovery = Recovery.NONE
	wall_hit = false
	paddle_hit = false


func _track_recovery(blocked: bool) -> void:
	if not is_valid_pose():
		recovery = Recovery.INVALID
		return
	_trap_time = _trap_time + C.STEP if blocked else 0.0
	_slow_time = _slow_time + C.STEP if velocity.length_squared() < C.LOW_SPEED * C.LOW_SPEED else 0.0
	if _trap_time + TIME_EPSILON >= C.TRAP_SECONDS:
		recovery = Recovery.TRAPPED
	elif _slow_time + TIME_EPSILON >= C.LOW_SPEED_SECONDS:
		recovery = Recovery.SLOW


func _bounce(surface: Vector2, restitution: float) -> void:
	var closing := minf((velocity - surface).dot(_normal), 0.0)
	velocity = (velocity - (1.0 + restitution) * closing * _normal).limit_length(C.MAX_PUCK_SPEED)


func _find_impact(remaining: float, one_motion: Vector2, two_motion: Vector2) -> void:
	_impact = Hit.NONE
	_impact_time = remaining
	if velocity.x < -SPEED_EPSILON:
		_offer(_rail_time(C.PUCK_RADIUS, puck.x, velocity.x), Vector2.RIGHT, Hit.WALL)
		_goal_side(0, geometry.throat_left(0), Vector2.RIGHT, remaining)
		_goal_side(1, geometry.throat_left(1), Vector2.RIGHT, remaining)
	elif velocity.x > SPEED_EPSILON:
		_offer(_rail_time(C.SIZE.x - C.PUCK_RADIUS, puck.x, velocity.x), Vector2.LEFT, Hit.WALL)
		_goal_side(0, geometry.throat_right(0), Vector2.LEFT, remaining)
		_goal_side(1, geometry.throat_right(1), Vector2.LEFT, remaining)
	if velocity.y < -SPEED_EPSILON:
		_end_wall(0, C.PUCK_RADIUS, Vector2.DOWN, remaining)
	elif velocity.y > SPEED_EPSILON:
		_end_wall(1, C.SIZE.y - C.PUCK_RADIUS, Vector2.UP, remaining)
	for post: Vector2 in geometry.posts():
		_sweep_circle(post, Vector2.ZERO, C.POST_RADIUS, remaining, Hit.WALL)
	_sweep_circle(one, one_motion, geometry.paddle_radius(Player.ONE), remaining, Hit.ONE_PADDLE)
	_sweep_circle(two, two_motion, geometry.paddle_radius(Player.TWO), remaining, Hit.TWO_PADDLE)
	# Contacts win any exact tie with a goal. The trailing edge must cross the line.
	if velocity.y < -SPEED_EPSILON:
		_goal_plane(-C.PUCK_RADIUS, remaining, Hit.TOP_GOAL)
	elif velocity.y > SPEED_EPSILON:
		_goal_plane(C.SIZE.y + C.PUCK_RADIUS, remaining, Hit.BOTTOM_GOAL)


func _rail_time(plane: float, position: float, speed: float) -> float:
	var gap := plane - position
	var time := gap / speed
	# Resolve small overlaps at the current position instead of dropping a past hit.
	return 0.0 if time < 0.0 and absf(gap) <= C.POSITION_TOLERANCE else time


func _goal_side(end: int, x: float, normal: Vector2, remaining: float) -> void:
	var time := _rail_time(x, puck.x, velocity.x)
	if time < -TIME_EPSILON or time > remaining:
		return
	var y := puck.y + velocity.y * maxf(time, 0.0)
	if (end == 0 and y <= 0.0) or (end == 1 and y >= C.SIZE.y):
		_offer(time, normal, Hit.WALL)


func _end_wall(end: int, y: float, normal: Vector2, remaining: float) -> void:
	var time := _rail_time(y, puck.y, velocity.y)
	if time < -TIME_EPSILON or time > remaining:
		return
	var x := puck.x + velocity.x * maxf(time, 0.0)
	if x <= geometry.goal_left(end) or x >= geometry.goal_right(end):
		_offer(time, normal, Hit.WALL)


func _goal_plane(y: float, remaining: float, hit: Hit) -> void:
	var time := (y - puck.y) / velocity.y
	if time >= -TIME_EPSILON and time <= remaining:
		var x := puck.x + velocity.x * maxf(time, 0.0)
		# A pose may tolerate a slight overlap, but scoring requires full clearance.
		_offer(time, Vector2.ZERO, hit if geometry.goal_clear(0 if hit == Hit.TOP_GOAL else 1, x) else Hit.INVALID_GOAL_EXIT)


func _sweep_circle(center: Vector2, motion: Vector2, radius: float, remaining: float, hit: Hit) -> void:
	var offset := puck - center
	var travel := velocity - motion
	if travel.length_squared() < SPEED_EPSILON * SPEED_EPSILON or offset.dot(travel) >= 0.0:
		return
	var combined := radius + C.PUCK_RADIUS
	if offset.length_squared() <= combined * combined:
		_offer(0.0, offset.normalized(), hit)
		return
	# Native circle query in relative space sweeps both moving discs.
	var fraction := Geometry2D.segment_intersects_circle(
		offset, offset + travel * remaining, Vector2.ZERO, combined
	)
	if fraction >= 0.0:
		var time := remaining * fraction
		var normal := (offset + travel * time).normalized()
		if travel.dot(normal) < -SPEED_EPSILON:
			_offer(time, normal, hit)


func _offer(time: float, normal: Vector2, hit: Hit) -> void:
	if time < -TIME_EPSILON or time > _impact_time:
		return
	time = maxf(time, 0.0)
	if _impact != Hit.NONE and time >= _impact_time:
		return
	_impact = hit
	_impact_time = time
	_normal = normal
