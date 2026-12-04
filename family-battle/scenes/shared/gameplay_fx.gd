class_name GameplayFX
extends Control
## A small fixed pool of scene-owned accents. Positions are local render coordinates.

const CAPACITY := 12
const LIFE := 0.30
const POP_TIME := 0.16

var _origins := PackedVector2Array()
var _ages := PackedFloat32Array()
var _colors := PackedColorArray()
var _extent := PackedFloat32Array()
var _next := 0
var _label: Label
var _pop_age := POP_TIME
var _celebration_color: Color


func _init() -> void:
	name = &"GameplayFX"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_origins.resize(CAPACITY)
	_ages.resize(CAPACITY)
	_ages.fill(LIFE)
	_colors.resize(CAPACITY)
	_extent.resize(CAPACITY)


func _ready() -> void:
	set_process(false)


static func attach(host: Control, score: Label = null) -> GameplayFX:
	var effects := GameplayFX.new()
	effects._label = score
	host.add_child(effects)
	effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return effects


func burst(point: Vector2, color: Color, extent := 44.0, pop_score := true) -> void:
	_origins[_next] = point
	_ages[_next] = 0.0
	_colors[_next] = color
	_extent[_next] = extent
	_next = (_next + 1) % CAPACITY
	if pop_score and _label != null and not BattleUI.reduced_motion():
		_pop_age = 0.0
		_label.pivot_offset = _label.size * 0.5
		_label.scale = Vector2.ONE * 1.11
	queue_redraw()
	set_process(true)


func clear() -> void:
	if resized.is_connected(_start_celebration):
		resized.disconnect(_start_celebration)
	_ages.fill(LIFE)
	_pop_age = POP_TIME
	if is_instance_valid(_label):
		_label.scale = Vector2.ONE
	set_process(false)
	queue_redraw()


func live_count() -> int:
	var count := 0
	for age in _ages:
		count += int(age < LIFE)
	return count


func celebrate(color: Color) -> void:
	if BattleUI.reduced_motion():
		return
	_celebration_color = color
	if size.x <= 1.0 or size.y <= 1.0:
		if not resized.is_connected(_start_celebration):
			resized.connect(_start_celebration)
		return
	_start_celebration()


func _start_celebration() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	if resized.is_connected(_start_celebration):
		resized.disconnect(_start_celebration)
	if BattleUI.reduced_motion():
		return
	for i in 6:
		burst(Vector2(size.x * (0.16 + i * 0.135), size.y * (0.36 + (i % 2) * 0.13)),
			_celebration_color, 55.0)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear()


func _process(delta: float) -> void:
	var live := false
	for i in CAPACITY:
		if _ages[i] < LIFE:
			_ages[i] = minf(_ages[i] + delta, LIFE)
			live = live or _ages[i] < LIFE
	if _pop_age < POP_TIME:
		_pop_age = minf(_pop_age + delta, POP_TIME)
		_label.scale = Vector2.ONE * (1.0 + 0.11 * (1.0 - _pop_age / POP_TIME))
		live = live or _pop_age < POP_TIME
	queue_redraw()
	set_process(live)


func _draw() -> void:
	var motion := not BattleUI.reduced_motion()
	for i in CAPACITY:
		if _ages[i] >= LIFE:
			continue
		var progress := _ages[i] / LIFE
		var point := _origins[i]
		var color := Color(_colors[i], 0.72 * (1.0 - progress))
		var radius := _extent[i] * (0.32 + 0.78 * progress if motion else 0.62)
		draw_arc(point, radius, 0.0, TAU, 24, color, 3.0, true)
		if motion:
			for ray in 5:
				var offset := Vector2.from_angle(float(ray) * TAU / 5.0 + float(i) * 0.79)
				draw_circle(point + offset * (radius + 9.0), 3.2 * (1.0 - progress), color, true, -1, true)
