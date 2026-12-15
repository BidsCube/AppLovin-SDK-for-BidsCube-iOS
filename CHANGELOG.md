# Changelog

All notable changes to the Bidscube iOS SDK and AppLovin MAX adapter are documented here.

## [Unreleased]

---

## [1.1.14] - 2026-12-15

### Added

- **MAX privacy signals:** `ALBidscubeMediationAdapter` forwards `hasUserConsent`, `isDoNotSell`, and `isAgeRestrictedUser` (when the AppLovin SDK exposes it) into `BidscubeSDK` on initialize and again before every interstitial, rewarded, and banner load.
- **`ConsentManager`:** each ad request reads `IABTCF_gdprApplies`, `IABTCF_TCString`, and `IABUSPrivacy_String` from `UserDefaults`. Explicit SDK values override those keys. The adapter does not invent TCF or US Privacy strings.
- **Tracking limit:** when consent is denied, do-not-sell or COPPA is set, US Privacy opts out of sale, or ATT blocks tracking, the request omits `ifa` and sends `dnt=1`.
- **Runtime setters:** `BidscubeSDK.setHasUserConsent`, `setDoNotSell`, `setAgeRestrictedUser`, and `setLoggingEnabled`.

### Changed

- **`enableLogging` defaults to `false`.** The MAX adapter enables it only when `isTesting` is true or the server parameter `enable_logging` / `enableLogging` is explicitly true.

### Fixed

- **Rewarded video:** no Skip and no Back. The close button is not shown during playback. Leaving the app before the video ends does not count as a completed view.
- **Interstitial video:** the close button appears when the skip countdown finishes. Skip stays available.
- **Host audio:** video playback pauses the app's audio and restores it when the ad closes. On the simulator, playback stays video-only when CoreAudio has no device.

---

## [1.1.13] - 2026-10-06

### Fixed

- **MAX banner `-5101`:** `ALBidscubeMediationAdapter` now retains the banner/MREC/leader load callback. Previously `BidscubeAdViewMAXCallback` was only held weakly by `ImageAdView`, so MAX never received `didLoadAdView` and timed out (~10.1s).
- **Video audio session:** On device, AVPlayer uses the full AAC track (`AVAudioSession` playback). After close, the session is deactivated with `notifyOthersOnDeactivation` so Unity/host audio can resume. Simulator still uses a video-only composition because CoreAudio I/O is missing (`-11800` / `-12746`).

---

## [1.1.12] - 2026-10-06

### Fixed

- **Inline VAST video playback:** SSP `MediaFile` CDATA URLs with leading/trailing whitespace are trimmed before IMA/AVPlayer. IMA now loads inline VAST via `adsResponse` instead of a `data:` URI (IMA error 400).
- **Modern pod progressive mp4:** Inline progressive VAST plays through AVPlayer (`LegacyVideoAdHandler`); IMA remains for wrappers and VAST tag URLs. The modern CocoaPod and SwiftPM target now include those AVPlayer sources.
- **Simulator AVPlayer `-11800` / `-12746`:** When the simulator has no audio I/O, playback uses a video-only composition. Devices keep audio; pipeline errors retry without the audio track.
- **Fullscreen video teardown:** `AdViewController` cleans up the player only when the screen is actually dismissed, so `viewDidDisappear` no longer kills playback mid-roll.

### Added

- Unit tests for VAST CDATA sanitization and padded Bidscube `MediaFile` URLs.

---

## [1.1.11] - 2026-08-21

### Fixed

- **MAX fullscreen input lock (rewarded / interstitial):** IMA `.STARTED` now emits `onAdDisplayed` before `onVideoAdStarted`, so MAX receives `didDisplay*` before `didHide*`.
- **Fullscreen teardown race:** `AdViewController.dismissAdOnce()` and IMA/Legacy fallback dismiss paths now deliver `onAdClosed` / `didHide*` only after UIKit modal `dismiss` or navigation `pop` completes (via `FullscreenDismissal`).
- **MAX banner `-5101` adapter timeout:** MAX-mediated banner/MREC/leader `getImageAdView` paths now pass `maxAdapterAdRequestTimeoutMs` (**8s**) through `ImageAdView` / `BannerAdView` → `AdHTTPClient.fetchBody`. Direct SDK image/banner loads remain **10s** (`adRequestTimeoutMs`). Fullscreen interstitial/rewarded MAX loads already used the 8s payload timeout.

### Added

- **`BidscubeMAX` lifecycle logs:** `rewarded displayed`, `rewarded dismissal started/completed`, `rewarded hidden`, `interstitial displayed`, `interstitial dismissal started/completed`, `interstitial hidden`.
- **Unit tests** for IMA displayed-before-started ordering, once-only close, MAX timeout, and rewarded grant policy.

---

## [1.1.10] - 2026-08-10

### Fixed

- **Publisher logging (`BidscubeMAX`):** `getBannerAdView` and all banner convenience APIs now log through `Logger.imageAd` (mirrored to `BidscubeMAX`), matching the MAX adapter `getImageAdView` path.
- **`ImageAdView` / `BannerAdView`:** replaced unconditional `print()` diagnostics with `Logger.imageAd` / `Logger.debug` so banner HTML render, click URLs, and taps respect `enable_logging` / `enable_logging` MAX server parameters.

### Added

- **Publisher logging guide** in [applovin-adapter/README.md](applovin-adapter/README.md#publisher-logging-bidscubemax) — how to enable logs in MAX and direct SDK, console filter, and expected log lines per ad format.

---

## [1.1.9] - 2026-08-10

### Fixed

- **MAX banner / MREC / leader (Android parity):** MAX AdView loads now always use `BidscubeSDK.getImageAdView`, matching Android `BidscubeMediationAdapter` (previously banner/leader used `getBannerAdView` with position heuristics). Fails with `NOT_INITIALIZED` when the SDK is not ready.
- **SSP HTTP timeout:** `AdHTTPClient` now uses a **10s** request timeout, matching Android `HttpProvider`, so slow/no SSP responses surface as adapter failures before MAX’s ~10s adapter deadline (`-5101`).

### Added

- **`BidscubeMAX` logging completeness:** ad load failures (`AdFailureDispatcher`), image/banner SDK path (`Logger.imageAd`), SSP round-trip seconds (`SSP round-trip: X.XXXs`), and AdView adapter callbacks (`onAdLoading`, `onAdDisplayed`, missing placement).

---

## [1.1.8] - 2026-08-10

### Fixed

- **MAX placement id (Android parity):** iOS adapter incorrectly used server `app_id` as the SSP placement for every ad load when `app_id` was set in MAX (common Android setup). Requests then hit the wrong `id` / `placementId` → `HTTP 400 Placement not found`, while curl with the real placement id worked. Ad loads now use MAX **Placement ID** (`thirdPartyAdPlacementIdentifier`), matching [Android `BidscubeMediationAdapter`](https://github.com/BidsCube/AppLovin-SDK-for-BidsCube-Android).

### Added

- **Unified MAX log tag `BidscubeMAX`** for publisher log capture (request URLs, HTTP codes, placement ids, load success/failure).
- **MAX server parameters** `enable_logging` / `enableLogging` and `enable_debug_mode` / `enableDebugMode` / `debug` to turn Bidscube logging and verbose debug diagnostics on or off independently of MAX test mode.

---

## [1.1.7] - 2026-08-07

### Fixed

- **HTTP 414 (Request-URI Too Large)** on MAX / mediated apps with large `SKAdNetworkItems` in `Info.plist`: `BidscubeSDK.buildRequestURL` now passes `includeSKAdNetworks: config.enableSKAdNetwork`. The MAX adapter already sets `enableSKAdNetwork(false)`, but URLs still appended every SKAdNetwork id as `skadnet` GET parameters, blowing past nginx limits on production apps (e.g. WordSpells).
- `URLBuilder.buildAdRequestURL` default for `includeSKAdNetworks` is now `false`, matching `SDKConfig.Builder` default.

---

## [1.1.6] - 2026-08-07

### Fixed

- Relaxed `AppLovinSDK` CocoaPods constraint from `~> 13.6.0` to `~> 13.2` (`>= 13.2.0`, `< 14.0`) so integrators who pin **AppLovinSDK 13.2.x** (common on **iOS 14** legacy targets) no longer conflict with Bidscube pods.
- SwiftPM AppLovin dependency now uses `from: "13.2.0"` instead of an exact 13.6.2 pin.

### Notes

- **iOS 14 + legacy pod:** use `AppLovinSDK` **13.2.x** if your deployment target is 14.0 (AppLovin 13.6+ may require iOS 15+).
- **iOS 15+ modern pod:** AppLovin **13.6.x** is fine; you do not need a separate `AppLovinSDK` line in the Podfile unless you want an explicit pin.

---

## [1.1.5] - 2026-08-07

### Changed

- In-repo test / integration projects (`testApp*`, `legacyIntegration/`, `bidscubeSdk.xcodeproj`) are **gitignored** — use the sibling **`BidscubeSDKAppLovinTestApp`** or a local `:path` pod install for QA.
- CI and publish workflows validate podspecs, SwiftPM, and unit tests only (no in-repo sample-app builds).
- Documentation aligned for **1.1.5** across README, RELEASE, and adapter docs.

### Notes

- No functional SDK API changes vs **1.1.4** — safe upgrade for integrators on 1.1.4.
- AppLovin SDK dependency remains `~> 13.6.0` (modern pod also pulls Google IMA `~> 3.32.0`).

---

## [1.1.4] - 2026-08-06

### Fixed

- CI sample-app build: removed duplicate local `BidscubeSDK` Xcode framework target that conflicted with the CocoaPods `BidscubeSDKAppLovin` pod (`module_name = BidscubeSDK`), which caused `ld: framework 'BidscubeSDK' not found` on GitHub Actions.
- `testApp-ios` scheme now builds pod dependencies (`BidscubeSDKAppLovin`) before linking; CI uses a single `xcodebuild` invocation with a shared derived data path.

---

## [1.1.3] - 2026-08-06

### Added

- **`BidscubeSDKAppLovinLegacy`** CocoaPod for **iOS 14+** with the same module name (`BidscubeSDK`) and MAX adapter (`ALBidscubeMediationAdapter`).
- AVPlayer-based legacy VAST video player (`LegacyVideoAdHandler`) with wrapper redirect resolution, MP4 playback, quartile/skip/close tracking, companion end cards, and `autoClose` parity.
- `VastResolver` and extended `VastParser.parseInlineAd` for legacy inline VAST support.
- `Podfile.legacy.example` and in-repo `BidscubeSDKAppLovinLegacy/{version}/` podspec layout.
- `legacyIntegration/` CocoaPods workspace with **LegacySmoke** (legacy SDK) and **BidscubeSDKAppLovinTestApp** (modern SDK) sample targets; CI build scripts and unit-test harness (`spmUnitTests/`).

### Changed

- Modern **`BidscubeSDKAppLovin`** remains **iOS 15+**; Google IMA dependency `~> 3.32.0` (`>= 3.32.0`, `< 3.33.0`); AppLovin SDK `~> 13.6.0`.
- Centralized ad session callback lifecycle (`AdSessionCoordinator`) prevents duplicate `onAdFailed` and late success callbacks after failure/close.
- Legacy VAST wrapper resolution pings accumulated Error URLs on failure; companion inheritance from inline/wrapper layers.
- `BannerAdMarkupNormalizer` strips `document.write(...)` and nested `{ "adm": "..." }` JSON envelopes from banner/image SSP responses (including malformed nested span HTML).
- `VideoAdView` accepts raw VAST XML responses and routes playback through `VideoAdView+Playback` (IMA for modern, legacy AVPlayer when `BIDSCUBE_LEGACY_VIDEO` is set).
- `NativeAdView` avoids zero-size layout mode selection before the view is laid out.

### Notes

- Install **only one** of `BidscubeSDKAppLovin` or `BidscubeSDKAppLovinLegacy` per target.
- Swift Package Manager supports **modern iOS 15+ only**; use CocoaPods for legacy iOS 14.
- In-repo test apps (`testApp*`, `legacyIntegration/`) are excluded from `git archive` source packages; integration workspaces generate `Pods/` locally.

---

## [1.1.2] - 2026-08-05

### Added

- **`SDKConfig.Builder.autoClose(_:)`** (default **`false`**): fullscreen video stays open after linear playback for VAST Companion, last frame, or manual close; `onAdClosed` fires only on user/system close. When **`true`**, ad dismisses immediately after linear video ends or is skipped.
- VAST Companion post-video support: `StaticResource`, `HTMLResource`, `IFrameResource`, click-through, and tracking (HTML > IFrame > Static priority).
- `VideoSkipControlOverlay` — skip countdown (`Skip in N` → `Skip`), default **15 s** or VAST `Linear@skipoffset`.
- `FullscreenVideoSessionController` state machine and centralized fullscreen dismiss in `IMAVideoAdHandler` / `AdViewController.dismissAdOnce()`.
- MAX adapter forwards init server parameters **`auto_close`** / **`autoClose`** to `SDKConfig.Builder.autoClose(...)`.

### Tests

- `FullscreenVideoSessionControllerTests`, `VastParserCompanionTests`.

---

## [1.1.1] - 2026-07-24

### Added

- Publisher `user_id` support: `SDKConfig.Builder.userId(_:)`, `BidscubeSDK.setUserId(_:)`, and `BidscubeSDK.getUserId()`.
- SSP ad requests include `user_id` query parameter when set (banner, video, native).
- MAX adapter forwards server parameters `user_id` / `userId` to the SDK for postback attribution.

---

## [1.1.0] - 2026-07-08

### Added

- `BidscubeSDK.BidscubeAdPayload`, `loadAdPayload`, and `presentCachedAd` for true MAX load/show caching (no second network request at show).
- `BidscubeSDK.collectSignal()` and `MASignalProvider` on `ALBidscubeMediationAdapter` (structured JSON, no PII).
- Sibling MAX test app layout: `BidscubeSDKAppLovinTestApp` (outside this repository).
- `.gitattributes` export-ignore for legacy in-repo `testApp*` samples in release archives.

### Changed

- Interstitial MAX adapter uses video interstitial path (`AdType.video` + cached VAST presentation).
- Rewarded flow uses cached video payload at show time.
- Reward callback fires at most once after video completion (or `shouldAlwaysRewardUser`).
- MAX testing mode (`parameters.isTesting`) enables SDK debug logging during QA.
- Documentation and podspec: Native MAX explicitly unsupported; OpenRTB bid requests not implemented.

### Removed

- Native MAX adapter path (`MANativeAdAdapter`, `MABidscubeNativeAd`, native load/show helpers).

### Fixed

- MAX delegate and UI callbacks dispatched on the main thread via `runOnMain`.
- Documentation no longer claims Native MAX or OpenRTB bid request support.

---

## [1.0.5] - 2026-06-03

### Added

- Structured ad error codes in `AdErrorCode` (204, 1001–1006, -1), delivered via `AdCallback.onAdFailed`.
- `BidscubeRequestError`, `AdHTTPClient`, and `AdFailureDispatcher` for centralized HTTP / parse / network failures.
- `BidscubeSDK.setDisplayViewController(_:)` for MAX and custom integrations that need a bound host view controller.
- [docs/errors.md](docs/errors.md) — error code reference for integrators and support.

### Fixed

- HTTP **204 No Content** mapped to `AdErrorCode.noFill` (204) with a clear English message instead of a generic HTTP error.
- Unhandled ad request failures on background URL session threads no longer leave integrators without a callback; errors are reported through `onAdFailed` on the main thread.
- AppLovin MAX adapter binds the show `UIViewController` via `setDisplayViewController` before interstitial, rewarded, banner, and native calls.
- Removed premature `onAdLoaded` / `onAdDisplayed` callbacks fired before the creative actually loaded.

### Changed

- **Minimum iOS deployment target raised to 15.0** (Google IMA SDK requirement for rewarded / video ads).
- `showImageAd`, `showVideoAd`, and `showNativeAd` present through `AdViewController` when no custom render override is used.
- `NetworkManager` treats HTTP 204 as no-fill; other HTTP errors map to stable `AdErrorCode` values.

---

## [1.0.4] - prior release

- Initial published CocoaPods layout (`BidscubeSDKAppLovin`), MAX adapter `ALBidscubeMediationAdapter`, IMA video support.
