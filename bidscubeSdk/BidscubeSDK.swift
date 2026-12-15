import Foundation
import UIKit
import StoreKit

public final class BidscubeSDK {
    private static var configuration: SDKConfig?
    private static var globalVideoPlayerType: BidscubeVideoPlayerType = .ima
    private static var globalCustomVideoPlayerFactory: (any BidscubeCustomVideoPlayerFactory)?
    private static var manualAdPosition: AdPosition?
    private static var responseAdPosition: AdPosition = .unknown
    private static var consentRequired: Bool = false
    private static var hasAdsConsentFlag: Bool = false
    private static var hasAnalyticsConsentFlag: Bool = false
    private static var consentDebugDeviceId: String?
    /// Optional host view controller (e.g. bound from MAX adapter on show).
    private static weak var displayViewController: UIViewController?

    private static var activeBanners: [BannerAdView] = []

    /// Bind the view controller used to present full-screen ads when none is passed explicitly (MAX show callbacks).
    public static func setDisplayViewController(_ viewController: UIViewController?) {
        displayViewController = viewController
    }

    static func resolvePresentationViewController(explicit: UIViewController? = nil) -> UIViewController? {
        if let explicit { return explicit }
        if let displayViewController { return displayViewController }
        return topViewControllerForPresentation()
    }

    
    public static func initialize(config: SDKConfig) {
        self.configuration = config
        Logger.configure(from: config)
        Logger.info("Bidscube SDK initialization started")
        Logger.info("Bidscube SDK initialized with authority=\(config.adRequestAuthority), player=\(config.videoPlayerType.rawValue)")
        if config.userId != nil {
            Logger.info("Publisher user id configured for ad requests")
        }
        Logger.deviceInfo()
        
        // Initialize SKAdNetwork if enabled
        if config.enableSKAdNetwork {
            initializeSKAdNetwork(config: config)
        }
    }
    
    
    public static func initialize() {
        let config = SDKConfig.Builder()
            .enableLogging(true)
            .enableDebugMode(false)
            .defaultAdTimeout(Constants.defaultTimeoutMs)
            .defaultAdPosition(Constants.defaultAdPosition)
            .adRequestAuthority(DeviceInfo.defaultAdRequestAuthority)
            .enableSKAdNetwork(true)
            .skAdNetworkId("skadnetwork.com.example")
            .skAdNetworkConversionValue(1)
            .build()
        
        initialize(config: config)
    }

    private static func createOnMainThread<T>(_ make: () -> T) -> T {
        if Thread.isMainThread {
            return make()
        } else {
            var result: T!
            DispatchQueue.main.sync {
                result = make()
            }
            return result
        }
    }

    public static func isInitialized() -> Bool {
        return configuration != nil
    }

    public static func configureVideoPlayer(type: BidscubeVideoPlayerType, factory: (any BidscubeCustomVideoPlayerFactory)? = nil) {
        globalVideoPlayerType = type
        globalCustomVideoPlayerFactory = factory
        Logger.player("Configured video player type: \(type.rawValue)")
    }

    public static func setCustomVideoPlayerFactory(_ factory: any BidscubeCustomVideoPlayerFactory) {
        globalVideoPlayerType = .custom
        globalCustomVideoPlayerFactory = factory
        Logger.player("Registered custom video player factory from client")
    }

    static func currentVideoPlayerType() -> BidscubeVideoPlayerType {
        if globalVideoPlayerType == .custom || globalCustomVideoPlayerFactory != nil {
            return .custom
        }
        return configuration?.videoPlayerType ?? .ima
    }

    static func makeCustomVideoPlayerView() -> (UIView & BidscubeCustomVideoPlayer)? {
        #if BIDSCUBE_LEGACY_VIDEO
        guard currentVideoPlayerType() == .custom else { return nil }
        let factory = globalCustomVideoPlayerFactory ?? configuration?.customVideoPlayerFactory
        guard let factory else {
            Logger.warning("Custom video player type selected, but no factory provided. Falling back to legacy AVPlayer.")
            return LegacyVideoAdHandler()
        }
        Logger.player("Creating custom video player from client factory (legacy pod)")
        return factory.makeVideoPlayer()
        #else
        guard currentVideoPlayerType() == .custom else { return nil }
        let factory = globalCustomVideoPlayerFactory ?? configuration?.customVideoPlayerFactory
        guard let factory else {
            Logger.warning("Custom video player type selected, but no factory provided. Falling back to IMA.")
            return nil
        }
        Logger.player("Creating custom video player from client factory")
        return factory.makeVideoPlayer()
        #endif
    }
    
    public static func getConfiguration() -> SDKConfig? {
        return configuration
    }

    /// Sets or updates the publisher user id sent as `user_id` on SSP ad requests (e.g. after login).
    public static func setUserId(_ userId: String?) {
        guard let config = configuration else {
            Logger.warning("setUserId called before SDK initialization; user id will be ignored until initialize(config:) is called with userId(_:)")
            return
        }
        configuration = config.withUserId(userId)
        if SDKConfig.normalizeUserId(userId) != nil {
            Logger.info("Publisher user id updated for ad requests")
        }
    }

    /// Updates GDPR consent after `initialize`. `nil` clears the explicit override so IAB UserDefaults apply.
    public static func setHasUserConsent(_ value: Bool?) {
        guard configuration != nil else {
            Logger.warning("setHasUserConsent called before SDK initialization")
            return
        }
        configuration?.hasUserConsent = value
    }

    /// Updates the "do not sell" flag after `initialize`. Does not invent a US Privacy string.
    public static func setDoNotSell(_ value: Bool?) {
        guard configuration != nil else {
            Logger.warning("setDoNotSell called before SDK initialization")
            return
        }
        configuration?.doNotSell = value
    }

    /// Updates COPPA / age-restricted state after `initialize`.
    public static func setAgeRestrictedUser(_ value: Bool?) {
        guard configuration != nil else {
            Logger.warning("setAgeRestrictedUser called before SDK initialization")
            return
        }
        configuration?.isAgeRestrictedUser = value
    }

    /// Updates logging after `initialize` (MAX test mode or server parameters can change per load).
    public static func setLoggingEnabled(_ enabled: Bool, debugEnabled: Bool) {
        guard let config = configuration else { return }
        configuration = config.withLogging(enableLogging: enabled, enableDebugMode: debugEnabled)
        Logger.configureLogging(enableLogging: enabled, enableDebugMode: debugEnabled)
    }

    /// Current publisher user id, if set during initialization or via `setUserId(_:)`.
    public static func getUserId() -> String? {
        configuration?.userId
    }

    /// Fullscreen video auto-close policy from SDK configuration (default `false`).
    public static func isAutoClose() -> Bool {
        configuration?.autoClose ?? false
    }

    public static func cleanup() {
        
        removeAllBanners()
        
        configuration = nil
        displayViewController = nil
        manualAdPosition = nil
        responseAdPosition = .unknown
        consentRequired = false
        hasAdsConsentFlag = false
        hasAnalyticsConsentFlag = false
        consentDebugDeviceId = nil
    }

    
    public static func setAdPosition(_ position: AdPosition) {
        manualAdPosition = position
    }

    public static func getCurrentAdPosition() -> AdPosition? {
        return manualAdPosition
    }

    public static func getResponseAdPosition() -> AdPosition {
        return responseAdPosition
    }
    
    public static func setResponseAdPosition(_ position: AdPosition) {
        responseAdPosition = position
    }

    public static func getEffectiveAdPosition() -> AdPosition {
        return manualAdPosition ?? responseAdPosition
    }

    public static func requestConsentInfoUpdate(callback: ConsentCallback) {
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            callback.onConsentInfoUpdated()
        }
    }

    public static func showConsentForm(_ callback: ConsentCallback) {
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            callback.onConsentFormShown()
            self.hasAdsConsentFlag = true
            self.hasAnalyticsConsentFlag = true
            callback.onConsentGranted()
            callback.onConsentStatusChanged(true)
        }
    }

    public static func enableConsentDebugMode(_ testDeviceId: String) {
        consentDebugDeviceId = testDeviceId
    }

    public static func resetConsent() {
        hasAdsConsentFlag = false
        hasAnalyticsConsentFlag = false
        consentRequired = false
    }

    public static func isConsentRequired() -> Bool {
        return consentRequired
    }

    public static func hasAdsConsent() -> Bool {
        return hasAdsConsentFlag
    }

    public static func hasAnalyticsConsent() -> Bool {
        return hasAnalyticsConsentFlag
    }

    public static func getConsentStatusSummary() -> String {
        return "required=\(consentRequired), ads=\(hasAdsConsentFlag), analytics=\(hasAnalyticsConsentFlag)"
    }

    
    public static func buildRequestURL(
        placementId: String,
        adType: AdType,
        ctaText: String? = nil,
        nativeWidth: Int? = nil,
        nativeHeight: Int? = nil
    ) -> URL? {
        guard let config = configuration else {
            Logger.error("SDK not initialized")
            return nil
        }
        
        let timeout = config.defaultAdTimeoutMs
        let debug = config.enableDebugMode
        let position = getEffectiveAdPosition()
        
        return URLBuilder.buildAdRequestURL(
            base: config.baseURL,
            placementId: placementId,
            adType: adType,
            position: position,
            timeoutMs: timeout,
            debug: debug,
            ctaText: ctaText,
            includeSKAdNetworks: config.enableSKAdNetwork,
            nativeWidth: nativeWidth,
            nativeHeight: nativeHeight,
            userId: config.userId
        )
    }
    public static func showImageAd(from presenter: UIViewController? = nil, placementId: String, callback: AdCallback?) {
        let run: () -> Void = {
            guard let host = resolvePresentationViewController(explicit: presenter) else {
                AdFailureDispatcher.deliver(
                    placementId: placementId,
                    format: "image",
                    callback: callback,
                    errorCode: AdErrorCode.noViewController,
                    errorMessage: "A view controller is required to display ads. Pass a UIViewController when showing ads (for example from the MAX adapter show callback)."
                )
                return
            }
            AdViewController.presentAd(placementId: placementId, adType: .image, from: host, callback: callback)
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    public static func showImageAd(_ placementId: String, _ callback: AdCallback?) {
        Logger.imageAd("Show image/interstitial requested for placement \(placementId)")
        showImageAd(from: nil, placementId: placementId, callback: callback)
    }

    public static func getImageAdView(_ placementId: String, _ callback: AdCallback?) -> UIView {
        getImageAdView(placementId, callback, requestTimeoutMs: Constants.adRequestTimeoutMs)
    }

    static func getImageAdView(_ placementId: String, _ callback: AdCallback?, requestTimeoutMs: Int) -> UIView {
        Logger.imageAd("Loading image/banner view for placement \(placementId) timeoutMs=\(requestTimeoutMs)")
        
        
        let effectivePosition = getEffectiveAdPosition()
        let view: UIView
        
        if effectivePosition == .header || effectivePosition == .footer || effectivePosition == .sidebar {
            view = createOnMainThread { BannerAdView(position: effectivePosition) }
        } else {
            view = createOnMainThread { ImageAdView() }
        }
        
        callback?.onAdLoading(placementId)
        
        
        guard let url = buildRequestURL(placementId: placementId, adType: .image) else {
            Logger.error("Failed to build request URL for image ad")
            AdFailureDispatcher.deliver(
                placementId: placementId,
                format: "image",
                callback: callback,
                errorCode: AdErrorCode.unknown,
                errorMessage: Constants.ErrorMessages.failedToBuildURL
            )
            return view
        }
        
        
        if let imageAdView = view as? ImageAdView {
            imageAdView.setPlacementInfo(placementId, callback: callback)
            imageAdView.loadAdFromURL(url, timeoutMs: requestTimeoutMs)
        } else if let bannerAdView = view as? BannerAdView {
            bannerAdView.setPlacementInfo(placementId, callback: callback)
            bannerAdView.loadAdFromURL(url, timeoutMs: requestTimeoutMs)
        }
        
        return view
    }

    public static func showVideoAd(from presenter: UIViewController? = nil, placementId: String, callback: AdCallback?) {
        let run: () -> Void = {
            guard let host = resolvePresentationViewController(explicit: presenter) else {
                AdFailureDispatcher.deliver(
                    placementId: placementId,
                    format: "video",
                    callback: callback,
                    errorCode: AdErrorCode.noViewController,
                    errorMessage: "A view controller is required to display ads. Pass a UIViewController when showing ads (for example from the MAX adapter show callback)."
                )
                return
            }
            AdViewController.presentAd(placementId: placementId, adType: .video, from: host, callback: callback)
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    public static func showVideoAd(_ placementId: String, _ callback: AdCallback?) {
        Logger.videoAd("Show video/rewarded requested for placement \(placementId)")
        showVideoAd(from: nil, placementId: placementId, callback: callback)
    }

    public static func getVideoAdView(
        _ placementId: String,
        _ callback: AdCallback?
    ) -> UIView {
        Logger.videoAd("Loading video view for placement \(placementId)")
        let view = createOnMainThread { VideoAdView() }
        
        callback?.onAdLoading(placementId)
        
        
        let adType: AdType = .video
        guard let url = buildRequestURL(placementId: placementId, adType: adType) else {
            Logger.error("Failed to build request URL for \(adType)")
            AdFailureDispatcher.deliver(
                placementId: placementId,
                format: "video",
                callback: callback,
                errorCode: AdErrorCode.unknown,
                errorMessage: Constants.ErrorMessages.failedToBuildURL
            )
            return view
        }
        
        
        if let videoAdView = view as? VideoAdView {
            videoAdView.setPlacementInfo(placementId, callback: callback)
            videoAdView.loadVideoAdFromURL(url)
        }
        
        return view
    }


    public static func showNativeAd(_ placementId: String, _ callback: AdCallback?) {
        showNativeAd(from: nil, placementId: placementId, callback: callback)
    }

    public static func showNativeAd(from presenter: UIViewController? = nil, placementId: String, callback: AdCallback?) {
        showNativeAd(
            from: presenter,
            placementId: placementId,
            width: DeviceInfo.logicalScreenWidth,
            height: DeviceInfo.logicalScreenHeight,
            callback: callback
        )
    }

    public static func showNativeAd(
        from presenter: UIViewController? = nil,
        placementId: String,
        width: Int,
        height: Int,
        callback: AdCallback?
    ) {
        Logger.nativeAd("Show native requested for placement \(placementId) with size \(width)x\(height)")
        let run: () -> Void = {
            guard let host = resolvePresentationViewController(explicit: presenter) else {
                AdFailureDispatcher.deliver(
                    placementId: placementId,
                    format: "native",
                    callback: callback,
                    errorCode: AdErrorCode.noViewController,
                    errorMessage: "A view controller is required to display ads. Pass a UIViewController when showing ads (for example from the MAX adapter show callback)."
                )
                return
            }
            AdViewController.presentAd(placementId: placementId, adType: .native, from: host, callback: callback)
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    public static func showNativeAd(_ placementId: String, width: Int, height: Int, _ callback: AdCallback?) {
        showNativeAd(from: nil, placementId: placementId, width: width, height: height, callback: callback)
    }

    public static func getNativeAdView(_ placementId: String, _ callback: AdCallback?) -> UIView {
        return getNativeAdView(placementId, width: DeviceInfo.logicalScreenWidth, height: DeviceInfo.logicalScreenHeight, callback)
    }

    public static func getNativeAdView(_ placementId: String, width: Int, height: Int, _ callback: AdCallback?) -> UIView {
        Logger.nativeAd("Loading native view for placement \(placementId) with size \(width)x\(height)")
        
        let view: NativeAdView = createOnMainThread { NativeAdView() }
        
        callback?.onAdLoading(placementId)
        
        
        guard let url = buildRequestURL(placementId: placementId, adType: .native, nativeWidth: width, nativeHeight: height) else {
            Logger.error("Failed to build request URL for native ad")
            AdFailureDispatcher.deliver(
                placementId: placementId,
                format: "native",
                callback: callback,
                errorCode: AdErrorCode.unknown,
                errorMessage: Constants.ErrorMessages.failedToBuildURL
            )
            return view
        }
        
        
        view.setPlacementInfo(placementId, callback: callback)
        view.loadNativeAdFromURL(url)
        
        return view
    }
    
    
    // MARK: - Cached ad payload (MAX adapter load/show)

    /// Raw Bidscube ad response captured during MAX load for reuse at show time.
    public struct BidscubeAdPayload {
        public let placementId: String
        public let adType: AdType
        public let responseBody: String

        public init(placementId: String, adType: AdType, responseBody: String) {
            self.placementId = placementId
            self.adType = adType
            self.responseBody = responseBody
        }
    }

    /// Fetches and returns the Bidscube ad response body for caching during MAX load.
    public static func loadAdPayload(
        placementId: String,
        adType: AdType,
        requestTimeoutMs: Int = Constants.adRequestTimeoutMs,
        completion: @escaping (Result<BidscubeAdPayload, BidscubeRequestError>) -> Void
    ) {
        guard isInitialized() else {
            completion(.failure(BidscubeRequestError(
                errorCode: AdErrorCode.unknown,
                message: "Bidscube SDK is not initialized"
            )))
            return
        }
        guard !placementId.isEmpty else {
            completion(.failure(BidscubeRequestError(
                errorCode: AdErrorCode.unknown,
                message: "Missing placement ID"
            )))
            return
        }
        guard let url = buildRequestURL(placementId: placementId, adType: adType) else {
            completion(.failure(BidscubeRequestError(
                errorCode: AdErrorCode.unknown,
                message: Constants.ErrorMessages.failedToBuildURL
            )))
            return
        }

        AdHTTPClient.fetchBody(url: url, timeoutMs: requestTimeoutMs) { result in
            switch result {
            case .success(let body):
                completion(.success(BidscubeAdPayload(
                    placementId: placementId,
                    adType: adType,
                    responseBody: body
                )))
            case .failure(let error):
                completion(.failure(error))
            }
        }
    }

    /// Presents a full-screen ad from a cached payload without issuing a second network request.
    public static func presentCachedAd(
        _ payload: BidscubeAdPayload,
        from viewController: UIViewController,
        callback: AdCallback? = nil,
        isRewarded: Bool = false
    ) {
        let run: () -> Void = {
            AdViewController.presentAd(
                placementId: payload.placementId,
                adType: payload.adType,
                cachedResponseBody: payload.responseBody,
                isRewarded: isRewarded,
                from: viewController,
                callback: callback
            )
        }
        if Thread.isMainThread { run() } else { DispatchQueue.main.async(execute: run) }
    }

    /// Structured bidding signal for AppLovin MAX (no device identifiers or PII).
    public static func collectSignal(adapterVersion: String? = nil) -> String {
        let adapterVer = adapterVersion ?? "\(Constants.sdkVersion).0"
        let payload: [String: Any] = [
            "sdk_version": Constants.sdkVersion,
            "adapter_version": adapterVer,
            "adapter": "applovin-max-ios",
            "openrtb_pod_metadata_enabled": false,
            "pod_bidding": false
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: payload, options: []),
              let json = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return json
    }


    public static func presentImageAd(_ placementId: String, from viewController: UIViewController, callback: AdCallback? = nil) {
        AdViewController.presentAd(placementId: placementId, adType: .image, from: viewController, callback: callback)
    }
    
    
    public static func pushImageAd(_ placementId: String, onto navigationController: UINavigationController, callback: AdCallback? = nil) {
        AdViewController.pushAd(placementId: placementId, adType: .image, onto: navigationController, callback: callback)
    }
    
    
    public static func presentVideoAd(_ placementId: String, from viewController: UIViewController, callback: AdCallback? = nil) {
        AdViewController.presentAd(placementId: placementId, adType: .video, from: viewController, callback: callback)
    }
    
    
    public static func pushVideoAd(_ placementId: String, onto navigationController: UINavigationController, callback: AdCallback? = nil) {
        AdViewController.pushAd(placementId: placementId, adType: .video, onto: navigationController, callback: callback)
    }
    
    
    public static func presentNativeAd(_ placementId: String, from viewController: UIViewController, callback: AdCallback? = nil) {
        AdViewController.presentAd(placementId: placementId, adType: .native, from: viewController, callback: callback)
    }
    
    
    public static func pushNativeAd(_ placementId: String, onto navigationController: UINavigationController, callback: AdCallback? = nil) {
        AdViewController.pushAd(placementId: placementId, adType: .native, onto: navigationController, callback: callback)
    }
    
    
    
    
    public static func getAdViewController(_ placementId: String, _ adType: AdType, _ callback: AdCallback?) -> UIViewController {
        Logger.info("getAdViewController called for placement: \(placementId), type: \(adType)")
        
        return createOnMainThread {
            AdViewController(placementId: placementId, adType: adType, callback: callback)
        }
    }
    
    
    public static func presentAd(_ placementId: String, _ adType: AdType, from viewController: UIViewController, _ callback: AdCallback?) {
        Logger.info("presentAd called for placement: \(placementId), type: \(adType)")
        
        AdViewController.presentAd(placementId: placementId, adType: adType, from: viewController, callback: callback)
    }
    
    
    public static func shouldPresentFullScreen(_ placementId: String, _ adType: AdType, _ callback: AdCallback?) -> Bool {
        
        if let manualPosition = manualAdPosition, manualPosition == .fullScreen {
            return true
        }
        
        
        if responseAdPosition == .fullScreen {
            return true
        }
        
        
        
        return responseAdPosition == .unknown
    }
    
    
    
    
    public static func getBannerAdView(_ placementId: String, position: AdPosition, callback: AdCallback?) -> BannerAdView {
        Logger.imageAd("Loading banner view for placement \(placementId), position: \(position)")
        
        let bannerView = createOnMainThread { BannerAdView(position: position) }
        
        callback?.onAdLoading(placementId)
        
        
        guard let url = buildRequestURL(placementId: placementId, adType: .image) else {
            Logger.error("Failed to build request URL for banner ad")
            AdFailureDispatcher.deliver(
                placementId: placementId,
                format: "banner",
                callback: callback,
                errorCode: AdErrorCode.unknown,
                errorMessage: Constants.ErrorMessages.failedToBuildURL
            )
            return bannerView
        }
        
        
        bannerView.setPlacementInfo(placementId, callback: callback)
        bannerView.loadAdFromURL(url)
        
        return bannerView
    }
    
    
    public static func showHeaderBanner(_ placementId: String, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showHeaderBanner for placement \(placementId)")
        
        let bannerView = getBannerAdView(placementId, position: .header, callback: callback)
        trackBanner(bannerView)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    public static func showFooterBanner(_ placementId: String, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showFooterBanner for placement \(placementId)")
        
        let bannerView = getBannerAdView(placementId, position: .footer, callback: callback)
        trackBanner(bannerView)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    public static func showSidebarBanner(_ placementId: String, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showSidebarBanner for placement \(placementId)")
        
        let bannerView = getBannerAdView(placementId, position: .sidebar, callback: callback)
        trackBanner(bannerView)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    public static func showCustomBanner(_ placementId: String, position: AdPosition, width: CGFloat, height: CGFloat, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showCustomBanner placement \(placementId) position \(position) size \(width)x\(height)")
        
        let bannerView = getBannerAdView(placementId, position: position, callback: callback)
        trackBanner(bannerView)
        bannerView.setBannerDimensions(width: width, height: height)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    public static func getBannerAdView(_ placementId: String, position: AdPosition, cornerRadius: CGFloat, callback: AdCallback?) -> BannerAdView {
        Logger.imageAd("Loading banner view for placement \(placementId), position: \(position), cornerRadius: \(cornerRadius)")
        
        let bannerView = createOnMainThread { BannerAdView(position: position, cornerRadius: cornerRadius) }
        
        callback?.onAdLoading(placementId)
        
        
        guard let url = buildRequestURL(placementId: placementId, adType: .image) else {
            Logger.error("Failed to build request URL for banner ad")
            AdFailureDispatcher.deliver(
                placementId: placementId,
                format: "banner",
                callback: callback,
                errorCode: AdErrorCode.unknown,
                errorMessage: Constants.ErrorMessages.failedToBuildURL
            )
            return bannerView
        }
        
        
        bannerView.setPlacementInfo(placementId, callback: callback)
        bannerView.loadAdFromURL(url)
        
        return bannerView
    }
    
    
    public static func showBannerWithCornerRadius(_ placementId: String, position: AdPosition, cornerRadius: CGFloat, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showBannerWithCornerRadius placement \(placementId) position \(position) cornerRadius \(cornerRadius)")
        
        let bannerView = getBannerAdView(placementId, position: position, cornerRadius: cornerRadius, callback: callback)
        trackBanner(bannerView)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    public static func showCustomBanner(_ placementId: String, position: AdPosition, width: CGFloat, height: CGFloat, cornerRadius: CGFloat, in viewController: UIViewController, callback: AdCallback? = nil) {
        Logger.imageAd("showCustomBanner placement \(placementId) position \(position) size \(width)x\(height) cornerRadius \(cornerRadius)")
        
        let bannerView = getBannerAdView(placementId, position: position, cornerRadius: cornerRadius, callback: callback)
        trackBanner(bannerView)
        bannerView.setBannerDimensions(width: width, height: height)
        bannerView.attachToScreen(in: viewController)
    }
    
    
    
    
    private static func trackBanner(_ banner: BannerAdView) {
        activeBanners.append(banner)
        Logger.debug("Tracking banner ad. Total active banners: \(activeBanners.count)")
    }
    
    
    public static func untrackBanner(_ banner: BannerAdView) {
        activeBanners.removeAll { $0 === banner }
        Logger.debug("Untracking banner ad. Total active banners: \(activeBanners.count)")
    }
    
    
    public static func removeAllBanners() {
        Logger.debug("Removing all active banners. Count: \(activeBanners.count)")
        
        for banner in activeBanners {
            banner.detachFromScreen()
        }
        
        activeBanners.removeAll()
        Logger.debug("All banners removed")
    }
    
    
    public static func getActiveBannerCount() -> Int {
        return activeBanners.count
    }
    
    // MARK: - SKAdNetwork Methods
    
    private static func initializeSKAdNetwork(config: SDKConfig) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.registerForAdNetworkAttribution()
            
            if let networkId = config.skAdNetworkId {
                Logger.info("SKAdNetwork initialized with network ID: \(networkId)")
            }
            
            if config.skAdNetworkConversionValue > 0 {
                SKAdNetworkManager.updateConversionValue(config.skAdNetworkConversionValue)
            }
        } else {
            Logger.info("SKAdNetwork not available on this iOS version")
        }
    }
    
    public static func trackAdImpression() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackAdImpression()
        }
    }
    
    public static func trackAdClick() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackAdClick()
        }
    }
    
    public static func trackAppOpen() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackAppOpen()
        }
    }
    
    public static func trackUserRegistration() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackUserRegistration()
        }
    }
    
    public static func trackFirstPurchase() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackFirstPurchase()
        }
    }
    
    public static func trackSubscription() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackSubscription()
        }
    }
    
    public static func trackHighValuePurchase() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackHighValuePurchase()
        }
    }
    
    public static func trackRetention() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackRetention()
        }
    }
    
    public static func trackEngagement() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackEngagement()
        }
    }
    
    public static func trackPremiumFeature() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackPremiumFeature()
        }
    }
    
    public static func trackSocialShare() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackSocialShare()
        }
    }
    
    public static func trackReferral() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackReferral()
        }
    }
    
    public static func trackLoyaltyProgram() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackLoyaltyProgram()
        }
    }
    
    public static func trackPremiumSubscription() {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            ConversionTracker.trackPremiumSubscription()
        }
    }
    
    public static func updateConversionValue(_ value: Int) {
        guard let config = configuration, config.enableSKAdNetwork else { return }
        
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.updateConversionValue(value)
        }
    }
    
    public static func getSKAdNetworkStatus() -> String {
        if #available(iOS 14.0, *) {
            return SKAdNetworkManager.getAttributionStatus()
        } else {
            return "not_available"
        }
    }
    
    // MARK: - SKAdNetwork Public API
    
    /// Register SKAdNetwork for ad attribution
    /// - Parameters:
    ///   - adNetworkId: The SKAdNetwork identifier
    ///   - completion: Completion handler with success status
    public static func registerSKAdNetwork(_ adNetworkId: String, completion: @escaping (Bool) -> Void) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.registerForAdNetworkAttribution()
            completion(true)
        } else {
            completion(false)
        }
    }
    
    /// Track ad view event with SKAdNetwork
    /// - Parameter completion: Completion handler with success status
    public static func trackAdView(completion: @escaping (Bool) -> Void) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.trackAdImpression()
            completion(true)
        } else {
            completion(false)
        }
    }
    
    /// Track ad click event with SKAdNetwork
    /// - Parameter completion: Completion handler with success status
    public static func trackAdClick(completion: @escaping (Bool) -> Void) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.trackAdClick()
            completion(true)
        } else {
            completion(false)
        }
    }
    
    /// Track ad interaction event with SKAdNetwork
    /// - Parameter completion: Completion handler with success status
    public static func trackAdInteraction(completion: @escaping (Bool) -> Void) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.trackAdClick()
            completion(true)
        } else {
            completion(false)
        }
    }
    
    /// Update SKAdNetwork conversion value
    /// - Parameters:
    ///   - conversionValue: The conversion value (0-63)
    ///   - completion: Completion handler with success status
    public static func updateSKAdNetworkConversionValue(_ conversionValue: Int, completion: @escaping (Bool) -> Void) {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.updateConversionValue(conversionValue)
            completion(true)
        } else {
            completion(false)
        }
    }
    
    /// Check if SKAdNetwork is available
    /// - Returns: True if SKAdNetwork is available
    public static func isSKAdNetworkAvailable() -> Bool {
        if #available(iOS 14.0, *) {
            return SKAdNetworkManager.isAvailable()
        }
        return false
    }
    
    /// Get all SKAdNetwork IDs from the app's Info.plist
    /// - Returns: Array of SKAdNetwork identifiers
    public static func getSKAdNetworkIDs() -> [String] {
        if #available(iOS 14.0, *) {
            return SKAdNetworkManager.getSKAdNetworkIDs()
        }
        return []
    }
    
    /// Display SKAdNetwork IDs in console
    public static func displaySKAdNetworkIDsInConsole() {
        if #available(iOS 14.0, *) {
            SKAdNetworkManager.displaySKAdNetworkIDsInConsole()
        }
    }
    
    /// Get SKAdNetwork IDs as formatted string for display
    /// - Returns: Formatted string with all SKAdNetwork IDs
    public static func getSKAdNetworkIDsAsString() -> String {
        if #available(iOS 14.0, *) {
            return SKAdNetworkManager.getSKAdNetworkIDsAsString()
        }
        return ""
    }
    
    /// Debug method to inspect Info.plist structure
    /// - Returns: Detailed information about Info.plist contents
    public static func debugInfoPlistStructure() -> String {
        if #available(iOS 14.0, *) {
            return SKAdNetworkManager.debugInfoPlistStructure()
        }
        return "SKAdNetwork APIs require iOS 14.0+"
    }

    private static func topViewControllerForPresentation() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let keyWindow = scenes.flatMap(\.windows).first { $0.isKeyWindow }
        guard let root = keyWindow?.rootViewController else { return nil }
        return topViewController(from: root)
    }

    private static func topViewController(from viewController: UIViewController) -> UIViewController {
        if let presented = viewController.presentedViewController {
            return topViewController(from: presented)
        }
        if let nav = viewController as? UINavigationController,
           let visible = nav.visibleViewController {
            return topViewController(from: visible)
        }
        if let tab = viewController as? UITabBarController,
           let selected = tab.selectedViewController {
            return topViewController(from: selected)
        }
        return viewController
    }
}


