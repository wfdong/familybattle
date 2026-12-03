extends MenuPage

var _save_status: Label


func _ready() -> void:
	super._ready()
	add_heading("Settings", "Choose your round feedback.")
	var preferences := SettingsManager.preferences
	body.add_child(_make_toggle("Sound", preferences.sound_enabled, SettingsManager.set_sound_enabled))
	body.add_child(_make_toggle("Vibration", preferences.vibration_enabled, SettingsManager.set_vibration_enabled))
	if not OS.has_feature("mobile"):
		body.add_child(BattleUI.label("Vibration is available on supported phones.", 23, BattleUI.MUTED))
	_save_status = BattleUI.label("Changes could not be saved.", 23, BattleUI.MUTED)
	_save_status.hide()
	body.add_child(_save_status)
	add_menu_button().name = &"SettingsBack"


func _make_toggle(caption: String, enabled: bool, save: Callable) -> Button:
	var toggle := Button.new()
	toggle.name = StringName(caption)
	toggle.toggle_mode = true
	toggle.set_pressed_no_signal(enabled)
	toggle.theme_type_variation = &"QuietButton"
	toggle.custom_minimum_size.y = 96
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_set_caption(toggle, caption, enabled)
	toggle.toggled.connect(func(value: bool) -> void:
		_set_caption(toggle, caption, value)
		_save_status.visible = save.call(value) != OK
	)
	return toggle


func _set_caption(toggle: Button, caption: String, enabled: bool) -> void:
	toggle.text = "%s   ·   %s" % [caption, "On" if enabled else "Off"]
