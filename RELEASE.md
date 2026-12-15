# Release 1.1.14

MAX privacy forwarding, rewarded close rules, and host-audio pause while a video ad plays.

## What changed in 1.1.14

- **Privacy:** adapter forwards `hasUserConsent`, `isDoNotSell`, and `isAgeRestrictedUser` on initialize and before every load. IAB TCF and US Privacy strings come from `UserDefaults`. Restricted tracking omits `ifa` and sends `dnt=1`.
- **Logging:** off unless MAX `isTesting` or `enable_logging` is explicitly true.
- **Rewarded:** no Skip and no close button during playback.
- **Interstitial:** close button appears when skip becomes available.
- **Audio:** the host app's audio pauses for the video and resumes when the ad closes.

## Release checklist

1. Bump `Constants.sdkVersion` and root `.podspec` files to **1.1.14**.
2. Update `CHANGELOG.md`, `README.md`, `applovin-adapter/README.md`.
3. Run `./scripts/sync-cocoapods-spec.sh` (creates `BidscubeSDKAppLovin/1.1.14/` and `BidscubeSDKAppLovinLegacy/1.1.14/`).
4. **Commit** on `main`, including both `1.1.14` spec folders.
5. **Tag and push** — `git tag v1.1.14 && git push max main && git push max v1.1.14`

## Integrator upgrade

```ruby
pod 'BidscubeSDKAppLovin', '1.1.14'
# or
pod 'BidscubeSDKAppLovinLegacy', '1.1.14'
```

```bash
pod install --repo-update
```

No API migration required. MAX adapter class remains `ALBidscubeMediationAdapter`.
