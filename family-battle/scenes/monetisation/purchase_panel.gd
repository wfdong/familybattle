class_name PurchasePanel
extends Control

const Store := preload("res://core/monetisation/purchase_provider.gd")

var _restore_first: bool
var _reason: String
var _body: VBoxContainer
var _focus_before: WeakRef
var _problem: Label
var _answer: LineEdit
var _feedback: Label
var _status: Label
var _buy: Button
var _restore: Button


func _init(restore_first: bool, reason: String) -> void:
	name = &"PurchasePanel"
	_restore_first = restore_first
	_reason = reason


func _ready() -> void:
	theme = BattleUI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tree_exiting.connect(PurchaseManager.end_gate.bind(self))
	var previous := get_viewport().gui_get_focus_owner()
	if previous != null:
		_focus_before = weakref(previous)

	var shade := ColorRect.new()
	shade.color = Color(BattleUI.NAVY, 0.68)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var safe := (get_parent() as SafeScreen).content
	safe.resized.connect(_fit_safe_area.bind(scroll, safe))
	safe.item_rect_changed.connect(_fit_safe_area.bind(scroll, safe))
	_fit_safe_area(scroll, safe)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", BattleUI.surface(BattleUI.PAPER, BattleUI.LINE, 34, 8))
	BattleUI.inset(center, 18, 22).add_child(panel)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 13)
	BattleUI.inset(panel, 25, 24).add_child(_body)
	scroll.resized.connect(_fit_width.bind(scroll))
	_fit_width(scroll)
	PurchaseManager.state_changed.connect(_refresh_state)
	PurchaseManager.gate_cleared.connect(close)
	_build_gate()


func _fit_safe_area(scroll: ScrollContainer, area: Control) -> void:
	scroll.offset_left = area.offset_left
	scroll.offset_top = area.offset_top
	scroll.offset_right = area.offset_right
	scroll.offset_bottom = area.offset_bottom


func _fit_width(scroll: ScrollContainer) -> void:
	_body.custom_minimum_size.x = clampf(scroll.size.x - 102.0, 0.0, 550.0)


func _build_gate() -> void:
	PurchaseManager.begin_gate(self)
	_body.add_child(GameIcon.new(&"lock", 80))
	_label("For Grown-Ups", 46, true)
	_label("Please ask a grown-up to continue.", 25)
	_problem = _label("", 32, true)
	_answer = LineEdit.new()
	_answer.name = &"GateAnswer"
	_answer.placeholder_text = "Enter answer"
	_answer.accessibility_name = "Answer to the grown-up question"
	_answer.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_answer.custom_minimum_size.y = BattleUI.TAP_HEIGHT
	_answer.max_length = 3
	_answer.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_answer.add_theme_font_size_override("font_size", 28)
	_answer.add_theme_color_override("font_color", BattleUI.NAVY)
	_answer.add_theme_color_override("font_placeholder_color", BattleUI.MUTED)
	_answer.add_theme_color_override("caret_color", BattleUI.NAVY)
	_answer.add_theme_stylebox_override("normal", BattleUI.surface(BattleUI.CREAM, BattleUI.LINE, 16, 0))
	_answer.add_theme_stylebox_override("focus", BattleUI.surface(Color.TRANSPARENT, BattleUI.NAVY, 16, 0))
	_answer.text_submitted.connect(func(_text: String) -> void: _submit_gate())
	_body.add_child(_answer)
	_feedback = _label("", 22)
	var submit := _button("Continue", &"SubmitGate", _submit_gate, &"CoralButton")
	var cancel := _button("Cancel", &"CancelGate", close)
	_focus_chain([_answer, submit, cancel])
	_problem_caption()
	if PurchaseManager.retry_waiting():
		_feedback.text = "Please wait a few seconds before trying again."
	submit.grab_focus()


func _problem_caption() -> void:
	var pair := PurchaseManager.gate_problem(self)
	_problem.text = "What is %d + %d?" % [pair.x, pair.y]
	if _answer != null:
		_answer.accessibility_name = "What is %d plus %d? Enter your answer." % [pair.x, pair.y]


func _submit_gate() -> void:
	if _answer == null:
		return
	var accepted := PurchaseManager.answer_gate(self, _answer.text)
	_answer.clear()
	if accepted:
		_build_paywall()
	else:
		_problem_caption()
		_feedback.text = "Please wait a few seconds before trying again." if PurchaseManager.retry_waiting() \
			else "That answer didn’t match. Ask a grown-up to try again."


func _build_paywall() -> void:
	var expiry := Timer.new()
	expiry.one_shot = true
	expiry.timeout.connect(close)
	add_child(expiry)
	expiry.start(PurchaseManager.GATE_AUTHORIZATION_SECONDS)
	_answer = null
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()
	var icons := HBoxContainer.new()
	icons.alignment = BoxContainer.ALIGNMENT_CENTER
	icons.add_child(GameIcon.new(&"reaction_battle", 74))
	icons.add_child(GameIcon.new(&"trophy", 85))
	icons.add_child(GameIcon.new(&"sumo_battle", 74))
	_body.add_child(icons)
	_label("Unlock Full Game", 45, true)
	if not _reason.is_empty():
		_label(_reason, 23)
	_label("Reaction Battle and Sumo Battle", 26, true)
	_label("Family Cup and Grand Cup", 26, true)
	_label("All six games in the Quick Cup pool, with all modes available.", 23)
	_label("One-time purchase. No subscriptions or ads.", 22)
	if PurchaseManager.simulated:
		_label("Mock store · No real payment", 22, true)
	_status = _label("", 23)
	_status.name = &"PurchaseStatus"
	_buy = _button(FullGameProduct.DISPLAY_NAME, &"BuyFullGame",
		PurchaseManager.begin_operation.bind(self, Store.Operation.PURCHASE), &"CoralButton")
	_restore = _button("Restore Purchases", &"RestorePurchases",
		PurchaseManager.begin_operation.bind(self, Store.Operation.RESTORE))
	var later := _button("Maybe Later", &"ClosePurchase", close)
	_focus_chain([_buy, _restore, later])
	PurchaseManager.load_product(self)
	_refresh_state()
	if _restore_first and not _restore.disabled:
		_restore.grab_focus()
	else:
		later.grab_focus()


func _refresh_state() -> void:
	if _status == null:
		return
	var owned := PurchaseManager.entitlement == Store.Entitlement.FULL_GAME
	var available := PurchaseManager.product_status == Store.ProductStatus.AVAILABLE
	var busy := PurchaseManager.operation != Store.Operation.NONE
	_buy.visible = not owned
	_buy.disabled = not available or busy or PurchaseManager.purchase_pending
	_restore.disabled = busy
	BattleUI.set_button_caption(_buy, "%s · %s" % [FullGameProduct.DISPLAY_NAME, PurchaseManager.localized_price]
		if available else FullGameProduct.DISPLAY_NAME)
	_status.text = _message(owned, available)


func _message(owned: bool, available: bool) -> String:
	match PurchaseManager.operation:
		Store.Operation.PURCHASE:
			return "Purchase in progress…"
		Store.Operation.RESTORE:
			return "Checking previous purchases…"
	match PurchaseManager.last_outcome:
		Store.Outcome.SUCCESS:
			return "Full Game unlocked." if owned else "Checking access…"
		Store.Outcome.CANCELLED:
			return "Purchase cancelled."
		Store.Outcome.PENDING:
			return "Full Game unlocked." if owned else "Purchase pending. Full Game unlocks after confirmation."
		Store.Outcome.FAILED:
			return "That didn’t work. You can try again later."
		Store.Outcome.NOTHING_TO_RESTORE:
			return "No previous purchase was found."
		Store.Outcome.UNAVAILABLE:
			return "The store is unavailable right now. Free games are still playable."
	if owned:
		return "Full Game unlocked."
	if PurchaseManager.purchase_pending:
		return "Purchase pending. Full Game unlocks after confirmation."
	if PurchaseManager.product_status == Store.ProductStatus.LOADING:
		return "Loading purchase information…"
	return "" if available else "Purchases are unavailable right now."


func _label(text: String, font_size: int, headline := false) -> Label:
	var label := BattleUI.display(text, font_size) if headline else BattleUI.label(text, font_size, BattleUI.MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(label)
	return label


func _button(text: String, id: StringName, action: Callable, style := &"QuietButton") -> Button:
	var control := BattleUI.button(text, action, style)
	control.name = id
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(control)
	BattleUI.motion_button(control)
	return control


func _focus_chain(controls: Array[Control]) -> void:
	for index in controls.size():
		var control := controls[index]
		control.focus_next = control.get_path_to(controls[(index + 1) % controls.size()])
		control.focus_previous = control.get_path_to(controls[posmod(index - 1, controls.size())])
		control.focus_neighbor_top = control.focus_previous
		control.focus_neighbor_bottom = control.focus_next
		control.focus_neighbor_left = NodePath(".")
		control.focus_neighbor_right = NodePath(".")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	queue_free()
	hide()
	PurchaseManager.end_gate(self)
	if _focus_before != null:
		var previous := _focus_before.get_ref() as Control
		if previous != null and previous.is_visible_in_tree():
			previous.grab_focus()
