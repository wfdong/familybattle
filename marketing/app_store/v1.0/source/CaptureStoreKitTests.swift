import StoreKit
import StoreKitTest
import XCTest

final class LocalStoreKitTests: XCTestCase {
    @available(iOS 17.0, *)
    @MainActor
    func testCaptureLocalOffer() async throws {
        let file = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "FamilyBattle", withExtension: "storekit"))
        let session = try SKTestSession(contentsOf: file)
        session.disableDialogs = true
        session.clearTransactions()
        defer { session.clearTransactions() }

        let productID = "com.roger.familybattle.fullgame"
        let products = try await Product.products(for: [productID])
        let product = try XCTUnwrap(products.first)
        XCTAssertEqual(product.id, productID)
        XCTAssertEqual(product.type, .nonConsumable)
        let offerCaptured = await marker("buy-ready")
        XCTAssertTrue(offerCaptured, "The app did not capture its unmodified local StoreKit paywall")
        guard offerCaptured else { return }
        // This creates a transaction in SKTestSession only. It never opens a real purchase sheet.
        let transaction = try await session.buyProduct(identifier: productID)
        XCTAssertEqual(transaction.environment, .xcode)
        let fullCaptured = await marker("capture-done")
        XCTAssertTrue(fullCaptured, "The app did not capture verified local ownership")
    }

    @available(iOS 17.0, *)
    @MainActor
    private func marker(_ name: String) async -> Bool {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        for _ in 0..<300 {
            for folder in ["Documents", "Library"] {
                guard let files = FileManager.default.enumerator(at: home.appendingPathComponent(folder),
                    includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { continue }
                for case let file as URL in files where file.lastPathComponent == name {
                    if file.deletingLastPathComponent().lastPathComponent == "family-marketing-captures" {
                        return true
                    }
                }
            }
            try? await Task.sleep(for: .milliseconds(300))
        }
        return false
    }
}
