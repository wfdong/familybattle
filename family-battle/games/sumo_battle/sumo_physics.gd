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

var _masses := Vector2.ONE
var _accelerations := Vector2(C.ACCELERATION, C.ACCELERATION)


func _init(family: FamilyModeConfig = null) -> void:
	if family != null:
		var slot := family.assisted_player - 1
		_masses[slot] = FamilyModeConfig.SUMO_MASS[family.level] / 100.0
		_accelerations[slot] *= FamilyModeConfig.SUMO_ACCEL[family.level] / 100.0


func mass(player: GameSession.Player) -> float:
	return _masses[0 if player == GameSession.Player.ONE else 1]


func acceleration(player: GameSession.Player) -> float:
	return _accelerations[0 if player == GameSession.Player.ONE else 1]


func reset() -> void:
	one = Vector2(0, C.SPAWN_DISTANCE)
	two = -one
	one_velocity = Vector2.ZERO
	two_velocity = Vector2.ZERO
	collided = false


func step(one_input: Vector2, two_input: Vector2) -> void:
	collided = false
	one_velocity = _drive(one_velocity, one_input, _accelerations.x)
	two_velocity = _drive(two_velocity, two_input, _accelerations.y)
	var offset := two - one
	var relative := two_velocity - one_velocity
	var normal := offset.normalized()
	if normal == Vector2.ZERO:
		normal = -relative.normalized() if not relative.is_zero_approx() else Vector2.UP
	var distance := offset.length()
	if distance < DIAMETER:
		# Divide correction inversely by mass to preserve the centre of mass.
		var correction := normal * (DIAMETER - distance)
		var total := _masses.x + _masses.y
		one -= correction * (_masses.y / total)
		two += correction * (_masses.x / total)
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


func _drive(velocity: Vector2, input: Vector2, acceleration_rate: float) -> Vector2:
	var drive := input.limit_length() if input.is_finite() else Vector2.ZERO
	var rate := C.BRAKE if drive.is_zero_approx() else acceleration_rate
	return velocity.limit_length(C.MAX_SPEED).move_toward(drive * C.MAX_SPEED, rate * C.STEP)


func _resolve_contact(normal: Vector2, one_input: Vector2, two_input: Vector2) -> void:
	var closing := (one_velocity - two_velocity).dot(normal)
	if closing <= 0.0:
		return
	collided = true
	var inverse_one := 1.0 / _masses.x
	var inverse_two := 1.0 / _masses.y
	var impulse := closing * (1.0 + C.RESTITUTION) / (inverse_one + inverse_two)
	one_velocity = (one_velocity - impulse * inverse_one * normal).limit_length(C.MAX_SPEED)
	two_velocity = (two_velocity + impulse * inverse_two * normal).limit_length(C.MAX_SPEED)

	# Suppress tiny head-on rebounds to prevent chatter during sustained pushes.
	var pushing := (one_input - two_input).dot(normal) > 0.0
	var separation := (two_velocity - one_velocity).dot(normal)
	if separation < 0.0 or (pushing and separation < 8.0):
		var one_normal := one_velocity.dot(normal)
		var two_normal := two_velocity.dot(normal)
		var one_tangent := one_velocity - one_normal * normal
		var two_tangent := two_velocity - two_normal * normal
		var cap := sqrt(maxf(0.0, C.MAX_SPEED ** 2 - maxf(
			one_tangent.length_squared(), two_tangent.length_squared())))
		var momentum := one_normal * _masses.x + two_normal * _masses.y
		var pair_speed := clampf(momentum / (_masses.x + _masses.y), -cap, cap)
		one_velocity = one_tangent + normal * pair_speed
		two_velocity = two_tangent + normal * pair_speed
