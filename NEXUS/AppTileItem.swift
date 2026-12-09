//
//  AppTileItem.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  One application tile (icon + name) in the dashboard grid.
//

import Cocoa

final class AppTileItem: NSCollectionViewItem {

    static let identifier = NSUserInterfaceItemIdentifier("NexusAppTile")
    static let itemSize = NSSize(width: 108, height: 112)
    static let iconSize: CGFloat = 64

    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "")
    private var representedPath: String?

    override func loadView() {
        let tile = NSView(frame: NSRect(origin: .zero, size: AppTileItem.itemSize))
        tile.wantsLayer = true
        tile.layer?.cornerRadius = 12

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

        NSLayoutConstraint.activate([
            iconView.topAnchor.constraint(equalTo: tile.topAnchor, constant: 8),
            iconView.centerXAnchor.constraint(equalTo: tile.centerXAnchor),
            iconView.widthAnchor.constraint(equalToConstant: AppTileItem.iconSize),
            iconView.heightAnchor.constraint(equalToConstant: AppTileItem.iconSize),

            nameLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 6),
            nameLabel.leadingAnchor.constraint(equalTo: tile.leadingAnchor, constant: 4),
            nameLabel.trailingAnchor.constraint(equalTo: tile.trailingAnchor, constant: -4)
        ])

        view = tile
        imageView = iconView
        textField = nameLabel
    }

    func configure(with app: AppEntry) {
        let theme = ThemeManager.shared.current
        nameLabel.stringValue = app.name
        nameLabel.textColor = theme.primaryText
        view.toolTip = app.name
        view.setAccessibilityLabel(app.name)

        let path = app.path
        representedPath = path
        if let cached = IconCache.shared.cachedIcon(forPath: path, size: AppTileItem.iconSize) {
            iconView.image = cached
        } else {
            iconView.image = nil
            IconCache.shared.icon(forPath: path, size: AppTileItem.iconSize) { [weak self] image in
                // The tile may have been reused for another app meanwhile.
                guard let self = self, self.representedPath == path else { return }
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
        representedPath = nil
        iconView.image = nil
    }

    private func updateHighlight() {
        let theme = ThemeManager.shared.current
        let active = isSelected || highlightState == .forSelection
        view.layer?.backgroundColor = active ? theme.selectionFill.cgColor : NSColor.clear.cgColor
    }
}
