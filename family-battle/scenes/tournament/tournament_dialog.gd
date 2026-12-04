class_name TournamentDialog
extends Control

signal confirmed
signal end_requested

var title: String
var _message: String
var _action: String
var _cancel: String
var _offer_end: bool
var _previous_focus: WeakRef


func _init(heading: String, message: String, action: String, cancel: String, offer_end := false) -> void:
	title = heading
	_message = message
	_action = action
	_cancel = cancel
	_offer_end = offer_end


func _ready() -> void:
	theme = BattleUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(BattleUI.NAVY, 0.68)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = &"DialogPanel"
	panel.add_theme_stylebox_override("panel", BattleUI.surface(BattleUI.PAPER, BattleUI.DIALOG_LINE, 34, 12))
	panel.custom_minimum_size.x = minf(580.0, get_parent_control().size.x - 56.0)
	center.add_child(panel)
	var padding := BattleUI.inset(panel, 26, 24)
	var content := VBoxContainer.new()
	padding.add_child(content)
	var heading := BattleUI.display(title, 42)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(heading)
	var detail := BattleUI.label(_message, 25, BattleUI.MUTED)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(detail)

	var buttons: Array[Button] = []
	if not _cancel.is_empty():
		buttons.append(BattleUI.button(_cancel, _dismiss, &"QuietButton"))
	buttons.append(BattleUI.button(_action, _confirm, &"CoralButton"))
	if _offer_end:
		buttons.append(BattleUI.button("End Tournament", _end, &"DangerButton"))
	for button in buttons:
		content.add_child(button)
		BattleUI.motion_button(button)
	for index in buttons.size():
		var button := buttons[index]
		button.focus_next = button.get_path_to(buttons[(index + 1) % buttons.size()])
		button.focus_previous = button.get_path_to(buttons[posmod(index - 1, buttons.size())])
		button.focus_neighbor_top = button.focus_previous
		button.focus_neighbor_bottom = button.focus_next
		button.focus_neighbor_left = NodePath(".")
		button.focus_neighbor_right = NodePath(".")
	var previous := get_viewport().gui_get_focus_owner()
	if previous != null:
		_previous_focus = weakref(previous)
	buttons[0].grab_focus()
	BattleUI.reveal(content)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_dismiss()


func _confirm() -> void:
	if _dismiss():
		confirmed.emit()


func _end() -> void:
	if _dismiss():
		end_requested.emit()


func _dismiss() -> bool:
	if not is_visible_in_tree() or is_queued_for_deletion():
		return false
	hide()
	queue_free()
	if _previous_focus != null:
		var previous := _previous_focus.get_ref() as Control
		if previous != null and previous.is_visible_in_tree():
			previous.grab_focus()
	return true
