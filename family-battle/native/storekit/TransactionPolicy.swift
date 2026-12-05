enum TransactionPolicy {
    static let bundleID = "com.roger.familybattle"
    static let productID = "com.roger.familybattle.fullgame"

    static func accepts(verified: Bool, bundle: String, product: String,
                        nonConsumable: Bool, environment: String, allowLocal: Bool) -> Bool {
        guard verified, bundle == bundleID, product == productID, nonConsumable else { return false }
        switch environment {
        case "Production", "Sandbox": return true
        case "Xcode": return allowLocal
        default: return false
        }
    }
}
