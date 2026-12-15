import Foundation
import UIKit

public final class SDKConfig {
    public let enableLogging: Bool
    public let enableDebugMode: Bool
    public let defaultAdTimeoutMs: Int
    public let defaultAdPosition: AdPosition
    public let adRequestAuthority: String
    public let videoPlayerType: BidscubeVideoPlayerType
    public let customVideoPlayerFactory: (any BidscubeCustomVideoPlayerFactory)?
    public let enableSKAdNetwork: Bool
    public let skAdNetworkId: String?
    public let skAdNetworkConversionValue: Int
    /// Optional publisher user id; sent as `user_id` on SSP ad requests when set.
    public let userId: String?
    /// When `true`, fullscreen video closes immediately after linear playback ends or is skipped.
    /// Default is `false` (keep ad open for companion / last frame / manual close).
    public let autoClose: Bool
    /// Explicit GDPR consent. `nil` leaves `IABTCF_*` in UserDefaults in effect.
    public internal(set) var hasUserConsent: Bool?
    /// Explicit TCF string. `nil` lets `ConsentManager` read `IABTCF_TCString`.
    public internal(set) var gdprConsent: String?
    /// Explicit US "do not sell". `nil` leaves `IABUSPrivacy_String` in effect.
    public internal(set) var doNotSell: Bool?
    /// Explicit US Privacy string. `nil` lets `ConsentManager` read `IABUSPrivacy_String`.
    public internal(set) var usPrivacy: String?
    /// Explicit COPPA / age-restricted user. `nil` means MAX did not set the flag.
    public internal(set) var isAgeRestrictedUser: Bool?

    public var baseURL: String {
        URLBuilder.baseURLString(from: adRequestAuthority)
    }

    private init(enableLogging: Bool,
                 enableDebugMode: Bool,
                 defaultAdTimeoutMs: Int,
                 defaultAdPosition: AdPosition,
                 adRequestAuthority: String,
                 videoPlayerType: BidscubeVideoPlayerType,
                 customVideoPlayerFactory: (any BidscubeCustomVideoPlayerFactory)?,
                 enableSKAdNetwork: Bool,
                 skAdNetworkId: String?,
                 skAdNetworkConversionValue: Int,
                 userId: String?,
                 autoClose: Bool,
                 hasUserConsent: Bool? = nil,
                 gdprConsent: String? = nil,
                 doNotSell: Bool? = nil,
                 usPrivacy: String? = nil,
                 isAgeRestrictedUser: Bool? = nil) {
        self.enableLogging = enableLogging
        self.enableDebugMode = enableDebugMode
        self.defaultAdTimeoutMs = defaultAdTimeoutMs
        self.defaultAdPosition = defaultAdPosition
        self.adRequestAuthority = URLBuilder.normalizedAdRequestAuthority(from: adRequestAuthority)
        self.videoPlayerType = videoPlayerType
        self.customVideoPlayerFactory = customVideoPlayerFactory
        self.enableSKAdNetwork = enableSKAdNetwork
        self.skAdNetworkId = skAdNetworkId
        self.skAdNetworkConversionValue = skAdNetworkConversionValue
        self.userId = Self.normalizeUserId(userId)
        self.autoClose = autoClose
        self.hasUserConsent = hasUserConsent
        self.gdprConsent = gdprConsent
        self.doNotSell = doNotSell
        self.usPrivacy = usPrivacy
        self.isAgeRestrictedUser = isAgeRestrictedUser
    }

    /// Returns a copy with updated logging flags, preserving privacy overrides.
    public func withLogging(enableLogging: Bool, enableDebugMode: Bool) -> SDKConfig {
        SDKConfig(
            enableLogging: enableLogging,
            enableDebugMode: enableDebugMode,
            defaultAdTimeoutMs: defaultAdTimeoutMs,
            defaultAdPosition: defaultAdPosition,
            adRequestAuthority: adRequestAuthority,
            videoPlayerType: videoPlayerType,
            customVideoPlayerFactory: customVideoPlayerFactory,
            enableSKAdNetwork: enableSKAdNetwork,
            skAdNetworkId: skAdNetworkId,
            skAdNetworkConversionValue: skAdNetworkConversionValue,
            userId: userId,
            autoClose: autoClose,
            hasUserConsent: hasUserConsent,
            gdprConsent: gdprConsent,
            doNotSell: doNotSell,
            usPrivacy: usPrivacy,
            isAgeRestrictedUser: isAgeRestrictedUser
        )
    }

    /// Returns a copy with an updated auto-close policy.
    public func withAutoClose(_ autoClose: Bool) -> SDKConfig {
        SDKConfig(
            enableLogging: enableLogging,
            enableDebugMode: enableDebugMode,
            defaultAdTimeoutMs: defaultAdTimeoutMs,
            defaultAdPosition: defaultAdPosition,
            adRequestAuthority: adRequestAuthority,
            videoPlayerType: videoPlayerType,
            customVideoPlayerFactory: customVideoPlayerFactory,
            enableSKAdNetwork: enableSKAdNetwork,
            skAdNetworkId: skAdNetworkId,
            skAdNetworkConversionValue: skAdNetworkConversionValue,
            userId: userId,
            autoClose: autoClose,
            hasUserConsent: hasUserConsent,
            gdprConsent: gdprConsent,
            doNotSell: doNotSell,
            usPrivacy: usPrivacy,
            isAgeRestrictedUser: isAgeRestrictedUser
        )
    }

    /// Returns a copy with an updated publisher user id.
    public func withUserId(_ userId: String?) -> SDKConfig {
        SDKConfig(
            enableLogging: enableLogging,
            enableDebugMode: enableDebugMode,
            defaultAdTimeoutMs: defaultAdTimeoutMs,
            defaultAdPosition: defaultAdPosition,
            adRequestAuthority: adRequestAuthority,
            videoPlayerType: videoPlayerType,
            customVideoPlayerFactory: customVideoPlayerFactory,
            enableSKAdNetwork: enableSKAdNetwork,
            skAdNetworkId: skAdNetworkId,
            skAdNetworkConversionValue: skAdNetworkConversionValue,
            userId: userId,
            autoClose: autoClose,
            hasUserConsent: hasUserConsent,
            gdprConsent: gdprConsent,
            doNotSell: doNotSell,
            usPrivacy: usPrivacy,
            isAgeRestrictedUser: isAgeRestrictedUser
        )
    }

    static func normalizeUserId(_ userId: String?) -> String? {
        guard let userId else { return nil }
        let trimmed = userId.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public final class Builder {
        private var enableLogging: Bool = false
        private var enableDebugMode: Bool = false
        private var defaultAdTimeoutMs: Int = 30000
        private var defaultAdPosition: AdPosition = .unknown
        private var adRequestAuthority: String = DeviceInfo.defaultAdRequestAuthority
        private var videoPlayerType: BidscubeVideoPlayerType = .ima
        private var customVideoPlayerFactory: (any BidscubeCustomVideoPlayerFactory)?
        private var enableSKAdNetwork: Bool = false
        private var skAdNetworkId: String? = nil
        private var skAdNetworkConversionValue: Int = 0
        private var userId: String? = nil
        private var autoClose: Bool = false
        private var hasUserConsent: Bool?
        private var gdprConsent: String?
        private var doNotSell: Bool?
        private var usPrivacy: String?
        private var isAgeRestrictedUser: Bool?

        public init() {}

        @discardableResult
        public func enableLogging(_ value: Bool) -> Builder {
            self.enableLogging = value
            return self
        }

        @discardableResult
        public func enableDebugMode(_ value: Bool) -> Builder {
            self.enableDebugMode = value
            return self
        }

        @discardableResult
        public func defaultAdTimeout(_ millis: Int) -> Builder {
            self.defaultAdTimeoutMs = millis
            return self
        }

        @discardableResult
        public func defaultAdPosition(_ position: AdPosition) -> Builder {
            self.defaultAdPosition = position
            return self
        }

        @discardableResult
        public func adRequestAuthority(_ authority: String?) -> Builder {
            self.adRequestAuthority = URLBuilder.normalizedAdRequestAuthority(from: authority)
            return self
        }

        @discardableResult
        public func videoPlayerType(_ value: BidscubeVideoPlayerType) -> Builder {
            self.videoPlayerType = value
            return self
        }

        @discardableResult
        public func customVideoPlayerFactory(_ factory: any BidscubeCustomVideoPlayerFactory) -> Builder {
            self.customVideoPlayerFactory = factory
            self.videoPlayerType = .custom
            return self
        }

        @discardableResult
        public func host(_ authority: String?) -> Builder {
            adRequestAuthority(authority)
        }

        @discardableResult
        public func baseURL(_ url: String) -> Builder {
            self.adRequestAuthority = URLBuilder.normalizedAdRequestAuthority(from: url)
            return self
        }

        @discardableResult
        public func enableSKAdNetwork(_ value: Bool) -> Builder {
            self.enableSKAdNetwork = value
            return self
        }

        @discardableResult
        public func skAdNetworkId(_ id: String?) -> Builder {
            self.skAdNetworkId = id
            return self
        }

        @discardableResult
        public func skAdNetworkConversionValue(_ value: Int) -> Builder {
            self.skAdNetworkConversionValue = max(0, min(value, 63))
            return self
        }

        /// Publisher user identifier for postback attribution. Sent as `user_id` on SSP ad requests.
        @discardableResult
        public func userId(_ userId: String?) -> Builder {
            self.userId = userId
            return self
        }

        /// When `true`, fullscreen video auto-closes after linear playback ends or is skipped.
        @discardableResult
        public func autoClose(_ value: Bool) -> Builder {
            self.autoClose = value
            return self
        }

        @discardableResult
        public func hasUserConsent(_ value: Bool?) -> Builder {
            self.hasUserConsent = value
            return self
        }

        @discardableResult
        public func gdprConsent(_ value: String?) -> Builder {
            self.gdprConsent = value
            return self
        }

        @discardableResult
        public func doNotSell(_ value: Bool?) -> Builder {
            self.doNotSell = value
            return self
        }

        @discardableResult
        public func usPrivacy(_ value: String?) -> Builder {
            self.usPrivacy = value
            return self
        }

        @discardableResult
        public func isAgeRestrictedUser(_ value: Bool?) -> Builder {
            self.isAgeRestrictedUser = value
            return self
        }
        

        public func build() -> SDKConfig {
            SDKConfig(
                enableLogging: enableLogging,
                enableDebugMode: enableDebugMode,
                defaultAdTimeoutMs: defaultAdTimeoutMs,
                defaultAdPosition: defaultAdPosition,
                adRequestAuthority: adRequestAuthority,
                videoPlayerType: videoPlayerType,
                customVideoPlayerFactory: customVideoPlayerFactory,
                enableSKAdNetwork: enableSKAdNetwork,
                skAdNetworkId: skAdNetworkId,
                skAdNetworkConversionValue: skAdNetworkConversionValue,
                userId: userId,
                autoClose: autoClose,
                hasUserConsent: hasUserConsent,
                gdprConsent: gdprConsent,
                doNotSell: doNotSell,
                usPrivacy: usPrivacy,
                isAgeRestrictedUser: isAgeRestrictedUser
            )
        }
    }

    public static var detectedAppId: String {
        Bundle.main.bundleIdentifier ?? ""
    }

    public static var detectedAppName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ""
    }

    public static var detectedAppVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        return build.isEmpty ? version : "\(version) (\(build))"
    }

    public static var detectedLanguage: String {
        Locale.preferredLanguages.first ?? Locale.current.identifier
    }

    public static var detectedUserAgent: String {
        let systemVersion = UIDevice.current.systemVersion
        let model = UIDevice.current.model
        return "BidscubeSDK-iOS/1.0 (iOS \(systemVersion); \(model))"
    }
}



