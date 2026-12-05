class_name PurchaseProvider
extends RefCounted
## Platform adapters report verified ownership separately from operation outcomes.

enum Entitlement { UNKNOWN, FREE, FULL_GAME }
enum ProductStatus { LOADING, AVAILABLE, UNAVAILABLE }
enum Operation { NONE, PURCHASE, RESTORE }
enum Outcome { SUCCESS, CANCELLED, PENDING, FAILED, UNAVAILABLE, NOTHING_TO_RESTORE }

signal product_changed(status: ProductStatus, localized_price: String)
signal entitlement_changed(state: Entitlement)
signal pending_changed(is_pending: bool)
signal operation_finished(request_id: int, outcome: Outcome)


func load_product(_product_id: String) -> void:
	product_changed.emit(ProductStatus.UNAVAILABLE, "")


func refresh_entitlement() -> void:
	pass


func purchase(_product_id: String, request_id: int) -> void:
	operation_finished.emit(request_id, Outcome.UNAVAILABLE)


func restore(request_id: int) -> void:
	operation_finished.emit(request_id, Outcome.UNAVAILABLE)


func start() -> void:
	pass


func stop() -> void:
	pass


func poll() -> void:
	pass
