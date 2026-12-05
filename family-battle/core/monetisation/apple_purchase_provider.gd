extends PurchaseProvider
## Receives verified decisions from the native bridge on the Godot thread.

const NATIVE_CLASS := &"FamilyBattleStoreKit"
enum Command { START, PRICE, REFRESH, PURCHASE, RESTORE, ACKNOWLEDGE, STOP }
const OUTCOMES := {
	"success": Outcome.SUCCESS, "cancelled": Outcome.CANCELLED, "pending": Outcome.PENDING,
	"failed": Outcome.FAILED, "unavailable": Outcome.UNAVAILABLE, "nothing": Outcome.NOTHING_TO_RESTORE,
}

var _send: Callable
var _read: Callable
var _started := false


func _init(send := Callable(), read := Callable()) -> void:
	_send = send if send.is_valid() else _dispatch
	_read = read if read.is_valid() else _drain


func start() -> void:
	if not _started:
		_started = true
		_send.call(Command.START, 0)


func stop() -> void:
	if _started:
		_started = false
		_send.call(Command.STOP, 0)


func load_product(product_id: String) -> void:
	if product_id == FullGameProduct.ID and _started:
		_send.call(Command.PRICE, 0)
	else:
		super.load_product(product_id)


func refresh_entitlement() -> void:
	if _started:
		_send.call(Command.REFRESH, 0)


func purchase(product_id: String, request_id: int) -> void:
	if product_id == FullGameProduct.ID and _started:
		_send.call(Command.PURCHASE, request_id)
	else:
		super.purchase(product_id, request_id)


func restore(request_id: int) -> void:
	if _started:
		_send.call(Command.RESTORE, request_id)
	else:
		super.restore(request_id)


func poll() -> void:
	if not _started:
		return
	var json: String = _read.call()
	if json.is_empty():
		return
	var batch: Variant = JSON.parse_string(json)
	if not batch is Array:
		return
	for message: Variant in batch:
		if not _started:
			break
		if message is Dictionary:
			_receive(message)


func _receive(message: Dictionary) -> void:
	match message.get("event"):
		"price":
			var value: Variant = message.get("price")
			var price: String = value.strip_edges() if value is String else ""
			product_changed.emit(ProductStatus.UNAVAILABLE if price.is_empty() else ProductStatus.AVAILABLE, price)
		"entitlement":
			var state: Variant = message.get("state")
			_report_entitlement(state if state is String else "")
		"transaction":
			if message.get("product") != FullGameProduct.ID or message.get("state") not in ["owned", "revoked"]:
				return
			var ticket: Variant = message.get("ticket")
			if not ticket is float or ticket <= 0 or ticket != floor(ticket):
				return
			_report_entitlement(message.state)
			if message.state == "owned":
				pending_changed.emit(false)
			_send.call(Command.ACKNOWLEDGE, int(ticket))
		"operation":
			var request: Variant = message.get("request")
			if request is float and request > 0 and request == floor(request):
				operation_finished.emit(int(request), OUTCOMES.get(message.get("outcome"), Outcome.FAILED))


func _report_entitlement(state: String) -> void:
	match state:
		"owned":
			entitlement_changed.emit(Entitlement.FULL_GAME)
		"absent", "revoked":
			entitlement_changed.emit(Entitlement.FREE)
		_:
			entitlement_changed.emit(Entitlement.UNKNOWN)


func _dispatch(command: int, value: int) -> void:
	ClassDB.class_call_static(NATIVE_CLASS, &"dispatch", command, value)


func _drain() -> String:
	return ClassDB.class_call_static(NATIVE_CLASS, &"drain")
