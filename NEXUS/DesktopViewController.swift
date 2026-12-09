//
//  DesktopViewController.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  The main NEXUS screen: wallpaper, top bar, greeting, widgets, the
//  application library (All / Dock Favorites / Recent) and the NEXUS dock.
//

import Cocoa

final class DesktopViewController: NSViewController {

    private enum LibraryScope: Int {
        case all = 0, favorites, recent
    }

    private let wallpaper = WallpaperView()
    private let topBar = TopBarView()
    private let greetingLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let filterField = NSSearchField()
    private let widgets = WidgetsView()

    private let libraryPanel = GlassPanel()
    private let scopeControl = NSSegmentedControl(labels: ["All Apps", "Dock Favorites", "Recent"],
                                                  trackingMode: .selectOne, target: nil, action: nil)
    private let libraryCount = NSTextField(labelWithString: "")
    private let refreshButton = NSButton()
    private let statusLabel = NSTextField(labelWithString: "")
    private let scrollView = NSScrollView()
    private let collectionView = NSCollectionView()

    private let dock = DockView()

    private let searchController = SearchController()
    private var settingsController: SettingsController?
    private var systemInfoPopover: NSPopover?

    private var displayedApps: [AppEntry] = []
    private var scope: LibraryScope = .all
    private var lastWidgetRefresh = Date.distantPast

    /// Constraints that change with widget visibility and dock position.
    private var dynamicConstraints: [NSLayoutConstraint] = []
    private var appliedLayoutKey = ""
    private var appliedDockKey = ""

    // MARK: Lifecycle

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 1100, height: 720))
        root.wantsLayer = true
        view = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        buildLayout()

        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(libraryDidUpdate(_:)),
                           name: AppScanner.didUpdateNotification, object: nil)
        center.addObserver(self, selector: #selector(themeDidChange(_:)),
                           name: ThemeManager.didChangeNotification, object: nil)
        center.addObserver(self, selector: #selector(preferencesDidChange(_:)),
                           name: Preferences.didChangeNotification, object: nil)

        topBar.onSearch = { [weak self] in self?.toggleSearch() }
        topBar.onToggleAppearance = { ThemeManager.shared.toggleAppearance() }
        topBar.onSettings = { [weak self] in self?.showSettings() }
        topBar.onSystemInfo = { [weak self] anchor in self?.showSystemInfo(from: anchor) }
        topBar.onMinuteTick = { [weak self] in self?.minuteTick() }

        applyTheme()
        applyLayoutPreferences()
        reloadLibrary()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        topBar.startClock()
        updateGreeting()
        refreshWidgetsIfNeeded(force: true)
        view.window?.makeFirstResponder(filterField)
    }

    override func viewDidDisappear() {
        super.viewDidDisappear()
        // No reason to wake up for the clock while the window is hidden.
        topBar.stopClock()
    }

    // MARK: Layout

    private func buildLayout() {
        view.addSubview(wallpaper)

        greetingLabel.translatesAutoresizingMaskIntoConstraints = false
        greetingLabel.font = NSFont.systemFont(ofSize: 28, weight: .semibold)
        greetingLabel.alignment = .center
        view.addSubview(greetingLabel)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = NSFont.systemFont(ofSize: 13)
        subtitleLabel.alignment = .center
        subtitleLabel.stringValue = "Type to filter \u{00B7} \u{2318}F quick search \u{00B7} \u{2325}Space from anywhere"
        view.addSubview(subtitleLabel)

        filterField.translatesAutoresizingMaskIntoConstraints = false
        filterField.placeholderString = "Filter applications"
        filterField.font = NSFont.systemFont(ofSize: 14)
        filterField.sendsSearchStringImmediately = true
        filterField.delegate = self
        filterField.setAccessibilityLabel("Filter applications")
        view.addSubview(filterField)

        view.addSubview(widgets)
        view.addSubview(libraryPanel)
        buildLibraryPanel()
        view.addSubview(dock)
        // Top bar last so it stays above everything else.
        view.addSubview(topBar)

        NSLayoutConstraint.activate([
            wallpaper.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wallpaper.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            wallpaper.topAnchor.constraint(equalTo: view.topAnchor),
            wallpaper.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.heightAnchor.constraint(equalToConstant: TopBarView.height),

            greetingLabel.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 24),
            greetingLabel.centerXAnchor.constraint(equalTo: libraryPanel.centerXAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: greetingLabel.bottomAnchor, constant: 4),
            subtitleLabel.centerXAnchor.constraint(equalTo: libraryPanel.centerXAnchor),

            filterField.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 14),
            filterField.centerXAnchor.constraint(equalTo: libraryPanel.centerXAnchor),
            filterField.widthAnchor.constraint(equalToConstant: 380),

            widgets.leadingAnchor.constraint(equalTo: libraryPanel.leadingAnchor),
            widgets.trailingAnchor.constraint(equalTo: libraryPanel.trailingAnchor)
        ])
    }

    private func buildLibraryPanel() {
        libraryPanel.cornerRadius = nil

        scopeControl.translatesAutoresizingMaskIntoConstraints = false
        scopeControl.selectedSegment = 0
        scopeControl.target = self
        scopeControl.action = #selector(scopeChanged(_:))
        scopeControl.segmentStyle = .rounded
        libraryPanel.addSubview(scopeControl)

        libraryCount.translatesAutoresizingMaskIntoConstraints = false
        libraryCount.font = NSFont.systemFont(ofSize: 12)
        libraryPanel.addSubview(libraryCount)

        refreshButton.translatesAutoresizingMaskIntoConstraints = false
        refreshButton.bezelStyle = .regularSquare
        refreshButton.isBordered = false
        refreshButton.image = Glyphs.refresh
        refreshButton.imagePosition = .imageOnly
        refreshButton.toolTip = "Refresh Application Library (\u{2318}R)"
        refreshButton.setAccessibilityLabel("Refresh application library")
        refreshButton.target = self
        refreshButton.action = #selector(refreshLibrary(_:))
        libraryPanel.addSubview(refreshButton)

        let layout = NSCollectionViewFlowLayout()
        layout.itemSize = AppTileItem.itemSize
        layout.minimumInteritemSpacing = 8
        layout.minimumLineSpacing = 12
        layout.sectionInset = NSEdgeInsets(top: 8, left: 12, bottom: 16, right: 12)

        collectionView.collectionViewLayout = layout
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.isSelectable = true
        collectionView.allowsMultipleSelection = false
        collectionView.backgroundColors = [.clear]
        collectionView.register(AppTileItem.self, forItemWithIdentifier: AppTileItem.identifier)

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = collectionView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        libraryPanel.addSubview(scrollView)

        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        statusLabel.font = NSFont.systemFont(ofSize: 13)
        statusLabel.alignment = .center
        statusLabel.isHidden = true
        libraryPanel.addSubview(statusLabel)

        NSLayoutConstraint.activate([
            scopeControl.topAnchor.constraint(equalTo: libraryPanel.topAnchor, constant: 12),
            scopeControl.leadingAnchor.constraint(equalTo: libraryPanel.leadingAnchor, constant: 16),
            libraryCount.centerYAnchor.constraint(equalTo: scopeControl.centerYAnchor),
            libraryCount.leadingAnchor.constraint(equalTo: scopeControl.trailingAnchor, constant: 10),

            refreshButton.centerYAnchor.constraint(equalTo: scopeControl.centerYAnchor),
            refreshButton.trailingAnchor.constraint(equalTo: libraryPanel.trailingAnchor, constant: -16),
            refreshButton.widthAnchor.constraint(equalToConstant: 22),
            refreshButton.heightAnchor.constraint(equalToConstant: 22),

            scrollView.topAnchor.constraint(equalTo: scopeControl.bottomAnchor, constant: 8),
            scrollView.leadingAnchor.constraint(equalTo: libraryPanel.leadingAnchor, constant: 8),
            scrollView.trailingAnchor.constraint(equalTo: libraryPanel.trailingAnchor, constant: -8),
            scrollView.bottomAnchor.constraint(equalTo: libraryPanel.bottomAnchor, constant: -8),

            statusLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            statusLabel.widthAnchor.constraint(lessThanOrEqualTo: scrollView.widthAnchor, constant: -40)
        ])
    }

    /// Re-pins the widgets, library and dock for the current preferences.
    /// Only rebuilds constraints when a relevant preference actually changed.
    private func applyLayoutPreferences() {
        let prefs = Preferences.shared
        let showDock = prefs.showDock
        let position = prefs.dockPosition
        let iconSize = CGFloat(prefs.dockIconSize)
        let showWidgets = prefs.showWidgets
        let key = "\(showDock)|\(position.rawValue)|\(Int(iconSize))|\(showWidgets)"

        // Rebuild dock icons only when the dock itself or its favorites changed.
        let dockKey = "\(position.rawValue)|\(Int(iconSize))|" + prefs.favoritePaths.joined(separator: "\n")
        if showDock && dockKey != appliedDockKey {
            appliedDockKey = dockKey
            dock.configure(position: position, iconSize: iconSize)
        }
        guard key != appliedLayoutKey else { return }
        appliedLayoutKey = key

        NSLayoutConstraint.deactivate(dynamicConstraints)
        var constraints: [NSLayoutConstraint] = []
        let margin: CGFloat = 32
        let gap: CGFloat = 16

        dock.isHidden = !showDock
        widgets.isHidden = !showWidgets

        // Widgets row (or nothing) sits under the filter field.
        let libraryTopAnchor: NSLayoutYAxisAnchor
        if showWidgets {
            constraints.append(widgets.topAnchor.constraint(equalTo: filterField.bottomAnchor, constant: 18))
            libraryTopAnchor = widgets.bottomAnchor
        } else {
            libraryTopAnchor = filterField.bottomAnchor
        }
        constraints.append(libraryPanel.topAnchor.constraint(equalTo: libraryTopAnchor, constant: 18))

        if showDock {
            let thickness = dock.thickness
            switch position {
            case .bottom:
                constraints += [
                    dock.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14),
                    dock.centerXAnchor.constraint(equalTo: view.centerXAnchor),
                    dock.heightAnchor.constraint(equalToConstant: thickness),
                    dock.widthAnchor.constraint(lessThanOrEqualTo: view.widthAnchor, constant: -2 * margin),
                    libraryPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
                    libraryPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
                    libraryPanel.bottomAnchor.constraint(equalTo: dock.topAnchor, constant: -gap)
                ]
            case .left, .right:
                constraints += [
                    dock.centerYAnchor.constraint(equalTo: view.centerYAnchor, constant: TopBarView.height / 2),
                    dock.widthAnchor.constraint(equalToConstant: thickness),
                    dock.heightAnchor.constraint(lessThanOrEqualTo: view.heightAnchor, constant: -(TopBarView.height + 2 * margin)),
                    libraryPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -margin)
                ]
                if position == .left {
                    constraints += [
                        dock.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
                        libraryPanel.leadingAnchor.constraint(equalTo: dock.trailingAnchor, constant: gap),
                        libraryPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin)
                    ]
                } else {
                    constraints += [
                        dock.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
                        libraryPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
                        libraryPanel.trailingAnchor.constraint(equalTo: dock.leadingAnchor, constant: -gap)
                    ]
                }
            }
            // Natural length, but never larger than the space available.
            let length = (position == .bottom ? dock.widthAnchor : dock.heightAnchor)
                .constraint(equalToConstant: dock.preferredLength)
            length.priority = .defaultHigh
            constraints.append(length)
            dockLengthConstraint = length
        } else {
            constraints += [
                libraryPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: margin),
                libraryPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -margin),
                libraryPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -margin)
            ]
            dockLengthConstraint = nil
        }

        dynamicConstraints = constraints
        NSLayoutConstraint.activate(constraints)
    }

    private var dockLengthConstraint: NSLayoutConstraint?

    private func updateDockLength() {
        dockLengthConstraint?.constant = dock.preferredLength
    }

    // MARK: Preferences & theme

    @objc private func preferencesDidChange(_ note: Notification) {
        applyLayoutPreferences()
        updateDockLength()
        if scope != .all {
            reloadLibrary()
        } else {
            // Refresh dock badges on visible tiles without rebuilding the grid.
            collectionView.reloadItems(at: collectionView.indexPathsForVisibleItems())
        }
    }

    @objc private func themeDidChange(_ note: Notification) {
        applyTheme()
    }

    private func applyTheme() {
        let theme = ThemeManager.shared.current
        // Setting the appearance on the root view makes every control and
        // template image below it pick the right dark/light rendering.
        view.appearance = theme.nsAppearance
        view.window?.appearance = theme.nsAppearance
        wallpaper.apply(theme: theme)
        topBar.applyTheme()
        greetingLabel.textColor = theme.primaryText
        subtitleLabel.textColor = theme.secondaryText
        libraryCount.textColor = theme.secondaryText
        statusLabel.textColor = theme.secondaryText
        collectionView.reloadData()
    }

    private func updateGreeting() {
        let hour = Calendar.current.component(.hour, from: Date())
        let salutation: String
        switch hour {
        case 5..<12: salutation = "Good morning"
        case 12..<18: salutation = "Good afternoon"
        default: salutation = "Good evening"
        }
        let firstName = NSFullUserName().components(separatedBy: " ").first ?? ""
        greetingLabel.stringValue = firstName.isEmpty ? "\(salutation)." : "\(salutation), \(firstName)."
    }

    // MARK: Widgets

    private func minuteTick() {
        updateGreeting()
        refreshWidgetsIfNeeded(force: false)
    }

    /// Widgets refresh every minute, or every 5 minutes in Low Performance
    /// Mode, and never while the window is hidden or minimized.
    private func refreshWidgetsIfNeeded(force: Bool) {
        guard Preferences.shared.showWidgets else { return }
        guard let window = view.window, window.isVisible, !window.isMiniaturized else { return }
        let interval: TimeInterval = Preferences.shared.lowPerformanceMode ? 300 : 55
        guard force || Date().timeIntervalSince(lastWidgetRefresh) >= interval else { return }
        lastWidgetRefresh = Date()
        widgets.refresh()
    }

    // MARK: Library

    @objc private func libraryDidUpdate(_ note: Notification) {
        seedDefaultFavoritesIfNeeded()
        reloadLibrary()
        dock.reload()
        updateDockLength()
    }

    /// First run only: put a few familiar apps in the dock.
    private func seedDefaultFavoritesIfNeeded() {
        let prefs = Preferences.shared
        guard !prefs.favoritesInitialized, !AppScanner.shared.apps.isEmpty else { return }
        let preferredIDs = ["com.apple.finder", "com.apple.Safari", "com.apple.mail", "com.apple.iCal",
                            "com.apple.Notes", "com.apple.AppStore", "com.apple.systempreferences"]
        var paths: [String] = []
        for id in preferredIDs {
            if let app = AppScanner.shared.apps.first(where: { $0.bundleIdentifier == id }) {
                paths.append(app.path)
            }
        }
        prefs.favoritePaths = paths
    }

    @objc func refreshLibrary(_ sender: Any?) {
        IconCache.shared.removeAll()
        AppScanner.shared.refresh()
        updateStatus()
    }

    @objc private func scopeChanged(_ sender: NSSegmentedControl) {
        scope = LibraryScope(rawValue: sender.selectedSegment) ?? .all
        reloadLibrary()
    }

    private func reloadLibrary() {
        let scanner = AppScanner.shared
        let query = filterField.stringValue
        let matches = scanner.search(query)
        switch scope {
        case .all:
            displayedApps = matches
        case .favorites:
            let favorites = Set(Preferences.shared.favoritePaths)
            let order = Preferences.shared.favoritePaths
            displayedApps = matches.filter { favorites.contains($0.path) }
                .sorted { (order.firstIndex(of: $0.path) ?? 0) < (order.firstIndex(of: $1.path) ?? 0) }
        case .recent:
            let matchPaths = Set(matches.map { $0.path })
            displayedApps = Preferences.shared.recentApplicationPaths
                .filter { matchPaths.contains($0) }
                .compactMap { scanner.app(atPath: $0) }
        }
        collectionView.reloadData()
        libraryCount.stringValue = scanner.hasCompletedScan ? "\(displayedApps.count) of \(scanner.apps.count)" : ""
        updateStatus()
    }

    private func updateStatus() {
        let scanner = AppScanner.shared
        let query = filterField.stringValue.trimmingCharacters(in: .whitespaces)
        if !scanner.hasCompletedScan || (scanner.isScanning && scanner.apps.isEmpty) {
            statusLabel.stringValue = "Scanning applications\u{2026}"
        } else if scanner.apps.isEmpty {
            statusLabel.stringValue = "No applications were found in /Applications or ~/Applications."
        } else if displayedApps.isEmpty && !query.isEmpty {
            statusLabel.stringValue = "No applications match \u{201C}\(query)\u{201D}."
        } else if displayedApps.isEmpty && scope == .favorites {
            statusLabel.stringValue = "No dock favorites yet. Right-click an app and choose \u{201C}Add to Dock\u{201D}."
        } else if displayedApps.isEmpty && scope == .recent {
            statusLabel.stringValue = "Apps you open from NEXUS will appear here."
        } else {
            statusLabel.isHidden = true
            return
        }
        statusLabel.isHidden = false
    }

    // MARK: Search, settings, info

    @objc func toggleSearch() {
        searchController.toggle(in: view)
    }

    @objc func showSearch() {
        searchController.present(in: view)
    }

    func showSettings() {
        if settingsController == nil {
            settingsController = SettingsController()
        }
        settingsController?.show()
    }

    func showSystemInfo(from anchor: NSView) {
        if let popover = systemInfoPopover, popover.isShown {
            popover.performClose(nil)
            return
        }
        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = ThemeManager.shared.current.animationsEnabled
        popover.appearance = ThemeManager.shared.current.nsAppearance
        popover.contentViewController = SystemInfoViewController()
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        systemInfoPopover = popover
    }
}

// MARK: - Inline filter

extension DesktopViewController: NSSearchFieldDelegate {

    func controlTextDidChange(_ obj: Notification) {
        reloadLibrary()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            // Return launches the first match.
            if let first = displayedApps.first {
                Preferences.shared.recordSearch(filterField.stringValue)
                AppLauncher.shared.launch(first)
            }
            return true
        }
        return false
    }
}

// MARK: - Grid

extension DesktopViewController: NSCollectionViewDataSource, NSCollectionViewDelegate {

    func collectionView(_ collectionView: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        return displayedApps.count
    }

    func collectionView(_ collectionView: NSCollectionView, itemForRepresentedObjectAt indexPath: IndexPath) -> NSCollectionViewItem {
        let item = collectionView.makeItem(withIdentifier: AppTileItem.identifier, for: indexPath)
        if let tile = item as? AppTileItem, indexPath.item < displayedApps.count {
            tile.configure(with: displayedApps[indexPath.item])
        }
        return item
    }

    func collectionView(_ collectionView: NSCollectionView, didSelectItemsAt indexPaths: Set<IndexPath>) {
        guard let indexPath = indexPaths.first, indexPath.item < displayedApps.count else { return }
        let app = displayedApps[indexPath.item]
        collectionView.deselectItems(at: indexPaths)
        AppLauncher.shared.launch(app)
    }
}
