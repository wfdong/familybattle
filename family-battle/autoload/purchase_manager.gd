extends Node
## The shipping fallback never issues ownership and never loads a test fixture.

const Store := preload("res://core/monetisation/purchase_provider.gd")
const AppleProvider := preload("res://core/monetisation/apple_purchase_provider.gd")
const MISSING_REQUEST := -1
const RETRY_DELAY_USEC := 5_000_000
const GATE_AUTHORIZATION_SECONDS := 300.0
const MOCK_PATH := "res://tests/monetisation/mock_purchase_provider.gd"

signal state_changed
signal entitlement_updated
signal gate_cleared

var entitlement: Store.Entitlement:
	get:
		return _entitlement
var product_status := Store.ProductStatus.UNAVAILABLE
var localized_price := ""
var operation := Store.Operation.NONE
var last_outcome := -1
var purchase_pending := false
var simulated: bool:
	get:
		return _simulated

var _provider: PurchaseProvider
var _entitlement := Store.Entitlement.UNKNOWN
var _simulated := false
var _request_id := 0
var _active_request := MISSING_REQUEST
var _gate_owner: WeakRef
var _challenge: ParentalChallenge
var _authorized_until := 0
var _retry_at := 0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.randomize()
	var provider := PurchaseProvider.new()
	if OS.get_name() == "iOS" and ClassDB.class_exists(AppleProvider.NATIVE_CLASS):
		provider = AppleProvider.new()
	_attach_provider(provider, false)
	if OS.get_name() != "iOS" and OS.is_debug_build() and "--mock-store" in OS.get_cmdline_user_args() and ResourceLoader.exists(MOCK_PATH):
		var fixture := load(MOCK_PATH) as Script
		if fixture != null:
			install_debug_provider(fixture.new() as PurchaseProvider)
	_provider.refresh_entitlement()


func can_access_game(game: StringName) -> bool:
	return AccessPolicy.can_access_game(game, AppState.registry, entitlement)


func can_access_game_mode(game: StringName, mode: GameMode.Kind) -> bool:
	return AccessPolicy.can_access_game_mode(game, mode, AppState.registry, entitlement)


func can_access_cup(cup: int) -> bool:
	return AccessPolicy.can_access_cup(cup, entitlement)


func can_resume_tournament(cup: TournamentSession) -> bool:
	return AccessPolicy.can_resume_tournament(cup, AppState.registry, entitlement)


func tournament_sequence(config: TournamentConfig, registry: GameRegistry,
		random: RandomNumberGenerator) -> PackedStringArray:
	if config == null or not config.valid():
		return PackedStringArray()
	var eligible := AccessPolicy.eligible_tournament_games(config.cup, config.mode, registry, entitlement)
	return config.sequence(eligible, random)


func install_debug_provider(provider: PurchaseProvider) -> bool:
	if not OS.is_debug_build() or provider == null:
		return false
	_attach_provider(provider, true)
	_provider.refresh_entitlement()
	return true


func reset_debug_provider() -> void:
	if OS.is_debug_build():
		_attach_provider(PurchaseProvider.new(), false)


func _attach_provider(provider: PurchaseProvider, mock: bool) -> void:
	if _provider != null:
		_provider.product_changed.disconnect(_on_product)
		_provider.entitlement_changed.disconnect(_on_entitlement)
		_provider.pending_changed.disconnect(_on_pending)
		_provider.operation_finished.disconnect(_on_operation)
		_provider.stop()
	_provider = provider
	_simulated = mock
	_active_request = MISSING_REQUEST
	operation = Store.Operation.NONE
	last_outcome = -1
	purchase_pending = false
	localized_price = ""
	product_status = Store.ProductStatus.UNAVAILABLE
	_clear_gate()
	_provider.product_changed.connect(_on_product)
	_provider.entitlement_changed.connect(_on_entitlement)
	_provider.pending_changed.connect(_on_pending)
	_provider.operation_finished.connect(_on_operation)
	_entitlement = Store.Entitlement.UNKNOWN
	_provider.start()
	set_process(_provider is AppleProvider)
	entitlement_updated.emit()
	state_changed.emit()


func _process(_delta: float) -> void:
	_provider.poll()


func _exit_tree() -> void:
	if _provider != null:
		_provider.stop()


func begin_gate(owner: Control) -> Vector2i:
	if not _valid_owner(owner):
		return Vector2i.ZERO
	_gate_owner = weakref(owner)
	_authorized_until = 0
	_challenge = ParentalChallenge.new(_random)
	return Vector2i(_challenge.left, _challenge.right)


func retry_waiting() -> bool:
	return Time.get_ticks_usec() < _retry_at


func answer_gate(owner: Control, answer: String) -> bool:
	if not _owns_gate(owner) or _challenge == null or retry_waiting():
		return false
	if _challenge.check(answer):
		_authorized_until = Time.get_ticks_usec() + int(GATE_AUTHORIZATION_SECONDS * 1_000_000)
		_challenge = null
		return true
	if _challenge.spent():
		_retry_at = Time.get_ticks_usec() + RETRY_DELAY_USEC
		begin_gate(owner)
		state_changed.emit()
	return false


func gate_problem(owner: Control) -> Vector2i:
	if _owns_gate(owner) and _challenge != null:
		return Vector2i(_challenge.left, _challenge.right)
	return Vector2i.ZERO


func has_gate_access(owner: Control) -> bool:
	return _authorized_until > Time.get_ticks_usec() and _owns_gate(owner) and AudioManager.active()


func end_gate(owner: Control) -> void:
	if _gate_owner != null and _gate_owner.get_ref() == owner:
		_clear_gate()


func load_product(owner: Control) -> void:
	if not has_gate_access(owner):
		return
	localized_price = ""
	product_status = Store.ProductStatus.LOADING
	state_changed.emit()
	_provider.load_product(FullGameProduct.ID)


func begin_operation(owner: Control, kind: Store.Operation) -> bool:
	if not has_gate_access(owner) or operation != Store.Operation.NONE:
		return false
	if kind == Store.Operation.PURCHASE:
		if entitlement == Store.Entitlement.FULL_GAME or product_status != Store.ProductStatus.AVAILABLE \
				or localized_price.is_empty() or purchase_pending:
			return false
	elif kind != Store.Operation.RESTORE:
		return false
	operation = kind
	last_outcome = -1
	_request_id += 1
	_active_request = _request_id
	state_changed.emit()
	if kind == Store.Operation.PURCHASE:
		_provider.purchase(FullGameProduct.ID, _active_request)
	else:
		_provider.restore(_active_request)
	return true


func _valid_owner(owner: Control) -> bool:
	return owner != null and owner.is_inside_tree() and owner.get_parent() == get_tree().current_scene


func _owns_gate(owner: Control) -> bool:
	return _valid_owner(owner) and _gate_owner != null and _gate_owner.get_ref() == owner


func _clear_gate() -> void:
	var had_gate := _gate_owner != null
	_gate_owner = null
	_authorized_until = 0
	_challenge = null
	if had_gate:
		gate_cleared.emit()


func _on_product(status: Store.ProductStatus, price: String) -> void:
	if status == Store.ProductStatus.AVAILABLE and price.strip_edges().is_empty():
		status = Store.ProductStatus.UNAVAILABLE
	product_status = status
	localized_price = price if status == Store.ProductStatus.AVAILABLE else ""
	state_changed.emit()


func _on_entitlement(state: Store.Entitlement) -> void:
	# An inconclusive refresh must not revoke ownership. Verified revocation is FREE.
	if state == Store.Entitlement.UNKNOWN or state == _entitlement:
		return
	_entitlement = state
	if state == Store.Entitlement.FULL_GAME:
		purchase_pending = false
	last_outcome = -1
	entitlement_updated.emit()
	state_changed.emit()


func _on_operation(request_id: int, outcome: Store.Outcome) -> void:
	if request_id != _active_request:
		return
	_active_request = MISSING_REQUEST
	if operation == Store.Operation.PURCHASE and outcome == Store.Outcome.PENDING \
			and entitlement != Store.Entitlement.FULL_GAME:
		purchase_pending = true
	operation = Store.Operation.NONE
	last_outcome = outcome
	state_changed.emit()


func _on_pending(is_pending: bool) -> void:
	purchase_pending = is_pending
	if not is_pending and last_outcome == Store.Outcome.PENDING:
		last_outcome = -1
	state_changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_gate()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _provider != null:
			_provider.refresh_entitlement()
