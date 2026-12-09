//
//  DesktopViewController.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  The main NEXUS screen: wallpaper, top bar, greeting, inline filter and the
//  application library grid.
//

import Cocoa

final class DesktopViewController: NSViewController {

    private let wallpaper = WallpaperView()
    private let topBar = TopBarView()
    private let greetingLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let filterField = NSSearchField()

    private let libraryPanel = GlassPanel()
    private let libraryTitle = NSTextField(labelWithString: "Applications")
    private let libraryCount = NSTextField(labelWithString: "")
    private let refreshButton = NSButton()
    private let statusLabel = NSTextField(labelWithString: "")
    private let scrollView = NSScrollView()
    private let collectionView = NSCollectionView()

    private let searchController = SearchController()
    private var displayedApps: [AppEntry] = []

    // MARK: Lifecycle

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 1100, height: 700))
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

        topBar.onSearch = { [weak self] in self?.toggleSearch() }
        topBar.onToggleAppearance = { ThemeManager.shared.toggleAppearance() }

        applyTheme()
        reloadLibrary()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        topBar.startClock()
        updateGreeting()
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
        view.addSubview(topBar)

        greetingLabel.translatesAutoresizingMaskIntoConstraints = false
        greetingLabel.font = NSFont.systemFont(ofSize: 30, weight: .semibold)
        greetingLabel.alignment = .center
        view.addSubview(greetingLabel)

        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false
        subtitleLabel.font = NSFont.systemFont(ofSize: 13)
        subtitleLabel.alignment = .center
        subtitleLabel.stringValue = "Type to filter, or press \u{2318}F for quick search."
        view.addSubview(subtitleLabel)

        filterField.translatesAutoresizingMaskIntoConstraints = false
        filterField.placeholderString = "Filter applications"
        filterField.font = NSFont.systemFont(ofSize: 14)
        filterField.sendsSearchStringImmediately = true
        filterField.delegate = self
        filterField.setAccessibilityLabel("Filter applications")
        view.addSubview(filterField)

        view.addSubview(libraryPanel)
        buildLibraryPanel()

        NSLayoutConstraint.activate([
            wallpaper.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            wallpaper.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            wallpaper.topAnchor.constraint(equalTo: view.topAnchor),
            wallpaper.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            topBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            topBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            topBar.topAnchor.constraint(equalTo: view.topAnchor),
            topBar.heightAnchor.constraint(equalToConstant: TopBarView.height),

            greetingLabel.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: 34),
            greetingLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: greetingLabel.bottomAnchor, constant: 6),
            subtitleLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),

            filterField.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 18),
            filterField.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            filterField.widthAnchor.constraint(equalToConstant: 380),

            libraryPanel.topAnchor.constraint(equalTo: filterField.bottomAnchor, constant: 24),
            libraryPanel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 40),
            libraryPanel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -40),
            libraryPanel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -32)
        ])
    }

    private func buildLibraryPanel() {
        libraryPanel.cornerRadius = 18

        libraryTitle.translatesAutoresizingMaskIntoConstraints = false
        libraryTitle.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        libraryPanel.addSubview(libraryTitle)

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
            libraryTitle.topAnchor.constraint(equalTo: libraryPanel.topAnchor, constant: 14),
            libraryTitle.leadingAnchor.constraint(equalTo: libraryPanel.leadingAnchor, constant: 20),
            libraryCount.firstBaselineAnchor.constraint(equalTo: libraryTitle.firstBaselineAnchor),
            libraryCount.leadingAnchor.constraint(equalTo: libraryTitle.trailingAnchor, constant: 8),

            refreshButton.centerYAnchor.constraint(equalTo: libraryTitle.centerYAnchor),
            refreshButton.trailingAnchor.constraint(equalTo: libraryPanel.trailingAnchor, constant: -16),
            refreshButton.widthAnchor.constraint(equalToConstant: 22),
            refreshButton.heightAnchor.constraint(equalToConstant: 22),

            scrollView.topAnchor.constraint(equalTo: libraryTitle.bottomAnchor, constant: 10),
            scrollView.leadingAnchor.constraint(equalTo: libraryPanel.leadingAnchor, constant: 8),
            scrollView.trailingAnchor.constraint(equalTo: libraryPanel.trailingAnchor, constant: -8),
            scrollView.bottomAnchor.constraint(equalTo: libraryPanel.bottomAnchor, constant: -8),

            statusLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            statusLabel.widthAnchor.constraint(lessThanOrEqualTo: scrollView.widthAnchor, constant: -40)
        ])
    }

    // MARK: Theme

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
        libraryTitle.textColor = theme.primaryText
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

    // MARK: Library

    @objc private func libraryDidUpdate(_ note: Notification) {
        reloadLibrary()
    }

    @objc func refreshLibrary(_ sender: Any?) {
        IconCache.shared.removeAll()
        AppScanner.shared.refresh()
        updateStatus()
    }

    private func reloadLibrary() {
        displayedApps = AppScanner.shared.search(filterField.stringValue)
        collectionView.reloadData()
        let total = AppScanner.shared.apps.count
        libraryCount.stringValue = AppScanner.shared.hasCompletedScan ? "\(total)" : ""
        updateStatus()
    }

    private func updateStatus() {
        let scanner = AppScanner.shared
        if !scanner.hasCompletedScan || (scanner.isScanning && scanner.apps.isEmpty) {
            statusLabel.stringValue = "Scanning applications\u{2026}"
            statusLabel.isHidden = false
        } else if scanner.apps.isEmpty {
            statusLabel.stringValue = "No applications were found in /Applications or ~/Applications."
            statusLabel.isHidden = false
        } else if displayedApps.isEmpty {
            statusLabel.stringValue = "No applications match \u{201C}\(filterField.stringValue)\u{201D}."
            statusLabel.isHidden = false
        } else {
            statusLabel.isHidden = true
        }
    }

    // MARK: Search

    @objc func toggleSearch() {
        searchController.toggle(in: view)
    }

    @objc func showSearch() {
        searchController.present(in: view)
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
