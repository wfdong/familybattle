class_name MenuPage
extends SafeScreen

var body: VBoxContainer
var maximum_body_width := 632.0
var _scroll: ScrollContainer


func _ready() -> void:
	super._ready()
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	content.add_child(_scroll)
	var wrapper := CenterContainer.new()
	wrapper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.add_child(wrapper)
	var padding := BattleUI.inset(wrapper, 22, 26)
	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 22)
	padding.add_child(body)
	_scroll.resized.connect(_resize_body)
	_resize_body()


func _resize_body() -> void:
	# Leave room for side padding and the scrollbar when it appears.
	body.custom_minimum_size.x = clampf(_scroll.size.x - 58.0, 0.0, maximum_body_width)


func add_heading(title: String, detail: String) -> void:
	var heading := VBoxContainer.new()
	heading.add_theme_constant_override("separation", 4)
	heading.add_child(BattleUI.label(title, 58))
	var subtitle := BattleUI.label(detail, 27, BattleUI.MUTED)
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	heading.add_child(subtitle)
	body.add_child(heading)


func add_menu_button(caption: String = "Main Menu") -> Button:
	var button := BattleUI.button(caption, SceneRouter.show_main_menu, &"QuietButton")
	body.add_child(button)
	return button
