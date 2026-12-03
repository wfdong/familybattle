class_name SumoPhysics
extends RefCounted

const C := preload("res://games/sumo_battle/sumo_config.gd")
const DIAMETER := C.BODY_RADIUS * 2.0
const CONTACT_EPSILON := 0.0001

var one := Vector2(0, C.SPAWN_DISTANCE)
var two := -one
var one_velocity := Vector2.ZERO
var two_velocity := Vector2.ZERO
var collided := false


func reset() -> void:
	one = Vector2(0, C.SPAWN_DISTANCE)
	two = -one
	one_velocity = Vector2.ZERO
	two_velocity = Vector2.ZERO
	collided = false


func step(one_input: Vector2, two_input: Vector2) -> void:
	collided = false
	one_velocity = _drive(one_velocity, one_input)
	two_velocity = _drive(two_velocity, two_input)
	var offset := two - one
	var relative := two_velocity - one_velocity
	var normal := offset.normalized()
	if normal == Vector2.ZERO:
		normal = -relative.normalized() if not relative.is_zero_approx() else Vector2.UP
	var distance := offset.length()
	if distance < DIAMETER:
		# Equal corrections preserve the pair's midpoint.
		var correction := normal * (DIAMETER - distance) * 0.5
		one -= correction
		two += correction
		offset = two - one

	var slice := C.STEP
	if offset.dot(relative) < 0.0:
		var hit := 0.0
		if offset.length() > DIAMETER + CONTACT_EPSILON:
			hit = Geometry2D.segment_intersects_circle(
				offset, offset + relative * slice, Vector2.ZERO, DIAMETER
			)
		if hit >= 0.0:
			var time := hit * slice
			one += one_velocity * time
			two += two_velocity * time
			slice -= time
			_resolve_contact((two - one).normalized(), one_input, two_input)
	one += one_velocity * slice
	two += two_velocity * slice


func _drive(velocity: Vector2, input: Vector2) -> Vector2:
	var drive := input.limit_length() if input.is_finite() else Vector2.ZERO
	var rate := C.BRAKE if drive.is_zero_approx() else C.ACCELERATION
	return velocity.limit_length(C.MAX_SPEED).move_toward(drive * C.MAX_SPEED, rate * C.STEP)


func _resolve_contact(normal: Vector2, one_input: Vector2, two_input: Vector2) -> void:
	var closing := (one_velocity - two_velocity).dot(normal)
	if closing <= 0.0:
		return
	collided = true
	var impulse := closing * (1.0 + C.RESTITUTION) * 0.5
	one_velocity = (one_velocity - impulse * normal).limit_length(C.MAX_SPEED)
	two_velocity = (two_velocity + impulse * normal).limit_length(C.MAX_SPEED)

	# A sustained push transfers motion through equal-mass contact. Tiny head-on
	# rebounds are suppressed so the fighters don't visibly chatter in place.
	var pushing := (one_input - two_input).dot(normal) > 0.0
	var separation := (two_velocity - one_velocity).dot(normal)
	if separation < 0.0 or (pushing and separation < 8.0):
		var one_normal := one_velocity.dot(normal)
		var two_normal := two_velocity.dot(normal)
		var one_tangent := one_velocity - one_normal * normal
		var two_tangent := two_velocity - two_normal * normal
		var cap := sqrt(maxf(0.0, C.MAX_SPEED ** 2 - maxf(
			one_tangent.length_squared(), two_tangent.length_squared())))
		var pair_speed := clampf((one_normal + two_normal) * 0.5, -cap, cap)
		one_velocity = one_tangent + normal * pair_speed
		two_velocity = two_tangent + normal * pair_speed
