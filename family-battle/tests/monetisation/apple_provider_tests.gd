extends RefCounted

const Apple := preload("res://core/monetisation/apple_purchase_provider.gd")
const Store := preload("res://core/monetisation/purchase_provider.gd")


class BridgeFixture extends RefCounted:
	var commands: Array[Vector2i] = []
	var incoming: Array[Dictionary] = []

	func send(command: int, value: int) -> void:
		commands.append(Vector2i(command, value))

	func drain() -> String:
		var reply := JSON.stringify(incoming)
		incoming.clear()
		return reply


static func run(tree: SceneTree, check: Callable) -> void:
	var bridge := BridgeFixture.new()
	var provider := Apple.new(bridge.send, bridge.drain)
	PurchaseManager.install_debug_provider(provider)
	provider.start()
	check.call("Apple provider attaches once and requests current ownership",
		bridge.commands.count(Vector2i(Apple.Command.START, 0)) == 1
		and bridge.commands.has(Vector2i(Apple.Command.REFRESH, 0)))
	check.call("Apple provider starts free with no local purchase flag",
		PurchaseManager.entitlement == Store.Entitlement.UNKNOWN and PurchaseManager.can_access_game(&"tap_battle")
		and not PurchaseManager.can_access_game(&"sumo_battle"))
	AppState.application_focused = true
	AppState.application_suspended = false
	SceneRouter.show_main_menu()
	await tree.process_frame
	await tree.process_frame
	SceneRouter.request_purchase()
	var panel := tree.current_scene.get_node("PurchasePanel") as PurchasePanel
	var equation := PurchaseManager.gate_problem(panel)
	check.call("Native purchase still requires an authorized current parental gate",
		not PurchaseManager.begin_operation(panel, Store.Operation.PURCHASE))
	(panel.find_child("GateAnswer", true, false) as LineEdit).text = str(equation.x + equation.y)
	(panel.find_child("SubmitGate", true, false) as Button).pressed.emit()
	var buy := panel.find_child("BuyFullGame", true, false) as Button
	check.call("Apple product request waits for localized StoreKit details",
		buy.disabled and bridge.commands.has(Vector2i(Apple.Command.PRICE, 0)))
	var authorized_until := PurchaseManager._authorized_until
	PurchaseManager._authorized_until = Time.get_ticks_usec() - 1
	check.call("An expired grown-up authorization cannot start an interactive restore",
		not PurchaseManager.begin_operation(panel, Store.Operation.RESTORE))
	PurchaseManager._authorized_until = authorized_until
	_push(bridge, provider, {"event": "price", "price": true})
	check.call("Malformed native price cannot be rendered as a localized price",
		buy.disabled and PurchaseManager.localized_price.is_empty())
	_push(bridge, provider, {"event": "price", "price": ""})
	check.call("Unavailable Apple product has no price and leaves Restore usable",
		buy.disabled and PurchaseManager.localized_price.is_empty()
		and not (panel.find_child("RestorePurchases", true, false) as Button).disabled)
	_push(bridge, provider, {"event": "price", "price": "2,99 €"})
	check.call("Apple localized display price reaches the paywall without formatting",
		not buy.disabled and buy.text.ends_with("2,99 €"))
	check.call("Duplicate Buy produces only one native purchase while in progress",
		PurchaseManager.begin_operation(panel, Store.Operation.PURCHASE)
		and not PurchaseManager.begin_operation(panel, Store.Operation.PURCHASE))
	var pending_request := _request(bridge)
	_operation(bridge, provider, pending_request, "pending")
	check.call("Apple pending leaves Free Edition and disables another Buy",
		PurchaseManager.purchase_pending and buy.disabled and not PurchaseManager.can_access_game(&"reaction_battle"))
	_push(bridge, provider, {"event": "transaction", "product": FullGameProduct.ID, "state": "revoked", "ticket": 7})
	check.call("An unrelated old revocation cannot clear the current pending approval",
		PurchaseManager.purchase_pending and buy.disabled)
	for message: Dictionary in [
		{"event": "transaction", "product": "another.product", "state": "owned", "ticket": 1},
		{"event": "transaction", "product": FullGameProduct.ID, "state": "unverified", "ticket": 2},
		{"event": "transaction", "product": FullGameProduct.ID, "state": "owned", "ticket": "corrupt"},
	]:
		_push(bridge, provider, message)
	check.call("Incorrect product, unverified decision and malformed ticket confer no access or finish",
		not PurchaseManager.can_access_game(&"sumo_battle") and bridge.commands.filter(
			func(command: Vector2i) -> bool: return command.x == Apple.Command.ACKNOWLEDGE
			) == [Vector2i(Apple.Command.ACKNOWLEDGE, 7)])
	PurchaseManager.begin_operation(panel, Store.Operation.RESTORE)
	_operation(bridge, provider, _request(bridge), "cancelled")
	check.call("Apple restore cancellation leaves prior pending purchase and free play intact",
		PurchaseManager.last_outcome == Store.Outcome.CANCELLED and PurchaseManager.purchase_pending
		and PurchaseManager.can_access_game(&"air_hockey"))
	panel.close()
	await tree.process_frame
	SceneRouter.show_settings()
	await tree.process_frame
	await tree.process_frame
	var changes: Array[int] = []
	var observe := func() -> void: changes.append(PurchaseManager.entitlement)
	PurchaseManager.entitlement_updated.connect(observe)
	var valid := {"event": "transaction", "product": FullGameProduct.ID, "state": "owned", "ticket": 3}
	_push(bridge, provider, valid)
	_push(bridge, provider, valid)
	check.call("Approved transaction after dismissal and scene change delivers access only once",
		PurchaseManager.can_access_cup(TournamentConfig.Cup.GRAND) and not PurchaseManager.purchase_pending
		and changes == [Store.Entitlement.FULL_GAME]
		and bridge.commands.has(Vector2i(Apple.Command.ACKNOWLEDGE, 3))
		and not (tree.current_scene.find_child("UnlockFullGame", true, false) as Button).visible)
	_push(bridge, provider, {"event": "entitlement", "state": "unknown"})
	_push(bridge, provider, {"event": "price", "price": ""})
	check.call("Inconclusive Apple verification and missing price retain existing ownership",
		PurchaseManager.can_access_game(&"reaction_battle"))
	_push(bridge, provider, {"event": "transaction", "product": FullGameProduct.ID, "state": "revoked", "ticket": 4})
	check.call("Apple revocation removes access and is acknowledged after delivery",
		not PurchaseManager.can_access_game(&"reaction_battle") and changes.back() == Store.Entitlement.FREE
		and bridge.commands.has(Vector2i(Apple.Command.ACKNOWLEDGE, 4)))
	_push(bridge, provider, {"event": "entitlement", "state": "owned"})
	check.call("A fresh Apple current entitlement from StoreKit restores access without price or purchase callback",
		PurchaseManager.can_access_game(&"reaction_battle"))
	_push(bridge, provider, {"event": "entitlement", "state": "absent"})
	check.call("Confirmed absence, including a settled Apple Account switch, is distinct from an inconclusive scan",
		PurchaseManager.entitlement == Store.Entitlement.FREE)
	PurchaseManager.entitlement_updated.disconnect(observe)
	PurchaseManager.reset_debug_provider()
	provider.stop()
	_push(bridge, provider, valid)
	check.call("Detaching Apple stops one listener and late events cannot affect fallback",
		bridge.commands.count(Vector2i(Apple.Command.STOP, 0)) == 1 and not PurchaseManager.can_access_game(&"sumo_battle"))


static func _request(bridge: BridgeFixture) -> int:
	return bridge.commands.back().y


static func _operation(bridge: BridgeFixture, provider: PurchaseProvider, request: int, outcome: String) -> void:
	_push(bridge, provider, {"event": "operation", "request": request, "outcome": outcome})


static func _push(bridge: BridgeFixture, provider: PurchaseProvider, event: Dictionary) -> void:
	bridge.incoming.append(event)
	provider.poll()
