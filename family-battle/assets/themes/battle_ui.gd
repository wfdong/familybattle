class_name BattleUI
extends RefCounted

const CREAM := Color("#fff6e8")
const PAPER := Color("#fffdfa")
const NAVY := Color("#29364e")
const MUTED := Color("#545d70")
const CORAL := Color("#f27d68")
const CORAL_LIGHT := Color("#ffded0")
const SKY := Color("#579fe8")
const SKY_LIGHT := Color("#d9edff")
const LINE := Color("#dfcec1")
const GOLD := Color("#f4c75d")
const GOLD_LIGHT := Color("#ffefd0")
const SUCCESS := Color("#83bd81")
const LAVENDER := Color("#b6a0d8")
const AQUA := Color("#76c6c0")
const FOCUS := Color("#624398")
const ON_NAVY := Color("#fff6e8")
const BRAND_PEACH := Color("#ffe6cb")
const BRAND_LINE := Color("#edc49f")
const BRAND_CLAY := Color("#a34839")
const DIALOG_LINE := Color("#d3bda8")

const SPACE := 16
const PAGE_GAP := 20
const PAGE_INSET := 24
const CARD_RADIUS := 28
const BUTTON_RADIUS := 22
const TAP_HEIGHT := 88
const TITLE_SIZE := 56
const BODY_SIZE := 25
const SMALL_SIZE := 21
const PRESS_SECONDS := 0.10
const SELECT_SECONDS := 0.15
const PAGE_SECONDS := 0.21

static var _theme: Theme
static var _display: FontVariation


static func theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	_theme.default_font_size = BODY_SIZE
	_theme.set_color("font_color", "Label", NAVY)
	_theme.set_constant("separation", "VBoxContainer", SPACE)
	_theme.set_constant("separation", "HBoxContainer", SPACE)
	for variation in [&"QuietButton", &"CoralButton", &"AquaButton", &"DangerButton"]:
		_theme.set_type_variation(variation, &"Button")
	_theme_button(&"Button", NAVY, Color("#374765"), Color("#202a3c"), ON_NAVY)
	_theme_button(&"QuietButton", PAPER, Color("#fbf0e7"), Color("#e6d9fc"), NAVY)
	_theme_button(&"CoralButton", CORAL, Color("#ff9983"), Color("#ed7864"), NAVY)
	_theme_button(&"AquaButton", Color("#d7f3ec"), Color("#e7fbf5"), AQUA, NAVY)
	_theme_button(&"DangerButton", Color("#ffe1dd"), Color("#ffd4cc"), Color("#ffb9af"), Color("#752e34"))
	_theme.set_stylebox("background", "ProgressBar", box(Color("#e5dad2"), 12))
	_theme.set_stylebox("fill", "ProgressBar", box(AQUA, 12))
	_theme.set_stylebox("scroll", "VScrollBar", box(Color("#f3e6d8"), 6))
	_theme.set_stylebox("grabber", "VScrollBar", box(Color("#a28b9a"), 6))
	_theme.set_stylebox("grabber_highlight", "VScrollBar", box(FOCUS, 6))
	return _theme


static func _theme_button(type: StringName, normal: Color, hover: Color, pressed: Color, ink: Color) -> void:
	var stroke := LINE if type == &"QuietButton" else normal.darkened(0.16)
	_theme.set_stylebox("normal", type, surface(normal, stroke, BUTTON_RADIUS, 4))
	_theme.set_stylebox("hover", type, surface(hover, stroke, BUTTON_RADIUS, 5))
	_theme.set_stylebox("pressed", type, surface(pressed, stroke, BUTTON_RADIUS, 0))
	_theme.set_stylebox("hover_pressed", type, surface(pressed, FOCUS, BUTTON_RADIUS, 0))
	_theme.set_stylebox("disabled", type, surface(Color("#ede5de"), LINE, BUTTON_RADIUS, 0))
	_theme.set_stylebox("focus", type, box(Color.TRANSPARENT, BUTTON_RADIUS, FOCUS, 4))
	_theme.set_font("font", type, display_font())
	_theme.set_font_size("font_size", type, 28)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		_theme.set_color(state, type, ink)
	_theme.set_color("font_disabled_color", type, MUTED)


static func display_font() -> FontVariation:
	if _display == null:
		_display = FontVariation.new()
		_display.base_font = ThemeDB.fallback_font
		_display.variation_embolden = 0.7
	return _display


static func surface(fill: Color, stroke: Color = LINE, radius := CARD_RADIUS, depth := 5) -> StyleBoxFlat:
	var style := box(fill, radius, stroke, 2)
	style.shadow_color = Color("#39284226")
	style.shadow_size = depth
	style.shadow_offset = Vector2(0, depth)
	return style


static func display(value: String, font_size: int, ink: Color = NAVY) -> Label:
	var node := label(value, font_size, ink)
	node.add_theme_font_override("font", display_font())
	return node


static func illustration(texture: Texture2D, extent: Vector2) -> TextureRect:
	var art := TextureRect.new()
	art.texture = texture
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.custom_minimum_size = extent
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return art


static func reduced_motion() -> bool:
	return SettingsManager.preferences.reduced_motion


static func reveal(control: Control, duration := PAGE_SECONDS) -> void:
	if reduced_motion():
		control.modulate.a = 1.0
		return
	var previous := control.get_meta(&"appearance_tween") as Tween if control.has_meta(&"appearance_tween") else null
	if previous != null:
		previous.kill()
	control.modulate.a = 0.84
	var motion := control.create_tween()
	control.set_meta(&"appearance_tween", motion)
	motion.tween_property(control, "modulate:a", 1.0, duration).set_ease(Tween.EASE_OUT)


static func motion_button(button: Button) -> void:
	button.button_down.connect(_press_tone.bind(button, 0.91))
	button.button_down.connect(AudioManager.play.bind(AudioManager.Cue.UI))
	button.button_up.connect(_press_tone.bind(button, 1.0))


static func _press_tone(button: Button, tone: float) -> void:
	var previous := button.get_meta(&"press_tween") as Tween if button.has_meta(&"press_tween") else null
	if previous != null:
		previous.kill()
	if reduced_motion():
		button.self_modulate = Color.WHITE
		return
	var motion := button.create_tween()
	button.set_meta(&"press_tween", motion)
	motion.tween_property(button, "self_modulate", Color(tone, tone, tone), PRESS_SECONDS)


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
	set_button_caption(node, value)
	node.theme_type_variation = variation
	node.custom_minimum_size = Vector2(0, TAP_HEIGHT)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.pressed.connect(action)
	return node


static func set_button_caption(button: Button, value: String) -> void:
	button.text = value
	button.accessibility_name = value


static func card_content(button: Button, title: String, description: String, art: Control,
		ink := NAVY, vertical := false) -> void:
	# Keep the semantic Button caption while controlling the visual text layout.
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color",
			"font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color.TRANSPARENT)
	var layout: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_theme_constant_override("separation", 5 if vertical else SPACE)
	button.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 16
	layout.offset_right = -16
	layout.add_child(art)
	var labels := VBoxContainer.new()
	labels.mouse_filter = Control.MOUSE_FILTER_IGNORE
	labels.alignment = BoxContainer.ALIGNMENT_CENTER
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", 2)
	layout.add_child(labels)
	var headline := display(title, 28 if vertical else 31, ink)
	headline.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if vertical else HORIZONTAL_ALIGNMENT_LEFT
	labels.add_child(headline)
	if not description.is_empty():
		var detail := label(description, SMALL_SIZE, ink if ink != NAVY else MUTED)
		detail.name = &"CardDescription"
		detail.horizontal_alignment = headline.horizontal_alignment
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		labels.add_child(detail)
	if not vertical:
		var arrow := display("›", 36, ink)
		arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		layout.add_child(arrow)
	motion_button(button)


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
