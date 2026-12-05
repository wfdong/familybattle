extends PurchaseProvider
## Debug/test fixture. The production resource pack excludes this directory.

var verified := Entitlement.FREE
var next_purchase := Outcome.SUCCESS
var next_restore := Outcome.SUCCESS
var offline := false
var available := true
var deferred := false
var defer_product := false
var verify_success := true
var purchase_count := 0
var restore_count := 0
var _held_request := -1
var _held_outcome: Outcome


func load_product(_product_id: String) -> void:
	if defer_product:
		return
	var ready := available and not offline
	product_changed.emit(ProductStatus.AVAILABLE if ready else ProductStatus.UNAVAILABLE,
		"A$2.99" if ready else "")


func refresh_entitlement() -> void:
	entitlement_changed.emit(Entitlement.UNKNOWN if offline else verified)


func purchase(product_id: String, request_id: int) -> void:
	purchase_count += 1
	var accepted := product_id == FullGameProduct.ID and not offline and available
	_deliver(request_id, next_purchase if accepted else Outcome.UNAVAILABLE)


func restore(request_id: int) -> void:
	restore_count += 1
	_deliver(request_id, next_restore if not offline else Outcome.UNAVAILABLE)


func release_operation() -> void:
	if _held_request >= 0:
		var request := _held_request
		_held_request = -1
		_finish(request, _held_outcome)


func resolve_pending() -> void:
	verified = Entitlement.FULL_GAME
	pending_changed.emit(false)
	refresh_entitlement()


func revoke() -> void:
	verified = Entitlement.FREE
	pending_changed.emit(false)
	entitlement_changed.emit(verified)


func _deliver(request_id: int, outcome: Outcome) -> void:
	if deferred:
		_held_request = request_id
		_held_outcome = outcome
	else:
		_finish(request_id, outcome)


func _finish(request_id: int, outcome: Outcome) -> void:
	if outcome == Outcome.SUCCESS and verify_success:
		resolve_pending()
	operation_finished.emit(request_id, outcome)
