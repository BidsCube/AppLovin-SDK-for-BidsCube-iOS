import UIKit

#if BIDSCUBE_LEGACY_VIDEO
typealias BidscubeDefaultVideoHandler = LegacyVideoAdHandler
#else
typealias BidscubeDefaultVideoHandler = IMAVideoAdHandler
#endif

extension VideoAdView {
    var activeVideoHandler: BidscubeDefaultVideoHandler? {
        get { videoHandlerStorage as? BidscubeDefaultVideoHandler }
        set { videoHandlerStorage = newValue }
    }

    func attachDefaultVideoHandler(_ handler: BidscubeDefaultVideoHandler) {
        handler.setPlacementInfo(placementId, callback: callback)
        handler.setRequiresReward(requiresReward)
        handler.setParentViewController(parentViewController)
        addSubview(handler)
        handler.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            handler.topAnchor.constraint(equalTo: topAnchor),
            handler.leadingAnchor.constraint(equalTo: leadingAnchor),
            handler.trailingAnchor.constraint(equalTo: trailingAnchor),
            handler.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        handler.layoutIfNeeded()
        activeVideoHandler = handler
    }

    func startDefaultVideoLoad(vastXML: String? = nil, vastURL: String? = nil) {
        #if BIDSCUBE_LEGACY_VIDEO
        let handler = LegacyVideoAdHandler()
        attachDefaultVideoHandler(handler)
        if let vastXML {
            handler.loadVAST(source: vastXML, isURL: false, clickURL: clickURL)
        } else if let vastURL {
            handler.loadVAST(source: vastURL, isURL: true, clickURL: clickURL)
        }
        #else
        if let vastXML {
            let source = VastParser.sanitizeForPlayback(vastXML)
            if VastParser.parseInlineAd(from: source) != nil {
                startNativeProgressivePlayback(source: source, isURL: false)
            } else {
                startIMAPlayback(vastXML: source, vastURL: nil)
            }
        } else if let vastURL {
            startIMAPlayback(vastXML: nil, vastURL: vastURL)
        }
        #endif
        webView.isHidden = true
    }

    func cleanupVideoHandler() {
        (videoHandlerStorage as? LegacyVideoAdHandler)?.cleanup()
        #if !BIDSCUBE_LEGACY_VIDEO
        (videoHandlerStorage as? IMAVideoAdHandler)?.cleanup()
        #endif
        videoHandlerStorage?.removeFromSuperview()
        videoHandlerStorage = nil
    }

    func refreshVideoHandlerLayout() {
        videoHandlerStorage?.layoutSubviews()
    }

    /// Rebind IMA to the current view-controller hierarchy after fullscreen layout changes.
    func rebindIMAViewControllerIfNeeded() {
        #if !BIDSCUBE_LEGACY_VIDEO
        (videoHandlerStorage as? IMAVideoAdHandler)?.rebindViewControllerIfNeeded()
        #endif
    }

    #if !BIDSCUBE_LEGACY_VIDEO
    private func startNativeProgressivePlayback(source: String, isURL: Bool) {
        Logger.player("Using AVPlayer for inline progressive VAST placement \(placementId)")
        let handler = LegacyVideoAdHandler()
        handler.setPlacementInfo(placementId, callback: callback)
        handler.setRequiresReward(requiresReward)
        handler.setParentViewController(parentViewController)
        addSubview(handler)
        handler.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            handler.topAnchor.constraint(equalTo: topAnchor),
            handler.leadingAnchor.constraint(equalTo: leadingAnchor),
            handler.trailingAnchor.constraint(equalTo: trailingAnchor),
            handler.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        handler.layoutIfNeeded()
        videoHandlerStorage = handler
        handler.loadVAST(source: source, isURL: isURL, clickURL: clickURL)
    }

    private func startIMAPlayback(vastXML: String?, vastURL: String?) {
        Logger.player("Using IMA player for wrapper/tag VAST placement \(placementId)")
        if let vastXML {
            let handler = IMAVideoAdHandler(vastXML: vastXML, clickURL: clickURL)
            attachDefaultVideoHandler(handler)
            DispatchQueue.main.async { handler.loadAd() }
        } else if let vastURL {
            let handler = IMAVideoAdHandler(vastURL: vastURL, clickURL: clickURL)
            attachDefaultVideoHandler(handler)
            DispatchQueue.main.async { handler.loadAd() }
        }
    }
    #endif
}
