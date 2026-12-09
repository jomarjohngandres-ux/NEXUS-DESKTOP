//
//  GlassPanel.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  A rounded, frosted "glass" container.
//
//  • Blur on:  NSVisualEffectView (clipped to the rounded shape) + soft shadow.
//  • Blur off: a plain translucent fill — far cheaper for the 2010 MacBook
//              Air's integrated GPU. Used by Low Performance Mode, "Reduce
//              blur", and the system "Reduce transparency" option.
//
//  The panel's own layer is never masked so its shadow can extend outside;
//  only the inner effect view is clipped to the corner radius.
//

import Cocoa

class GlassPanel: NSView {

    /// nil = use the radius from Settings › Appearance.
    var cornerRadius: CGFloat? {
        didSet { applyStyle() }
    }

    var showsBorder: Bool = true {
        didSet { applyStyle() }
    }

    var showsShadow: Bool = true {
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

    var effectiveCornerRadius: CGFloat {
        return cornerRadius ?? ThemeManager.shared.current.cornerRadius
    }

    func applyStyle() {
        let theme = ThemeManager.shared.current
        guard let layer = layer else { return }
        let radius = effectiveCornerRadius

        layer.cornerRadius = radius
        layer.masksToBounds = false
        layer.borderWidth = showsBorder ? 1 : 0
        layer.borderColor = theme.panelBorder.cgColor

        if showsShadow && theme.shadowsEnabled {
            layer.shadowColor = NSColor.black.cgColor
            layer.shadowOpacity = theme.isDark ? 0.35 : 0.18
            layer.shadowRadius = 14
            layer.shadowOffset = CGSize(width: 0, height: -4)
        } else {
            layer.shadowOpacity = 0
        }

        if theme.blurEnabled {
            let blur = effectView ?? installEffectView()
            blur.material = theme.glassMaterial
            blur.appearance = theme.nsAppearance
            blur.alphaValue = theme.glassOpacity
            blur.layer?.cornerRadius = radius
            blur.layer?.masksToBounds = true
            layer.backgroundColor = NSColor.clear.cgColor
        } else {
            effectView?.removeFromSuperview()
            effectView = nil
            layer.backgroundColor = theme.panelFallback.cgColor
        }
        updateShadowPath()
    }

    override func layout() {
        super.layout()
        updateShadowPath()
    }

    /// An explicit shadow path makes Core Animation skip the expensive
    /// per-frame shadow shape calculation.
    private func updateShadowPath() {
        guard let layer = layer, layer.shadowOpacity > 0 else {
            layer?.shadowPath = nil
            return
        }
        let radius = min(effectiveCornerRadius, min(bounds.width, bounds.height) / 2)
        layer.shadowPath = CGPath(roundedRect: bounds, cornerWidth: radius, cornerHeight: radius, transform: nil)
    }

    private func installEffectView() -> NSVisualEffectView {
        let blur = NSVisualEffectView()
        blur.translatesAutoresizingMaskIntoConstraints = false
        blur.wantsLayer = true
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
