import Foundation

/// Rewarded vs interstitial close/skip rules. Pure so unit tests can cover the product rules.
enum RewardedPlaybackPolicy {
    static func allowsSkip(isRewarded: Bool) -> Bool {
        !isRewarded
    }

    static func requiresCloseConfirmation(isRewarded: Bool, videoCompleted: Bool) -> Bool {
        isRewarded && !videoCompleted
    }
}

/// A rewarded view counts only when the video reaches the end without an early leave.
enum RewardedViewCredit {
    static func shouldCountCompletedView(
        reachedEnd: Bool,
        earlyDismiss: Bool,
        appLeftBeforeEnd: Bool
    ) -> Bool {
        reachedEnd && !earlyDismiss && !appLeftBeforeEnd
    }
}

enum RewardedClosePromptCopy {
    static let title = "Close this video?"
    static let message = "If you close now, you will not receive the reward."
    static let keepWatching = "Keep watching"
    static let closeWithoutReward = "Close without reward"
}
