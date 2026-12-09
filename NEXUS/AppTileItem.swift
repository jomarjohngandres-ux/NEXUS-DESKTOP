//
//  AppTileItem.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  One application tile (icon + name) in the dashboard grid, with a hover
//  highlight and a right-click menu (Open, Add/Remove Dock, Show in Finder).
//

import Cocoa

/// The tile's view: tracks hover and supplies the context menu.
final class AppTileView: NSView {

    var onHoverChange: ((Bool) -> Void)?
    var menuProvider: (() -> NSMenu?)?
    private var trackingArea: NSTrackingArea?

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

    override func mouseEntered(with event: NSEvent) { onHoverChange?(true) }
    override func mouseExited(with event: NSEvent) { onHoverChange?(false) }

    override func menu(for event: NSEvent) -> NSMenu? {
        return menuProvider?()
    }
}

final class AppTileItem: NSCollectionViewItem {

    static let identifier = NSUserInterfaceItemIdentifier("NexusAppTile")
    static let itemSize = NSSize(width: 108, height: 112)
    static let iconSize: CGFloat = 64

    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private let favoriteBadge = NSView()
    private var app: AppEntry?
    private var isHovered = false

    override func loadView() {
        let tile = AppTileView(frame: NSRect(origin: .zero, size: AppTileItem.itemSize))
        tile.wantsLayer = true
        tile.layer?.cornerRadius = 12
        tile.onHoverChange = { [weak self] hovered in
            self?.isHovered = hovered
            self?.updateHighlight()
        }
        tile.menuProvider = { [weak self] in self?.contextMenu() }

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyUpOrDown
        tile.addSubview(iconView)

        nameLabel.translatesAutoresizingMaskIntoConstraints = false
        nameLabel.alignment = .center
        nameLabel.font = NSFont.systemFont(ofSize: 11, weight: .medium)
        nameLabel.maximumNumberOfLines = 2
        nameLabel.lineBreakMode = .byTruncatingTail
        nameLabel.cell?.truncatesLastVisibleLine = true
        tile.addSubview(nameLabel)

        // Small accent dot = this app is in the dock.
        favoriteBadge.translatesAutoresizingMaskIntoConstraints = false
        favoriteBadge.wantsLayer = true
        favoriteBadge.layer?.cornerRadius = 3.5
        favoriteBadge.isHidden = true
        tile.addSubview(favoriteBadge)

        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: tile.topAnchor, constant: 8),
            iconView.centerXAnchor.constraint(equalTo: tile.centerXAnchor),
            iconView.widthAnchor.constraint(equalToConstant: AppTileItem.iconSize),
            iconView.heightAnchor.constraint(equalToConstant: AppTileItem.iconSize),

            nameLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 6),
            nameLabel.leadingAnchor.constraint(equalTo: tile.leadingAnchor, constant: 4),
            nameLabel.trailingAnchor.constraint(equalTo: tile.trailingAnchor, constant: -4),

            favoriteBadge.topAnchor.constraint(equalTo: tile.topAnchor, constant: 8),
            favoriteBadge.trailingAnchor.constraint(equalTo: tile.trailingAnchor, constant: -12),
            favoriteBadge.widthAnchor.constraint(equalToConstant: 7),
            favoriteBadge.heightAnchor.constraint(equalToConstant: 7)
        ])

        view = tile
        imageView = iconView
        textField = nameLabel
    }

    func configure(with app: AppEntry) {
        let theme = ThemeManager.shared.current
        self.app = app
        nameLabel.stringValue = app.name
        nameLabel.textColor = theme.primaryText
        view.toolTip = app.name
        view.setAccessibilityLabel(app.name)
        favoriteBadge.layer?.backgroundColor = theme.accent.cgColor
        favoriteBadge.isHidden = !Preferences.shared.isFavorite(path: app.path)

        let path = app.path
        if let cached = IconCache.shared.cachedIcon(forPath: path, size: AppTileItem.iconSize) {
            iconView.image = cached
        } else {
            iconView.image = nil
            IconCache.shared.icon(forPath: path, size: AppTileItem.iconSize) { [weak self] image in
                // The tile may have been reused for another app meanwhile.
                guard let self = self, self.app?.path == path else { return }
                self.iconView.image = image
            }
        }
        updateHighlight()
    }

    override var isSelected: Bool {
        didSet { updateHighlight() }
    }

    override var highlightState: NSCollectionViewItem.HighlightState {
        didSet { updateHighlight() }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        app = nil
        isHovered = false
        iconView.image = nil
    }

    private func updateHighlight() {
        let theme = ThemeManager.shared.current
        let active = isSelected || highlightState == .forSelection
        let color: NSColor
        if active {
            color = theme.selectionFill
        } else if isHovered {
            color = theme.hoverFill
        } else {
            color = .clear
        }
        view.layer?.backgroundColor = color.cgColor
    }

    // MARK: Context menu

    private func contextMenu() -> NSMenu? {
        guard let app = app else { return nil }
        let menu = NSMenu()
        let open = menu.addItem(withTitle: "Open", action: #selector(openApp(_:)), keyEquivalent: "")
        open.target = self
        let favorite = Preferences.shared.isFavorite(path: app.path)
        let dock = menu.addItem(withTitle: favorite ? "Remove from Dock" : "Add to Dock",
                                action: #selector(toggleFavorite(_:)), keyEquivalent: "")
        dock.target = self
        menu.addItem(.separator())
        let reveal = menu.addItem(withTitle: "Show in Finder", action: #selector(reveal(_:)), keyEquivalent: "")
        reveal.target = self
        return menu
    }

    @objc private func openApp(_ sender: Any?) {
        if let app = app { AppLauncher.shared.launch(app) }
    }

    @objc private func toggleFavorite(_ sender: Any?) {
        if let app = app { Preferences.shared.toggleFavorite(path: app.path) }
    }

    @objc private func reveal(_ sender: Any?) {
        if let app = app { AppLauncher.shared.revealInFinder(app) }
    }
}
