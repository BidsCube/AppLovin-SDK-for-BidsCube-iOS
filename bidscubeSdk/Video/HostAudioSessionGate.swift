import AVFoundation
import Foundation

/// Reference-counted pause of the host app's audio for the duration of a video ad.
/// In-process players pause via notification. On a device the shared session is taken
/// exclusively so other audio (including Unity) stops, then restored on close.
public enum HostAudioSessionGate {
    public static let willSuspendNotification = Notification.Name("com.bidscube.sdk.hostAudioWillSuspend")
    public static let didResumeNotification = Notification.Name("com.bidscube.sdk.hostAudioDidResume")

    private static let counter = HostAudioSuspensionCounter()
    private static var savedCategory: AVAudioSession.Category?
    private static var savedMode: AVAudioSession.Mode?
    private static var savedOptions: AVAudioSession.CategoryOptions?

    static func suspendForVideoAd() {
        let shouldApply = counter.suspend()
        guard shouldApply else { return }
        NotificationCenter.default.post(name: willSuspendNotification, object: nil)
        activateExclusivePlaybackSession()
    }

    static func resumeAfterVideoAd() {
        let shouldApply = counter.resume()
        guard shouldApply else { return }
        restoreHostAudioSession()
        NotificationCenter.default.post(name: didResumeNotification, object: nil)
    }

    static func resetForTesting() {
        counter.reset()
        savedCategory = nil
        savedMode = nil
        savedOptions = nil
    }

    static var suspensionDepthForTesting: Int { counter.depth }
    static var suspendCountForTesting: Int { counter.suspendCount }
    static var resumeCountForTesting: Int { counter.resumeCount }

    private static func activateExclusivePlaybackSession() {
        #if targetEnvironment(simulator)
        return
        #else
        let session = AVAudioSession.sharedInstance()
        savedCategory = session.category
        savedMode = session.mode
        savedOptions = session.categoryOptions
        do {
            try session.setCategory(.playback, mode: .moviePlayback, options: [])
            try session.setActive(true)
        } catch {
            Logger.player("Unable to suspend host audio: \(error.localizedDescription)")
        }
        #endif
    }

    private static func restoreHostAudioSession() {
        #if targetEnvironment(simulator)
        return
        #else
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
            if let savedCategory, let savedMode, let savedOptions {
                try session.setCategory(savedCategory, mode: savedMode, options: savedOptions)
                try session.setActive(true)
            }
        } catch {
            Logger.player("Unable to restore host audio: \(error.localizedDescription)")
        }
        savedCategory = nil
        savedMode = nil
        savedOptions = nil
        #endif
    }
}

final class HostAudioSuspensionCounter {
    private(set) var depth = 0
    private(set) var suspendCount = 0
    private(set) var resumeCount = 0

    func suspend() -> Bool {
        depth += 1
        guard depth == 1 else { return false }
        suspendCount += 1
        return true
    }

    func resume() -> Bool {
        guard depth > 0 else { return false }
        depth -= 1
        guard depth == 0 else { return false }
        resumeCount += 1
        return true
    }

    func reset() {
        depth = 0
        suspendCount = 0
        resumeCount = 0
    }
}
