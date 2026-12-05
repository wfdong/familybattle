extends MenuPage

var _save_status: Label
var _full_game_status: Label
var _unlock: Button


func _ready() -> void:
	super._ready()
	add_heading("Settings", "Make the game feel right for you.")
	var preferences := SettingsManager.preferences
	body.add_child(_make_toggle("Sound", preferences.sound_enabled, SettingsManager.set_sound_enabled))
	body.add_child(_make_toggle("Vibration", preferences.vibration_enabled, SettingsManager.set_vibration_enabled))
	var motion := _make_toggle("Reduced Motion", preferences.reduced_motion, SettingsManager.set_reduced_motion)
	motion.name = &"ReducedMotion"
	body.add_child(motion)
	var motion_hint := BattleUI.label("Turn off menu and celebration animations.", BattleUI.BODY_SIZE, BattleUI.MUTED)
	motion_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(motion_hint)
	if not OS.has_feature("mobile"):
		body.add_child(BattleUI.label("Vibration is available on supported phones.", 23, BattleUI.MUTED))
	_save_status = BattleUI.label("Changes could not be saved.", 23, BattleUI.MUTED)
	_save_status.hide()
	body.add_child(_save_status)
	var purchases := BattleUI.display("Purchases", 32)
	body.add_child(purchases)
	_full_game_status = BattleUI.display("Full Game Unlocked", 25)
	body.add_child(_full_game_status)
	_unlock = BattleUI.button(FullGameProduct.DISPLAY_NAME, SceneRouter.request_purchase, &"QuietButton")
	_unlock.name = &"UnlockFullGame"
	body.add_child(_unlock)
	var restore := BattleUI.button("Restore Purchases", SceneRouter.request_purchase.bind(true), &"QuietButton")
	restore.name = &"SettingsRestore"
	body.add_child(restore)
	PurchaseManager.entitlement_updated.connect(_refresh_purchases)
	_refresh_purchases()
	var privacy := BattleUI.button("Privacy Policy", SceneRouter.show_privacy_policy, &"QuietButton")
	privacy.name = &"OpenPrivacyPolicy"
	body.add_child(privacy)
	add_menu_button().name = &"SettingsBack"


func _make_toggle(caption: String, enabled: bool, save: Callable) -> Button:
	var toggle := Button.new()
	toggle.name = StringName(caption)
	toggle.toggle_mode = true
	toggle.set_pressed_no_signal(enabled)
	toggle.theme_type_variation = &"QuietButton"
	BattleUI.motion_button(toggle)
	toggle.custom_minimum_size.y = 96
	toggle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_set_caption(toggle, caption, enabled)
	toggle.toggled.connect(func(value: bool) -> void:
		_set_caption(toggle, caption, value)
		_save_status.visible = save.call(value) != OK
	)
	return toggle


func _set_caption(toggle: Button, caption: String, enabled: bool) -> void:
	toggle.text = "%s   ·   %s" % [caption, "✓ On" if enabled else "Off"]
	toggle.accessibility_name = "%s. %s" % [caption, "On" if enabled else "Off"]


func _refresh_purchases() -> void:
	var owned := PurchaseManager.entitlement == PurchaseProvider.Entitlement.FULL_GAME
	_full_game_status.visible = owned
	_unlock.visible = not owned
