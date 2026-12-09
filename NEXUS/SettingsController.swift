//
//  SettingsController.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Settings window with General, Appearance, Performance and Dock tabs.
//  Every control writes straight to Preferences (UserDefaults); the rest of
//  the app reacts through Preferences/Theme notifications.
//

import Cocoa

final class SettingsController: NSWindowController, NSWindowDelegate {

    private let tabView = NSTabView()

    // General
    private let launchAtLoginCheckbox = NSButton(checkboxWithTitle: "Launch NEXUS at login", target: nil, action: nil)
    private let launchAtLoginNote = NSTextField(labelWithString: "")
    private let startMinimizedCheckbox = NSButton(checkboxWithTitle: "Start minimized", target: nil, action: nil)
    private let widgetsCheckbox = NSButton(checkboxWithTitle: "Show dashboard widgets", target: nil, action: nil)
    private let hotKeyCheckbox = NSButton(checkboxWithTitle: "Open search from anywhere with \u{2325}Space", target: nil, action: nil)
    private let hotKeyNote = NSTextField(labelWithString: "")

    // Appearance
    private let appearancePopUp = NSPopUpButton()
    private let accentPopUp = NSPopUpButton()
    private let wallpaperPopUp = NSPopUpButton()
    private let wallpaperPathLabel = NSTextField(labelWithString: "")
    private let opacitySlider = NSSlider()
    private let radiusSlider = NSSlider()

    // Performance
    private let lowPerformanceCheckbox = NSButton(checkboxWithTitle: "Low Performance Mode", target: nil, action: nil)
    private let animationsCheckbox = NSButton(checkboxWithTitle: "Disable animations", target: nil, action: nil)
    private let blurCheckbox = NSButton(checkboxWithTitle: "Reduce blur (use solid panels)", target: nil, action: nil)
    private let shadowsCheckbox = NSButton(checkboxWithTitle: "Reduce shadows", target: nil, action: nil)
    private let hardwareNote = NSTextField(wrappingLabelWithString: "")

    // Dock
    private let showDockCheckbox = NSButton(checkboxWithTitle: "Show NEXUS dock", target: nil, action: nil)
    private let dockSizeSlider = NSSlider()
    private let dockPositionPopUp = NSPopUpButton()
    private let favoritesTable = NSTableView()
    private let removeFavoriteButton = NSButton(title: "Remove", target: nil, action: nil)
    private let moveUpButton = NSButton(title: "Move Up", target: nil, action: nil)
    private let moveDownButton = NSButton(title: "Move Down", target: nil, action: nil)

    private var favoriteApps: [AppEntry] = []

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 430),
                              styleMask: [.titled, .closable],
                              backing: .buffered,
                              defer: true)
        window.title = "NEXUS Settings"
        window.isReleasedWhenClosed = false
        super.init(window: window)
        window.delegate = self
        buildUI()
        window.center()

        NotificationCenter.default.addObserver(self, selector: #selector(preferencesDidChange(_:)),
                                               name: Preferences.didChangeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(preferencesDidChange(_:)),
                                               name: AppScanner.didUpdateNotification, object: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("SettingsController is created in code")
    }

    func show() {
        syncFromPreferences()
        refreshLoginItemState()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: Building

    private func buildUI() {
        guard let content = window?.contentView else { return }
        tabView.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(tabView)
        NSLayoutConstraint.activate([
            tabView.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 14),
            tabView.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -14),
            tabView.topAnchor.constraint(equalTo: content.topAnchor, constant: 12),
            tabView.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -14)
        ])
        addTab("General", buildGeneral())
        addTab("Appearance", buildAppearance())
        addTab("Performance", buildPerformance())
        addTab("Dock", buildDock())
    }

    private func addTab(_ title: String, _ view: NSView) {
        let item = NSTabViewItem(identifier: title)
        item.label = title
        item.view = view
        tabView.addTabViewItem(item)
    }

    /// A vertical stack inset inside a tab.
    private func page(_ views: [NSView]) -> NSView {
        let container = NSView()
        let stack = NSStackView(views: views)
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 10
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -20),
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 18)
        ])
        return container
    }

    private func row(_ title: String, _ control: NSView) -> NSView {
        let label = NSTextField(labelWithString: title)
        label.alignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        label.widthAnchor.constraint(equalToConstant: 130).isActive = true
        let stack = NSStackView(views: [label, control])
        stack.orientation = .horizontal
        stack.spacing = 10
        stack.alignment = .centerY
        return stack
    }

    private func note(_ field: NSTextField) -> NSTextField {
        field.font = NSFont.systemFont(ofSize: 11)
        field.textColor = .secondaryLabelColor
        field.preferredMaxLayoutWidth = 440
        return field
    }

    private func wire(_ control: NSControl, _ action: Selector) {
        control.target = self
        control.action = action
    }

    private func buildGeneral() -> NSView {
        wire(launchAtLoginCheckbox, #selector(launchAtLoginChanged(_:)))
        wire(startMinimizedCheckbox, #selector(generalChanged(_:)))
        wire(widgetsCheckbox, #selector(generalChanged(_:)))
        wire(hotKeyCheckbox, #selector(generalChanged(_:)))
        _ = note(launchAtLoginNote)
        _ = note(hotKeyNote)
        launchAtLoginNote.stringValue = "Adds NEXUS to System Preferences \u{203A} Users & Groups \u{203A} Login Items."

        let reset = NSButton(title: "Reset All Settings\u{2026}", target: self, action: #selector(resetSettings(_:)))
        let about = NSButton(title: "About NEXUS", target: self, action: #selector(showAbout(_:)))
        let buttons = NSStackView(views: [about, reset])
        buttons.spacing = 10

        let credit = note(NSTextField(labelWithString: "NEXUS Desktop \u{2014} Tahoe Edition \(appVersion) \u{00B7} Created by Jomar Andres"))

        return page([launchAtLoginCheckbox, launchAtLoginNote, startMinimizedCheckbox, widgetsCheckbox,
                     hotKeyCheckbox, hotKeyNote, spacer(10), buttons, spacer(6), credit])
    }

    private func buildAppearance() -> NSView {
        appearancePopUp.addItems(withTitles: ["Dark", "Light"])
        wire(appearancePopUp, #selector(appearanceChanged(_:)))

        for accent in Preferences.AccentColor.allCases {
            accentPopUp.addItem(withTitle: accent.title)
            accentPopUp.lastItem?.image = swatch(for: accent)
            accentPopUp.lastItem?.representedObject = accent.rawValue
        }
        wire(accentPopUp, #selector(appearanceChanged(_:)))

        for wallpaper in Preferences.Wallpaper.allCases {
            wallpaperPopUp.addItem(withTitle: wallpaper.title)
            wallpaperPopUp.lastItem?.representedObject = wallpaper.rawValue
        }
        wire(wallpaperPopUp, #selector(wallpaperChanged(_:)))
        _ = note(wallpaperPathLabel)
        wallpaperPathLabel.lineBreakMode = .byTruncatingMiddle

        configureSlider(opacitySlider, Preferences.transparencyRange, #selector(appearanceChanged(_:)))
        configureSlider(radiusSlider, Preferences.cornerRadiusRange, #selector(appearanceChanged(_:)))

        return page([row("Appearance:", appearancePopUp),
                     row("Accent color:", accentPopUp),
                     row("Wallpaper:", wallpaperPopUp),
                     row("", wallpaperPathLabel),
                     row("Glass opacity:", opacitySlider),
                     row("Corner radius:", radiusSlider)])
    }

    private func buildPerformance() -> NSView {
        wire(lowPerformanceCheckbox, #selector(performanceChanged(_:)))
        wire(animationsCheckbox, #selector(performanceChanged(_:)))
        wire(blurCheckbox, #selector(performanceChanged(_:)))
        wire(shadowsCheckbox, #selector(performanceChanged(_:)))
        lowPerformanceCheckbox.font = NSFont.systemFont(ofSize: 13, weight: .semibold)

        let lowNote = note(NSTextField(wrappingLabelWithString:
            "Turns off blur, shadows and animations, uses solid panels, and refreshes widgets every 5 minutes instead of every minute. Recommended for the 2010 MacBook Air."))
        _ = note(hardwareNote)
        let detected = SystemInfo.isLegacyMacBookAir
            ? "Detected \(SystemInfo.modelName) \u{2014} Low Performance Mode is a good fit for this Mac."
            : "Detected \(SystemInfo.modelName)."
        hardwareNote.stringValue = detected

        let individual = NSTextField(labelWithString: "Or choose individually:")
        individual.font = NSFont.systemFont(ofSize: 12, weight: .medium)

        return page([lowPerformanceCheckbox, lowNote, spacer(6), individual,
                     animationsCheckbox, blurCheckbox, shadowsCheckbox, spacer(8), hardwareNote])
    }

    private func buildDock() -> NSView {
        wire(showDockCheckbox, #selector(dockChanged(_:)))
        configureSlider(dockSizeSlider, Preferences.dockIconSizeRange, #selector(dockChanged(_:)))
        for position in Preferences.DockPosition.allCases {
            dockPositionPopUp.addItem(withTitle: position.title)
            dockPositionPopUp.lastItem?.representedObject = position.rawValue
        }
        wire(dockPositionPopUp, #selector(dockChanged(_:)))

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("favorite"))
        column.title = "Dock Apps (Favorites)"
        column.width = 420
        favoritesTable.addTableColumn(column)
        favoritesTable.dataSource = self
        favoritesTable.delegate = self
        favoritesTable.rowHeight = 24
        favoritesTable.usesAlternatingRowBackgroundColors = true

        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = favoritesTable
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        NSLayoutConstraint.activate([
            scroll.widthAnchor.constraint(equalToConstant: 440),
            scroll.heightAnchor.constraint(equalToConstant: 140)
        ])

        wire(removeFavoriteButton, #selector(removeFavorite(_:)))
        wire(moveUpButton, #selector(moveFavoriteUp(_:)))
        wire(moveDownButton, #selector(moveFavoriteDown(_:)))
        let buttons = NSStackView(views: [removeFavoriteButton, moveUpButton, moveDownButton])
        buttons.spacing = 8

        let hint = note(NSTextField(labelWithString: "Add apps by right-clicking them in the library and choosing \u{201C}Add to Dock\u{201D}."))

        return page([showDockCheckbox,
                     row("Icon size:", dockSizeSlider),
                     row("Position:", dockPositionPopUp),
                     scroll, buttons, hint])
    }

    private func configureSlider(_ slider: NSSlider, _ range: ClosedRange<Double>, _ action: Selector) {
        slider.minValue = range.lowerBound
        slider.maxValue = range.upperBound
        slider.isContinuous = true
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.widthAnchor.constraint(equalToConstant: 220).isActive = true
        wire(slider, action)
    }

    private func spacer(_ height: CGFloat) -> NSView {
        let view = NSView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: height).isActive = true
        return view
    }

    private func swatch(for accent: Preferences.AccentColor) -> NSImage {
        let theme = Theme(appearance: .dark, accentChoice: accent, blurEnabled: false, shadowsEnabled: false,
                          animationsEnabled: false, glassOpacity: 1, cornerRadius: 0)
        let color = theme.accent
        return NSImage(size: NSSize(width: 12, height: 12), flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
            return true
        }
    }

    private var appVersion: String {
        return Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    }

    // MARK: Sync

    @objc private func preferencesDidChange(_ note: Notification) {
        if window?.isVisible == true { syncFromPreferences() }
    }

    private func syncFromPreferences() {
        let prefs = Preferences.shared
        startMinimizedCheckbox.state = prefs.startMinimized ? .on : .off
        widgetsCheckbox.state = prefs.showWidgets ? .on : .off
        hotKeyCheckbox.state = prefs.globalHotKeyEnabled ? .on : .off
        hotKeyNote.stringValue = (prefs.globalHotKeyEnabled && !HotKey.shared.isRegistered)
            ? "\u{2325}Space is in use by another app, so the shortcut could not be registered."
            : "Works even when NEXUS is in the background. No special permissions needed."

        appearancePopUp.selectItem(at: prefs.appearance == .dark ? 0 : 1)
        selectItem(in: accentPopUp, raw: prefs.accentColor.rawValue)
        selectItem(in: wallpaperPopUp, raw: prefs.wallpaper.rawValue)
        if prefs.wallpaper == .custom, let path = prefs.customWallpaperPath {
            wallpaperPathLabel.stringValue = path
        } else {
            wallpaperPathLabel.stringValue = ""
        }
        opacitySlider.doubleValue = prefs.glassOpacity
        radiusSlider.doubleValue = prefs.cornerRadius

        let low = prefs.lowPerformanceMode
        lowPerformanceCheckbox.state = low ? .on : .off
        animationsCheckbox.state = (low || prefs.disableAnimations) ? .on : .off
        blurCheckbox.state = (low || prefs.reduceBlur) ? .on : .off
        shadowsCheckbox.state = (low || prefs.reduceShadows) ? .on : .off
        // Low Performance Mode implies all three, so lock them while it is on.
        for box in [animationsCheckbox, blurCheckbox, shadowsCheckbox] { box.isEnabled = !low }
        opacitySlider.isEnabled = true

        showDockCheckbox.state = prefs.showDock ? .on : .off
        dockSizeSlider.doubleValue = prefs.dockIconSize
        selectItem(in: dockPositionPopUp, raw: prefs.dockPosition.rawValue)
        for control in [dockSizeSlider, dockPositionPopUp] as [NSControl] { control.isEnabled = prefs.showDock }

        favoriteApps = prefs.favoritePaths.compactMap { AppScanner.shared.app(atPath: $0) }
        favoritesTable.reloadData()
        updateFavoriteButtons()
    }

    private func selectItem(in popUp: NSPopUpButton, raw: String) {
        if let index = popUp.itemArray.firstIndex(where: { ($0.representedObject as? String) == raw }) {
            popUp.selectItem(at: index)
        }
    }

    private func refreshLoginItemState() {
        launchAtLoginCheckbox.isEnabled = false
        LoginItem.isEnabled { [weak self] enabled in
            self?.launchAtLoginCheckbox.state = enabled ? .on : .off
            self?.launchAtLoginCheckbox.isEnabled = true
        }
    }

    // MARK: Actions

    @objc private func launchAtLoginChanged(_ sender: NSButton) {
        let enable = sender.state == .on
        sender.isEnabled = false
        LoginItem.setEnabled(enable) { [weak self] error in
            sender.isEnabled = true
            if let error = error {
                sender.state = enable ? .off : .on
                self?.launchAtLoginNote.stringValue = "Could not change Login Items: \(error)"
            } else {
                self?.launchAtLoginNote.stringValue = enable
                    ? "NEXUS will open when you log in."
                    : "Adds NEXUS to System Preferences \u{203A} Users & Groups \u{203A} Login Items."
            }
        }
    }

    @objc private func generalChanged(_ sender: Any?) {
        let prefs = Preferences.shared
        prefs.performBatch {
            prefs.startMinimized = startMinimizedCheckbox.state == .on
            prefs.showWidgets = widgetsCheckbox.state == .on
            prefs.globalHotKeyEnabled = hotKeyCheckbox.state == .on
        }
    }

    @objc private func appearanceChanged(_ sender: Any?) {
        let prefs = Preferences.shared
        prefs.performBatch {
            prefs.appearance = appearancePopUp.indexOfSelectedItem == 1 ? .light : .dark
            if let raw = accentPopUp.selectedItem?.representedObject as? String,
               let accent = Preferences.AccentColor(rawValue: raw) {
                prefs.accentColor = accent
            }
            prefs.glassOpacity = opacitySlider.doubleValue
            prefs.cornerRadius = radiusSlider.doubleValue.rounded()
        }
    }

    @objc private func wallpaperChanged(_ sender: Any?) {
        guard let raw = wallpaperPopUp.selectedItem?.representedObject as? String,
              let wallpaper = Preferences.Wallpaper(rawValue: raw) else { return }
        if wallpaper == .custom {
            WallpaperManager.shared.chooseCustomImage(for: window) { [weak self] _ in
                self?.syncFromPreferences()
            }
        } else {
            Preferences.shared.wallpaper = wallpaper
        }
    }

    @objc private func performanceChanged(_ sender: Any?) {
        let prefs = Preferences.shared
        prefs.performBatch {
            prefs.lowPerformanceMode = lowPerformanceCheckbox.state == .on
            if !prefs.lowPerformanceMode {
                prefs.disableAnimations = animationsCheckbox.state == .on
                prefs.reduceBlur = blurCheckbox.state == .on
                prefs.reduceShadows = shadowsCheckbox.state == .on
            }
        }
        syncFromPreferences()
    }

    @objc private func dockChanged(_ sender: Any?) {
        let prefs = Preferences.shared
        prefs.performBatch {
            prefs.showDock = showDockCheckbox.state == .on
            prefs.dockIconSize = dockSizeSlider.doubleValue.rounded()
            if let raw = dockPositionPopUp.selectedItem?.representedObject as? String,
               let position = Preferences.DockPosition(rawValue: raw) {
                prefs.dockPosition = position
            }
        }
    }

    @objc private func removeFavorite(_ sender: Any?) {
        let row = favoritesTable.selectedRow
        guard row >= 0 && row < favoriteApps.count else { return }
        Preferences.shared.toggleFavorite(path: favoriteApps[row].path)
    }

    @objc private func moveFavoriteUp(_ sender: Any?) { moveSelectedFavorite(by: -1) }
    @objc private func moveFavoriteDown(_ sender: Any?) { moveSelectedFavorite(by: 1) }

    private func moveSelectedFavorite(by offset: Int) {
        let row = favoritesTable.selectedRow
        guard row >= 0 && row < favoriteApps.count else { return }
        let paths = Preferences.shared.favoritePaths
        guard let source = paths.firstIndex(of: favoriteApps[row].path) else { return }
        let destination = source + offset
        guard destination >= 0 && destination < paths.count else { return }
        Preferences.shared.moveFavorite(from: source, to: destination)
        let newRow = row + offset
        if newRow >= 0 && newRow < favoritesTable.numberOfRows {
            favoritesTable.selectRowIndexes(IndexSet(integer: newRow), byExtendingSelection: false)
        }
    }

    private func updateFavoriteButtons() {
        let row = favoritesTable.selectedRow
        let valid = row >= 0 && row < favoriteApps.count
        removeFavoriteButton.isEnabled = valid
        moveUpButton.isEnabled = valid && row > 0
        moveDownButton.isEnabled = valid && row < favoriteApps.count - 1
    }

    @objc private func resetSettings(_ sender: Any?) {
        guard let window = window else { return }
        let alert = NSAlert()
        alert.messageText = "Reset all NEXUS settings?"
        alert.informativeText = "Appearance, performance and dock settings, favorites, recently opened apps and search history will be reset. Your applications are not affected."
        alert.addButton(withTitle: "Reset")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        alert.beginSheetModal(for: window) { [weak self] response in
            guard response == .alertFirstButtonReturn else { return }
            Preferences.shared.resetAll()
            self?.syncFromPreferences()
        }
    }

    @objc private func showAbout(_ sender: Any?) {
        (NSApp.delegate as? AppDelegate)?.showAbout(sender)
    }
}

// MARK: - Favorites table

extension SettingsController: NSTableViewDataSource, NSTableViewDelegate {

    func numberOfRows(in tableView: NSTableView) -> Int {
        return favoriteApps.count
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let identifier = NSUserInterfaceItemIdentifier("FavoriteCell")
        let cell: NSTableCellView
        if let reused = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView {
            cell = reused
        } else {
            cell = NSTableCellView()
            cell.identifier = identifier
            let icon = NSImageView()
            icon.translatesAutoresizingMaskIntoConstraints = false
            let label = NSTextField(labelWithString: "")
            label.translatesAutoresizingMaskIntoConstraints = false
            label.lineBreakMode = .byTruncatingTail
            cell.addSubview(icon)
            cell.addSubview(label)
            cell.imageView = icon
            cell.textField = label
            NSLayoutConstraint.activate([
                icon.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 4),
                icon.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
                icon.widthAnchor.constraint(equalToConstant: 18),
                icon.heightAnchor.constraint(equalToConstant: 18),
                label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 6),
                label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -4),
                label.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
            ])
        }
        let app = favoriteApps[row]
        cell.textField?.stringValue = app.name
        let path = app.path
        cell.objectValue = path
        cell.imageView?.image = IconCache.shared.cachedIcon(forPath: path, size: 18)
        if cell.imageView?.image == nil {
            IconCache.shared.icon(forPath: path, size: 18) { [weak cell] image in
                guard let cell = cell, (cell.objectValue as? String) == path else { return }
                cell.imageView?.image = image
            }
        }
        return cell
    }

    func tableViewSelectionDidChange(_ notification: Notification) {
        updateFavoriteButtons()
    }
}
