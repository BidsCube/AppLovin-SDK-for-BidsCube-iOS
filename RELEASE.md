# Release 1.1.12

Inline VAST video playback fix: progressive mp4 ads load through AVPlayer, padded `MediaFile` CDATA URLs are trimmed, and the simulator audio pipeline no longer fails the ad.

## What changed in 1.1.12

- **VAST sanitization:** leading/trailing whitespace in CDATA media URLs is stripped before playback.
- **IMA:** inline VAST is passed as `adsResponse` (not a `data:` URI); wrappers still use IMA.
- **Modern pod:** inline progressive VAST uses AVPlayer; AVPlayer sources are included in `BidscubeSDKAppLovin`.
- **Simulator:** video-only composition when audio I/O is missing (`-11800` / `-12746`).
- **Teardown:** fullscreen player is not destroyed on every `viewDidDisappear`.

## Release checklist

1. Bump `Constants.sdkVersion` and root `.podspec` files to **1.1.12**.
2. Update `CHANGELOG.md`, `README.md`, `applovin-adapter/README.md`.
3. Run `./scripts/sync-cocoapods-spec.sh` (creates `BidscubeSDKAppLovin/1.1.12/` and `BidscubeSDKAppLovinLegacy/1.1.12/`).
4. **Commit** on `main`, including both `1.1.12` spec folders.
5. **Tag and push** — `git tag v1.1.12 && git push max main && git push max v1.1.12`

## Integrator upgrade

```ruby
pod 'BidscubeSDKAppLovin', '1.1.12'
# or
pod 'BidscubeSDKAppLovinLegacy', '1.1.12'
```

```bash
pod install --repo-update
```

No API migration required. MAX adapter class remains `ALBidscubeMediationAdapter`.
