//
//  DockView.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  NEXUS's own launcher dock, shown inside the NEXUS window. It is an
//  independent launcher and does not replace or modify the macOS Dock.
//
//  • Contents = Favorites (right-click any app to add/remove).
//  • Hover magnification (skipped when animations are off).
//  • Running-app dots, updated from NSWorkspace launch/terminate
//    notifications — event-driven, no polling.
//

import Cocoa

/// One icon in the dock.
final class DockIconView: NSView {

    let app: AppEntry
    var onClick: ((AppEntry) -> Void)?
    var onRemove: ((AppEntry) -> Void)?

    private let imageView = NSImageView()
    private let indicator = NSView()
    private var trackingArea: NSTrackingArea?
    private let iconSize: CGFloat

    init(app: AppEntry, iconSize: CGFloat) {
        self.app = app
        self.iconSize = iconSize
        super.init(frame: NSRect(x: 0, y: 0, width: iconSize, height: iconSize + 8))
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        toolTip = app.name
        setAccessibilityLabel(app.name)
        setAccessibilityRole(.button)

        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.wantsLayer = true
        addSubview(imageView)

        indicator.translatesAutoresizingMaskIntoConstraints = false
        indicator.wantsLayer = true
        indicator.layer?.cornerRadius = 2
        indicator.isHidden = true
        addSubview(indicator)

        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: iconSize),
            heightAnchor.constraint(equalToConstant: iconSize + 8),
            imageView.topAnchor.constraint(equalTo: topAnchor),
            imageView.centerXAnchor.constraint(equalTo: centerXAnchor),
            imageView.widthAnchor.constraint(equalToConstant: iconSize),
            imageView.heightAnchor.constraint(equalToConstant: iconSize),
            indicator.centerXAnchor.constraint(equalTo: centerXAnchor),
            indicator.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),
            indicator.widthAnchor.constraint(equalToConstant: 4),
            indicator.heightAnchor.constraint(equalToConstant: 4)
        ])

        let path = app.path
        // Render at the largest hover size so magnification stays sharp.
        let renderSize = (iconSize * 1.25).rounded()
        if let cached = IconCache.shared.cachedIcon(forPath: path, size: renderSize) {
            imageView.image = cached
        } else {
            IconCache.shared.icon(forPath: path, size: renderSize) { [weak self] image in
                self?.imageView.image = image
            }
        }
        applyTheme()
    }

    required init?(coder decoder: NSCoder) {
        fatalError("DockIconView is created in code")
    }

    func applyTheme() {
        indicator.layer?.backgroundColor = ThemeManager.shared.current.primaryText.cgColor
    }

    var isRunning: Bool = false {
        didSet { indicator.isHidden = !isRunning }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let area = trackingArea { removeTrackingArea(area) }
        let area = NSTrackingArea(rect: bounds,
                                  options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
                                  owner: self,
                                  userInfo: nil)
        addTrackingArea(area)
        trackingArea = area
    }

    override func mouseEntered(with event: NSEvent) {
        setMagnified(true)
    }

    override func mouseExited(with event: NSEvent) {
        setMagnified(false)
    }

    /// Scales the icon layer around its centre. Uses a Core Animation
    /// transform (GPU-composited, no relayout) and is skipped entirely when
    /// animations are disabled or Low Performance Mode is on.
    private func setMagnified(_ magnified: Bool) {
        guard let layer = imageView.layer else { return }
        let theme = ThemeManager.shared.current
        guard theme.animationsEnabled else {
            layer.transform = CATransform3DIdentity
            return
        }
        let scale: CGFloat = magnified ? 1.2 : 1.0
        let bounds = imageView.bounds
        var transform = CATransform3DIdentity
        // Scale around the bottom-centre so the icon "rises" like the Dock.
        transform = CATransform3DTranslate(transform, bounds.width / 2, 0, 0)
        transform = CATransform3DScale(transform, scale, scale, 1)
        transform = CATransform3DTranslate(transform, -bounds.width / 2, 0, 0)

        let animation = CABasicAnimation(keyPath: "transform")
        animation.fromValue = NSValue(caTransform3D: layer.presentation()?.transform ?? layer.transform)
        animation.toValue = NSValue(caTransform3D: transform)
        animation.duration = 0.12
        animation.timingFunction = CAMediaTimingFunction(name: .easeOut)
        layer.add(animation, forKey: "magnify")
        layer.transform = transform
    }

    override func mouseDown(with event: NSEvent) {
        imageView.alphaValue = 0.6
    }

    override func mouseUp(with event: NSEvent) {
        imageView.alphaValue = 1
        let point = convert(event.locationInWindow, from: nil)
        if bounds.contains(point) {
            onClick?(app)
        }
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let open = menu.addItem(withTitle: "Open", action: #selector(openItem(_:)), keyEquivalent: "")
        open.target = self
        let reveal = menu.addItem(withTitle: "Show in Finder", action: #selector(revealItem(_:)), keyEquivalent: "")
        reveal.target = self
        menu.addItem(.separator())
        let remove = menu.addItem(withTitle: "Remove from Dock", action: #selector(removeItem(_:)), keyEquivalent: "")
        remove.target = self
        return menu
    }

    @objc private func openItem(_ sender: Any?) { onClick?(app) }
    @objc private func revealItem(_ sender: Any?) { AppLauncher.shared.revealInFinder(app) }
    @objc private func removeItem(_ sender: Any?) { onRemove?(app) }
}

/// The dock bar itself.
final class DockView: NSView {

    private let background = GlassPanel()
    private let stack = NSStackView()
    private let emptyLabel = NSTextField(labelWithString: "Right-click an app \u{203A} Add to Dock")
    private var icons: [DockIconView] = []
    private var stackConstraints: [NSLayoutConstraint] = []

    private(set) var position: Preferences.DockPosition = .bottom
    private(set) var iconSize: CGFloat = 48

    /// Thickness of the dock across its short axis, for layout by the parent.
    var thickness: CGFloat { return iconSize + 26 }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        build()
    }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        build()
    }

    private func build() {
        translatesAutoresizingMaskIntoConstraints = false
        addSubview(background)
        NSLayoutConstraint.activate([
            background.leadingAnchor.constraint(equalTo: leadingAnchor),
            background.trailingAnchor.constraint(equalTo: trailingAnchor),
            background.topAnchor.constraint(equalTo: topAnchor),
            background.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])

        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.spacing = 10
        stack.distribution = .fill
        addSubview(stack)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.font = NSFont.systemFont(ofSize: 12)
        emptyLabel.isHidden = true
        addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            emptyLabel.centerXAnchor.constraint(equalTo: centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        let workspaceCenter = NSWorkspace.shared.notificationCenter
        workspaceCenter.addObserver(self, selector: #selector(runningAppsChanged(_:)),
                                    name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        workspaceCenter.addObserver(self, selector: #selector(runningAppsChanged(_:)),
                                    name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(themeDidChange(_:)),
                                               name: ThemeManager.didChangeNotification, object: nil)
    }

    deinit {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    // MARK: Configuration

    func configure(position: Preferences.DockPosition, iconSize: CGFloat) {
        self.position = position
        self.iconSize = iconSize
        stack.orientation = (position == .bottom) ? .horizontal : .vertical
        stack.alignment = (position == .bottom) ? .bottom : .centerX
        NSLayoutConstraint.deactivate(stackConstraints)
        stackConstraints = [
            stack.centerXAnchor.constraint(equalTo: centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: leadingAnchor, constant: 12),
            stack.topAnchor.constraint(greaterThanOrEqualTo: topAnchor, constant: 8)
        ]
        NSLayoutConstraint.activate(stackConstraints)
        reload()
    }

    /// Rebuilds the icons from the favorites list.
    func reload() {
        for icon in icons {
            stack.removeView(icon)
        }
        icons = []

        let favorites = Preferences.shared.favoritePaths.compactMap { AppScanner.shared.app(atPath: $0) }
        for app in favorites {
            let icon = DockIconView(app: app, iconSize: iconSize)
            icon.onClick = { app in AppLauncher.shared.launch(app) }
            icon.onRemove = { app in Preferences.shared.toggleFavorite(path: app.path) }
            stack.addArrangedSubview(icon)
            icons.append(icon)
        }
        emptyLabel.isHidden = !icons.isEmpty || !AppScanner.shared.hasCompletedScan
        applyTheme()
        updateRunningIndicators()
    }

    /// Natural length along the dock's long axis.
    var preferredLength: CGFloat {
        let count = CGFloat(max(icons.count, 1))
        let content = count * iconSize + (count - 1) * stack.spacing
        return max(content + 32, icons.isEmpty ? 260 : 0)
    }

    // MARK: Updates

    @objc private func runningAppsChanged(_ note: Notification) {
        updateRunningIndicators()
    }

    @objc private func themeDidChange(_ note: Notification) {
        applyTheme()
    }

    private func applyTheme() {
        emptyLabel.textColor = ThemeManager.shared.current.secondaryText
        icons.forEach { $0.applyTheme() }
    }

    private func updateRunningIndicators() {
        var runningPaths = Set<String>()
        var runningIDs = Set<String>()
        for app in NSWorkspace.shared.runningApplications {
            if let path = app.bundleURL?.resolvingSymlinksInPath().path { runningPaths.insert(path) }
            if let id = app.bundleIdentifier { runningIDs.insert(id) }
        }
        for icon in icons {
            let path = icon.app.url.resolvingSymlinksInPath().path
            var running = runningPaths.contains(path)
            if !running, let id = icon.app.bundleIdentifier { running = runningIDs.contains(id) }
            icon.isRunning = running
        }
    }
}
