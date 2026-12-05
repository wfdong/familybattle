import Foundation
import StoreKit

// The engine reads this process-local queue on its own thread.
private final class Mailbox: @unchecked Sendable {
    private let lock = NSLock()
    private var events: [[String: Any]] = []

    func send(_ event: [String: Any]) {
        lock.lock()
        defer { lock.unlock() }
        events.append(event)
    }

    func drain() -> UnsafeMutablePointer<CChar>? {
        lock.lock()
        let batch = events
        events.removeAll(keepingCapacity: true)
        lock.unlock()
        guard !batch.isEmpty,
              let data = try? JSONSerialization.data(withJSONObject: batch),
              let json = String(data: data, encoding: .utf8) else { return nil }
        return strdup(json)
    }
}

private let mailbox = Mailbox()

@MainActor
private final class StoreBridge {
    static let shared = StoreBridge()
    private static let productID = TransactionPolicy.productID
    private var product: Product?
    private var listener: Task<Void, Never>?
    private var unfinished: Task<Void, Never>?
    private var generation: Int64 = 0
    private var ownerRevision: UInt64 = 0
    private var snapshotSerial: UInt64 = 0
    private var operation: Int64?
    private var priceRequest = false
    private var nextTicket: Int64 = 0
    private var deliveries: [Int64: Transaction] = [:]
    private var delivering = Set<String>()
    private var revoked = Set<UInt64>()

    func command(_ command: Int64, _ value: Int64) {
        switch command {
        case 0: start()
        case 1: loadPrice()
        case 2: Task { await refresh(generation) }
        case 3: transact(value, restore: false)
        case 4: transact(value, restore: true)
        case 5: acknowledge(value)
        case 6: stop()
        default: break
        }
    }

    private func start() {
        guard listener == nil else { return }
        generation += 1
        let token = generation
        listener = Task { [weak self] in
            for await update in Transaction.updates {
                guard !Task.isCancelled, let self else { return }
                await self.deliver(update, token)
            }
        }
        unfinished = Task { [weak self] in
            for await update in Transaction.unfinished {
                guard !Task.isCancelled, let self else { return }
                await self.deliver(update, token)
            }
        }
    }

    private func stop() {
        generation += 1
        listener?.cancel()
        unfinished?.cancel()
        listener = nil
        unfinished = nil
        operation = nil
        priceRequest = false
        product = nil
        deliveries.removeAll()
        delivering.removeAll()
        revoked.removeAll()
        if let discarded = mailbox.drain() { free(discarded) }
    }

    private func loadPrice() {
        guard listener != nil, !priceRequest else { return }
        priceRequest = true
        let token = generation
        Task {
            let candidate = try? await Product.products(for: [Self.productID]).first {
                $0.id == Self.productID && $0.type == .nonConsumable
            }
            guard token == generation else { return }
            priceRequest = false
            product = candidate
            mailbox.send(["event": "price", "price": candidate?.displayPrice ?? ""])
        }
    }

    // StoreKit keeps its signed transaction history locally. An unverifiable
    // matching result is inconclusive, while an empty current list means free.
    private func ownership() async -> String {
        var unverified = false
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if accepts(transaction) && transaction.revocationDate == nil
                    && !revoked.contains(transaction.id) { return "owned" }
            case .unverified(let transaction, _):
                if matches(transaction) { unverified = true }
            }
        }
        return unverified ? "unknown" : "absent"
    }

    @discardableResult
    private func refresh(_ token: Int64) async -> String {
        guard token == generation, listener != nil else { return "unknown" }
        snapshotSerial += 1
        let serial = snapshotSerial
        let status = await settledOwnership(token)
        if token == generation, serial == snapshotSerial {
            mailbox.send(["event": "entitlement", "state": status])
        }
        return status
    }

    private func settledOwnership(_ token: Int64) async -> String {
        while token == generation, listener != nil {
            let revision = ownerRevision
            let status = await ownership()
            if token == generation, revision == ownerRevision { return status }
        }
        return "unknown"
    }

    private func matches(_ transaction: Transaction) -> Bool {
        transaction.appBundleID == TransactionPolicy.bundleID && transaction.productID == Self.productID
            && transaction.productType == .nonConsumable
    }

    private func accepts(_ transaction: Transaction) -> Bool {
        let environment: String
        if #available(iOS 16.0, macOS 13.0, *) {
            environment = transaction.environment.rawValue
        } else {
            environment = transaction.environmentStringRepresentation
        }
        #if FAMILY_LOCAL_STOREKIT
        let allowLocal = true
        #else
        let allowLocal = false
        #endif
        // Callers must first unwrap a verified StoreKit result.
        return TransactionPolicy.accepts(verified: true, bundle: transaction.appBundleID,
            product: transaction.productID, nonConsumable: transaction.productType == .nonConsumable,
            environment: environment, allowLocal: allowLocal)
    }

    private func deliver(_ result: VerificationResult<Transaction>, _ token: Int64) async {
        guard token == generation, listener != nil, case .verified(let transaction) = result,
              accepts(transaction), !revoked.contains(transaction.id) || transaction.revocationDate != nil,
              delivering.insert(deliveryKey(transaction)).inserted else { return }
        ownerRevision += 1
        nextTicket += 1
        let ticket = nextTicket
        deliveries[ticket] = transaction
        if transaction.revocationDate != nil {
            revoked.insert(transaction.id)
            let ownershipAfterRevocation = await settledOwnership(token)
            guard token == generation else { return }
            mailbox.send(["event": "transaction", "state": ownershipAfterRevocation == "owned" ? "owned" : "revoked",
                          "product": Self.productID, "ticket": ticket])
        } else if !revoked.contains(transaction.id) {
            mailbox.send(["event": "transaction", "state": "owned", "product": Self.productID, "ticket": ticket])
        }
    }

    private func deliveryKey(_ transaction: Transaction) -> String {
        "\(transaction.id):\(transaction.revocationDate != nil)"
    }

    private func acknowledge(_ ticket: Int64) {
        guard let transaction = deliveries.removeValue(forKey: ticket) else { return }
        let token = generation
        Task {
            await transaction.finish()
            if token == generation { delivering.remove(deliveryKey(transaction)) }
        }
    }

    private func transact(_ request: Int64, restore: Bool) {
        guard listener != nil, operation == nil else {
            mailbox.send(["event": "operation", "request": request, "outcome": "unavailable"])
            return
        }
        let token = generation
        operation = request
        Task {
            let outcome = restore ? await restorePurchase(token) : await purchase(token)
            guard token == generation else { return }
            operation = nil
            mailbox.send(["event": "operation", "request": request, "outcome": outcome])
        }
    }

    private func purchase(_ token: Int64) async -> String {
        guard let product, AppStore.canMakePayments else { return "unavailable" }
        do {
            switch try await product.purchase() {
            case .success(let result):
                guard case .verified(let transaction) = result, accepts(transaction),
                      transaction.revocationDate == nil, !revoked.contains(transaction.id) else { return "failed" }
                await deliver(result, token)
                return "success"
            case .pending: return "pending"
            case .userCancelled: return "cancelled"
            @unknown default: return "failed"
            }
        } catch {
            return outcome(for: error)
        }
    }

    private func restorePurchase(_ token: Int64) async -> String {
        do {
            try await AppStore.sync()
            switch await refresh(token) {
            case "owned": return "success"
            case "absent": return "nothing"
            default: return "unavailable"
            }
        } catch {
            return outcome(for: error)
        }
    }

    private func outcome(for error: Error) -> String {
        switch error {
        case StoreKitError.userCancelled: return "cancelled"
        case StoreKitError.networkError, StoreKitError.notAvailableInStorefront: return "unavailable"
        default: return "failed"
        }
    }
}

@_cdecl("family_store_command")
public func familyStoreCommand(_ command: Int64, _ value: Int64) {
    DispatchQueue.main.async { StoreBridge.shared.command(command, value) }
}

@_cdecl("family_store_drain")
public func familyStoreDrain() -> UnsafeMutablePointer<CChar>? {
    mailbox.drain()
}
