import UIKit

enum RewardedClosePrompt {
    static func present(
        from presenter: UIViewController,
        onConfirm: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        let alert = UIAlertController(
            title: RewardedClosePromptCopy.title,
            message: RewardedClosePromptCopy.message,
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: RewardedClosePromptCopy.keepWatching, style: .cancel) { _ in
            onCancel()
        })
        alert.addAction(UIAlertAction(title: RewardedClosePromptCopy.closeWithoutReward, style: .destructive) { _ in
            onConfirm()
        })
        presenter.present(alert, animated: true)
    }
}
