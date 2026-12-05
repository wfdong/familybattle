import Foundation

@main
enum TransactionPolicyChecks {
    static func main() {
        let product = "com.roger.familybattle.fullgame"
        let bundle = "com.roger.familybattle"
        var count = 0
        func check(_ description: String, _ condition: Bool) {
            guard condition else {
                print("FAIL \(description)")
                exit(1)
            }
            count += 1
            print("PASS \(description)")
        }
        func accepts(_ environment: String, local: Bool = false, verified: Bool = true,
                     productID: String = product, bundleID: String = bundle,
                     nonConsumable: Bool = true) -> Bool {
            TransactionPolicy.accepts(verified: verified, bundle: bundleID, product: productID,
                nonConsumable: nonConsumable, environment: environment, allowLocal: local)
        }
        check("Production and Sandbox StoreKit verification are usable in Release",
              accepts("Production") && accepts("Sandbox"))
        check("Xcode local transactions are permitted in Debug only", accepts("Xcode", local: true) && !accepts("Xcode"))
        check("Unverified transaction is rejected even in Debug", !accepts("Xcode", local: true, verified: false))
        check("Incorrect product and bundle are rejected",
              !accepts("Production", productID: "wrong") && !accepts("Production", bundleID: "wrong"))
        check("A consumable cannot deliver this entitlement", !accepts("Sandbox", nonConsumable: false))
        check("Unknown and missing StoreKit environments are rejected", !accepts("unknown") && !accepts(""))
        print("NATIVE POLICY SUMMARY: \(count) passed, 0 failed")
    }
}
