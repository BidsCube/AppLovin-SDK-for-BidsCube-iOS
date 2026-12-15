import Foundation

/// Resolves privacy signals for SSP requests.
/// Explicit `SDKConfig` values override IAB keys in `UserDefaults.standard`.
/// TCF and US Privacy strings are never invented here.
enum ConsentManager {
    static let gdprAppliesKey = "IABTCF_gdprApplies"
    static let tcStringKey = "IABTCF_TCString"
    static let usPrivacyKey = "IABUSPrivacy_String"

    static func gdprApplies() -> String? {
        iabFlag(gdprAppliesKey)
    }

    static func tcString() -> String? {
        if let explicit = trimmed(BidscubeSDK.getConfiguration()?.gdprConsent) {
            return explicit
        }
        return trimmed(UserDefaults.standard.string(forKey: tcStringKey))
    }

    static func usPrivacyString() -> String? {
        if let explicit = trimmed(BidscubeSDK.getConfiguration()?.usPrivacy) {
            return explicit
        }
        return trimmed(UserDefaults.standard.string(forKey: usPrivacyKey))
    }

    static func hasUserConsent() -> Bool? {
        BidscubeSDK.getConfiguration()?.hasUserConsent
    }

    static func doNotSell() -> Bool? {
        BidscubeSDK.getConfiguration()?.doNotSell
    }

    static func isAgeRestrictedUser() -> Bool? {
        BidscubeSDK.getConfiguration()?.isAgeRestrictedUser
    }

    /// `1` or `0` only when MAX (or the publisher) set an age-restricted flag.
    static func coppaValue() -> String? {
        guard let restricted = isAgeRestrictedUser() else { return nil }
        return restricted ? "1" : "0"
    }

    static func shouldLimitTracking() -> Bool {
        if isAgeRestrictedUser() == true { return true }
        if doNotSell() == true { return true }
        if hasUserConsent() == false { return true }
        if usPrivacyOptsOutOfSale(usPrivacyString()) { return true }
        if !DeviceInfo.isTrackingEnabled { return true }
        return false
    }

    static func usPrivacyOptsOutOfSale(_ value: String?) -> Bool {
        guard let value else { return false }
        let chars = Array(value)
        guard chars.count >= 3 else { return false }
        return chars[2] == "Y"
    }

    private static func iabFlag(_ key: String) -> String? {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: key) != nil else { return nil }
        if let number = defaults.object(forKey: key) as? NSNumber {
            return number.intValue == 0 ? "0" : "1"
        }
        guard let text = trimmed(defaults.string(forKey: key)) else { return nil }
        switch text.lowercased() {
        case "1", "true", "yes": return "1"
        case "0", "false", "no": return "0"
        default: return nil
        }
    }

    private static func trimmed(_ value: String?) -> String? {
        guard let value else { return nil }
        let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? nil : text
    }
}
