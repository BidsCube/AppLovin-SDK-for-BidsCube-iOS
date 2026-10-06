# Release 1.1.13

MAX banner callback retention fix (`-5101`) and device video audio session restore after close.

## What changed in 1.1.13

- **Banner/MREC/leader:** adapter keeps a strong reference to the AdView load callback so MAX receives `didLoadAdView` / `didDisplayAdViewAd`.
- **Video audio:** full soundtrack on device; audio session released on teardown. Simulator remains muted (no audio device).

## Release checklist

1. Bump `Constants.sdkVersion` and root `.podspec` files to **1.1.13**.
2. Update `CHANGELOG.md`, `README.md`, `applovin-adapter/README.md`.
3. Run `./scripts/sync-cocoapods-spec.sh` (creates `BidscubeSDKAppLovin/1.1.13/` and `BidscubeSDKAppLovinLegacy/1.1.13/`).
4. **Commit** on `main`, including both `1.1.13` spec folders.
5. **Tag and push** — `git tag v1.1.13 && git push max main && git push max v1.1.13`

## Integrator upgrade

```ruby
pod 'BidscubeSDKAppLovin', '1.1.13'
# or
pod 'BidscubeSDKAppLovinLegacy', '1.1.13'
```

```bash
pod install --repo-update
```

No API migration required. MAX adapter class remains `ALBidscubeMediationAdapter`.
