import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import BidscubeSDKAppLovin
#else
@testable import BidscubeSDK
#endif

struct RewardedPlaybackPolicyTests {
    @Test func rewardedHidesSkip() {
        #expect(!RewardedPlaybackPolicy.allowsSkip(isRewarded: true))
    }

    @Test func interstitialKeepsSkip() {
        #expect(RewardedPlaybackPolicy.allowsSkip(isRewarded: false))
    }

    @Test func rewardedCloseBeforeEndRequiresWarning() {
        #expect(RewardedPlaybackPolicy.requiresCloseConfirmation(isRewarded: true, videoCompleted: false))
    }

    @Test func rewardedCloseAfterEndDoesNotWarn() {
        #expect(!RewardedPlaybackPolicy.requiresCloseConfirmation(isRewarded: true, videoCompleted: true))
    }

    @Test func interstitialCloseDoesNotWarn() {
        #expect(!RewardedPlaybackPolicy.requiresCloseConfirmation(isRewarded: false, videoCompleted: false))
    }

    @Test func earlyDismissDoesNotCountRewardedView() {
        #expect(!RewardedViewCredit.shouldCountCompletedView(
            reachedEnd: false,
            earlyDismiss: true,
            appLeftBeforeEnd: false
        ))
        #expect(!RewardedGrantPolicy.shouldGrantReward(videoCompleted: false, alwaysRewardUser: false))
    }

    @Test func leavingTheAppBeforeEndDoesNotCountRewardedView() {
        #expect(!RewardedViewCredit.shouldCountCompletedView(
            reachedEnd: true,
            earlyDismiss: false,
            appLeftBeforeEnd: true
        ))
    }

    @Test func finishedRewardedViewCountsAndGrants() {
        #expect(RewardedViewCredit.shouldCountCompletedView(
            reachedEnd: true,
            earlyDismiss: false,
            appLeftBeforeEnd: false
        ))
        #expect(RewardedGrantPolicy.shouldGrantReward(videoCompleted: true, alwaysRewardUser: false))
    }

    @Test func warningCopyStatesRewardIsLost() {
        #expect(RewardedClosePromptCopy.message.contains("will not receive the reward"))
        #expect(RewardedClosePromptCopy.closeWithoutReward.contains("without reward"))
    }
}

@Suite(.serialized)
struct HostAudioSuspensionTests {
    @Test func firstSuspendPausesAndMatchingResumeRestores() {
        let counter = HostAudioSuspensionCounter()
        #expect(counter.suspend())
        #expect(counter.depth == 1)
        #expect(counter.suspendCount == 1)
        #expect(!counter.suspend())
        #expect(counter.depth == 2)
        #expect(counter.suspendCount == 1)
        #expect(!counter.resume())
        #expect(counter.resume())
        #expect(counter.depth == 0)
        #expect(counter.resumeCount == 1)
        #expect(!counter.resume())
    }

    @Test func gateNotificationsBracketASingleVideo() {
        HostAudioSessionGate.resetForTesting()
        var suspended = 0
        var resumed = 0
        let suspendToken = NotificationCenter.default.addObserver(
            forName: HostAudioSessionGate.willSuspendNotification,
            object: nil,
            queue: nil
        ) { _ in suspended += 1 }
        let resumeToken = NotificationCenter.default.addObserver(
            forName: HostAudioSessionGate.didResumeNotification,
            object: nil,
            queue: nil
        ) { _ in resumed += 1 }
        defer {
            NotificationCenter.default.removeObserver(suspendToken)
            NotificationCenter.default.removeObserver(resumeToken)
            HostAudioSessionGate.resetForTesting()
        }

        HostAudioSessionGate.suspendForVideoAd()
        HostAudioSessionGate.suspendForVideoAd()
        #expect(suspended == 1)
        #expect(HostAudioSessionGate.suspensionDepthForTesting == 2)

        HostAudioSessionGate.resumeAfterVideoAd()
        #expect(resumed == 0)
        HostAudioSessionGate.resumeAfterVideoAd()
        #expect(resumed == 1)
        #expect(HostAudioSessionGate.suspensionDepthForTesting == 0)
    }
}
