class_name BattleUI
extends RefCounted

const CREAM := Color("#fff8eb")
const PAPER := Color("#fffcf6")
const NAVY := Color("#202643")
const MUTED := Color("#535971")
const CORAL := Color("#ff826c")
const CORAL_LIGHT := Color("#ffc2ae")
const SKY := Color("#83c8f5")
const SKY_LIGHT := Color("#bce4fa")
const LINE := Color("#ded5c8")
const GOLD := Color("#ffd36b")

static var _theme: Theme


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = 28
	_theme.set_color("font_color", "Label", NAVY)
	_theme.set_font_size("font_size", "Button", 29)
	for variation in [&"QuietButton", &"CoralButton"]:
		_theme.set_type_variation(variation, &"Button")
	_theme_button(&"Button", NAVY, Color("#373e62"), Color("#131831"), PAPER)
	_theme_button(&"QuietButton", PAPER, Color("#f6eee1"), Color("#eee2d2"), NAVY)
	_theme_button(&"CoralButton", CORAL, Color("#ffa08b"), Color("#f1715d"), NAVY)
	_theme.set_constant("separation", "VBoxContainer", 16)
	_theme.set_constant("separation", "HBoxContainer", 16)
	return _theme


static func _theme_button(
	type: StringName, normal: Color, hover: Color, pressed: Color, ink: Color
) -> void:
	_theme.set_stylebox("normal", type, box(normal, 24, LINE if type == &"QuietButton" else normal))
	_theme.set_stylebox("hover", type, box(hover, 24))
	_theme.set_stylebox("pressed", type, box(pressed, 24))
	_theme.set_stylebox("focus", type, box(Color.TRANSPARENT, 24, Color("#7758aa"), 4))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		_theme.set_color(state, type, ink)


static func box(
	fill: Color, radius: int = 24, stroke: Color = Color.TRANSPARENT, width: int = 2
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(width)
	style.border_color = stroke
	style.set_content_margin_all(0)
	return style


static func label(value: String, font_size: int, ink: Color = NAVY) -> Label:
	var node := Label.new()
	node.text = value
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", ink)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func button(value: String, action: Callable, variation: StringName = &"Button") -> Button:
	var node := Button.new()
	node.text = value
	node.theme_type_variation = variation
	node.custom_minimum_size = Vector2(0, 88)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.pressed.connect(action)
	return node


static func inset(parent: Control, horizontal: int, vertical: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", horizontal)
	margin.add_theme_constant_override("margin_right", horizontal)
	margin.add_theme_constant_override("margin_top", vertical)
	margin.add_theme_constant_override("margin_bottom", vertical)
	parent.add_child(margin)
	return margin


static func face_opponent(labels: Control) -> Control:
	# The wrapper keeps a parent Container from resetting the label rotation.
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(labels)
	labels.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	labels.rotation = PI
	labels.resized.connect(func() -> void: labels.pivot_offset = labels.size * 0.5)
	labels.minimum_size_changed.connect(func() -> void:
		frame.custom_minimum_size = labels.get_combined_minimum_size()
	)
	frame.custom_minimum_size = labels.get_combined_minimum_size()
	labels.pivot_offset = labels.size * 0.5
	return frame


static func series_caption(session: GameSession) -> String:
	return "%s  %d    ·    Draws  %d    ·    %s  %d" % [
		session.player_name(1), session.player_one_wins, session.draws, session.player_name(2), session.player_two_wins,
	]
