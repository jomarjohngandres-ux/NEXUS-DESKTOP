//
//  GlassPanel.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  A rounded, frosted "glass" container. Uses NSVisualEffectView when blur is
//  enabled and falls back to a plain translucent fill otherwise, which is much
//  cheaper for the 2010 MacBook Air's integrated GPU.
//

import Cocoa

class GlassPanel: NSView {

    var cornerRadius: CGFloat = 16 {
        didSet { applyStyle() }
    }

    var showsBorder: Bool = true {
        didSet { applyStyle() }
    }

    private var effectView: NSVisualEffectView?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        commonInit()
    }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        commonInit()
    }

    private func commonInit() {
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
        NotificationCenter.default.addObserver(self,
                                               selector: #selector(themeDidChange(_:)),
                                               name: ThemeManager.didChangeNotification,
                                               object: nil)
        applyStyle()
    }

    @objc private func themeDidChange(_ note: Notification) {
        applyStyle()
    }

    func applyStyle() {
        let theme = ThemeManager.shared.current
        guard let layer = layer else { return }

        layer.cornerRadius = cornerRadius
        layer.masksToBounds = true
        layer.borderWidth = showsBorder ? 1 : 0
        layer.borderColor = theme.panelBorder.cgColor

        if ThemeManager.shared.blurEnabled {
            let blur = effectView ?? installEffectView()
            blur.material = theme.glassMaterial
            blur.appearance = theme.nsAppearance
            layer.backgroundColor = NSColor.clear.cgColor
        } else {
            effectView?.removeFromSuperview()
            effectView = nil
            layer.backgroundColor = theme.panelFallback.cgColor
        }
    }

    private func installEffectView() -> NSVisualEffectView {
        let blur = NSVisualEffectView()
        blur.translatesAutoresizingMaskIntoConstraints = false
        // Blend with the wallpaper drawn inside our own window.
        blur.blendingMode = .withinWindow
        blur.state = .active
        // Keep the effect view behind any content added by subclasses/clients.
        addSubview(blur, positioned: .below, relativeTo: nil)
        NSLayoutConstraint.activate([
            blur.leadingAnchor.constraint(equalTo: leadingAnchor),
            blur.trailingAnchor.constraint(equalTo: trailingAnchor),
            blur.topAnchor.constraint(equalTo: topAnchor),
            blur.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        effectView = blur
        return blur
    }
}
