//
//  SearchController.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Spotlight-style instant search overlay.
//
//  Keyboard:  ⌘F opens · type to filter · ↑/↓ move · Return launches ·
//             Esc closes. With an empty query it shows search history and
//             recently launched apps.
//

import Cocoa

/// Full-window dimming layer; clicking outside the search panel closes it.
private final class DimView: NSView {
    var onClick: (() -> Void)?

    override func mouseDown(with event: NSEvent) {
        onClick?()
    }
}

final class SearchController: NSObject {

    private enum Row {
        case header(String)
        case history(String)
        case app(AppEntry)

        var isSelectable: Bool {
            if case .header = self { return false }
            return true
        }
    }

    private static let resultLimit = 50
    private static let rowHeight: CGFloat = 36
    private static let headerHeight: CGFloat = 24
    private static let iconSize: CGFloat = 24
    private static let panelWidth: CGFloat = 560
    private static let visibleRows: CGFloat = 9

    private let dimView = DimView()
    private let panel = GlassPanel()
    private let searchField = NSSearchField()
    private let separator = NSBox()
    private let scrollView = NSScrollView()
    private let tableView = NSTableView()
    private let emptyLabel = NSTextField(labelWithString: "")

    private var rows: [Row] = []
    private weak var host: NSView?
    private(set) var isVisible = false

    override init() {
        super.init()
        build()
        NotificationCenter.default.addObserver(self, selector: #selector(libraryDidUpdate(_:)),
                                               name: AppScanner.didUpdateNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(themeDidChange(_:)),
                                               name: ThemeManager.didChangeNotification, object: nil)
    }

    // MARK: Building

    private func build() {
        dimView.translatesAutoresizingMaskIntoConstraints = false
        dimView.wantsLayer = true
        dimView.onClick = { [weak self] in self?.dismiss() }

        panel.cornerRadius = 18

        searchField.translatesAutoresizingMaskIntoConstraints = false
        searchField.placeholderString = "Search applications"
        searchField.font = NSFont.systemFont(ofSize: 18, weight: .regular)
        searchField.focusRingType = .none
        searchField.sendsSearchStringImmediately = true
        searchField.delegate = self
        searchField.setAccessibilityLabel("Search applications")
        panel.addSubview(searchField)

        separator.translatesAutoresizingMaskIntoConstraints = false
        separator.boxType = .separator
        panel.addSubview(separator)

        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("main"))
        column.resizingMask = .autoresizingMask
        tableView.addTableColumn(column)
        tableView.headerView = nil
        tableView.backgroundColor = .clear
        tableView.intercellSpacing = NSSize(width: 0, height: 2)
        tableView.selectionHighlightStyle = .regular
        tableView.allowsEmptySelection = true
        tableView.columnAutoresizingStyle = .uniformColumnAutoresizingStyle
        tableView.dataSource = self
        tableView.delegate = self
        tableView.target = self
        tableView.action = #selector(rowClicked(_:))
        tableView.refusesFirstResponder = true

        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.documentView = tableView
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.borderType = .noBorder
        panel.addSubview(scrollView)

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.alignment = .center
        emptyLabel.font = NSFont.systemFont(ofSize: 13)
        emptyLabel.isHidden = true
        panel.addSubview(emptyLabel)

        let listHeight = SearchController.rowHeight * SearchController.visibleRows
        NSLayoutConstraint.activate([
            searchField.topAnchor.constraint(equalTo: panel.topAnchor, constant: 14),
            searchField.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 16),
            searchField.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -16),

            separator.topAnchor.constraint(equalTo: searchField.bottomAnchor, constant: 12),
            separator.leadingAnchor.constraint(equalTo: panel.leadingAnchor),
            separator.trailingAnchor.constraint(equalTo: panel.trailingAnchor),

            scrollView.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 6),
            scrollView.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 8),
            scrollView.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -8),
            scrollView.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -8),
            scrollView.heightAnchor.constraint(equalToConstant: listHeight),

            emptyLabel.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor)
        ])
        applyTheme()
    }

    private func applyTheme() {
        let theme = ThemeManager.shared.current
        dimView.layer?.backgroundColor = theme.dimOverlay.cgColor
        panel.appearance = theme.nsAppearance
        emptyLabel.textColor = theme.secondaryText
        if isVisible { tableView.reloadData() }
    }

    // MARK: Presenting

    func toggle(in host: NSView) {
        if isVisible { dismiss() } else { present(in: host) }
    }

    func present(in host: NSView) {
        guard !isVisible else {
            host.window?.makeFirstResponder(searchField)
            return
        }
        isVisible = true
        self.host = host

        host.addSubview(dimView)
        host.addSubview(panel)
        NSLayoutConstraint.activate([
            dimView.leadingAnchor.constraint(equalTo: host.leadingAnchor),
            dimView.trailingAnchor.constraint(equalTo: host.trailingAnchor),
            dimView.topAnchor.constraint(equalTo: host.topAnchor),
            dimView.bottomAnchor.constraint(equalTo: host.bottomAnchor),

            panel.centerXAnchor.constraint(equalTo: host.centerXAnchor),
            panel.topAnchor.constraint(equalTo: host.topAnchor, constant: 96),
            panel.widthAnchor.constraint(equalToConstant: SearchController.panelWidth)
        ])

        searchField.stringValue = ""
        reloadRows()
        host.window?.makeFirstResponder(searchField)

        if ThemeManager.shared.current.animationsEnabled {
            dimView.alphaValue = 0
            panel.alphaValue = 0
            ThemeManager.animate({ _ in
                self.dimView.animator().alphaValue = 1
                self.panel.animator().alphaValue = 1
            })
        } else {
            dimView.alphaValue = 1
            panel.alphaValue = 1
        }
    }

    func dismiss() {
        guard isVisible else { return }
        isVisible = false
        let window = host?.window
        // Remove immediately so a quick re-open never races a fade-out.
        dimView.removeFromSuperview()
        panel.removeFromSuperview()
        rows = []
        tableView.reloadData()
        window?.makeFirstResponder(nil)
    }

    // MARK: Data

    private func reloadRows() {
        let query = searchField.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        var newRows: [Row] = []

        if query.isEmpty {
            let history = Preferences.shared.searchHistory
            if !history.isEmpty {
                newRows.append(.header("Recent Searches"))
                newRows += history.prefix(4).map { Row.history($0) }
            }
            let recents = Preferences.shared.recentApplicationPaths.compactMap { AppScanner.shared.app(atPath: $0) }
            if !recents.isEmpty {
                newRows.append(.header("Recently Opened"))
                newRows += recents.prefix(6).map { Row.app($0) }
            }
            if newRows.isEmpty {
                newRows.append(.header("Applications"))
                newRows += AppScanner.shared.apps.prefix(SearchController.resultLimit).map { Row.app($0) }
            }
        } else {
            newRows = AppScanner.shared.search(query, limit: SearchController.resultLimit).map { Row.app($0) }
        }

        rows = newRows
        tableView.reloadData()

        if rows.isEmpty {
            emptyLabel.stringValue = AppScanner.shared.hasCompletedScan
                ? "No applications match \u{201C}\(query)\u{201D}"
                : "Scanning applications\u{2026}"
            emptyLabel.isHidden = false
        } else {
            emptyLabel.isHidden = true
        }

        // Pre-select the best match so Return launches it straight away.
        if !query.isEmpty, let first = firstSelectableRow(from: 0, step: 1) {
            select(row: first)
        } else {
            tableView.deselectAll(nil)
        }
    }

    @objc private func libraryDidUpdate(_ note: Notification) {
        if isVisible { reloadRows() }
    }

    @objc private func themeDidChange(_ note: Notification) {
        applyTheme()
    }

    // MARK: Selection & activation

    private func firstSelectableRow(from start: Int, step: Int) -> Int? {
        var index = start
        while index >= 0 && index < rows.count {
            if rows[index].isSelectable { return index }
            index += step
        }
        return nil
    }

    private func select(row: Int) {
        tableView.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        tableView.scrollRowToVisible(row)
    }

    private func moveSelection(by step: Int) {
        let current = tableView.selectedRow
        let start = current < 0 ? (step > 0 ? 0 : rows.count - 1) : current + step
        if let next = firstSelectableRow(from: start, step: step) {
            select(row: next)
        }
    }

    private func activate(row: Int) {
        guard row >= 0 && row < rows.count else { return }
        switch rows[row] {
        case .header:
            break
        case .history(let text):
            searchField.stringValue = text
            reloadRows()
        case .app(let app):
            Preferences.shared.recordSearch(searchField.stringValue)
            dismiss()
            AppLauncher.shared.launch(app)
        }
    }

    @objc private func rowClicked(_ sender: Any?) {
        activate(row: tableView.clickedRow)
    }
}

// MARK: - Search field

extension SearchController: NSSearchFieldDelegate {

    func controlTextDidChange(_ obj: Notification) {
        reloadRows()
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        switch commandSelector {
        case #selector(NSResponder.moveDown(_:)):
            moveSelection(by: 1)
            return true
        case #selector(NSResponder.moveUp(_:)):
            moveSelection(by: -1)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            let row = tableView.selectedRow >= 0 ? tableView.selectedRow : (firstSelectableRow(from: 0, step: 1) ?? -1)
            activate(row: row)
            return true
        case #selector(NSResponder.cancelOperation(_:)):
            dismiss()
            return true
        default:
            return false
        }
    }
}

// MARK: - Table

extension SearchController: NSTableViewDataSource, NSTableViewDelegate {

    func numberOfRows(in tableView: NSTableView) -> Int {
        return rows.count
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        if case .header = rows[row] { return SearchController.headerHeight }
        return SearchController.rowHeight
    }

    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool {
        return rows[row].isSelectable
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let theme = ThemeManager.shared.current
        switch rows[row] {
        case .header(let title):
            let cell = headerCell(in: tableView)
            cell.textField?.stringValue = title.uppercased()
            cell.textField?.textColor = theme.secondaryText
            return cell
        case .history(let text):
            let cell = resultCell(in: tableView)
            cell.textField?.stringValue = text
            cell.textField?.textColor = theme.secondaryText
            cell.imageView?.image = Glyphs.history
            return cell
        case .app(let app):
            let cell = resultCell(in: tableView)
            cell.textField?.stringValue = app.name
            cell.textField?.textColor = theme.primaryText
            let path = app.path
            cell.objectValue = path
            if let icon = IconCache.shared.cachedIcon(forPath: path, size: SearchController.iconSize) {
                cell.imageView?.image = icon
            } else {
                cell.imageView?.image = nil
                IconCache.shared.icon(forPath: path, size: SearchController.iconSize) { [weak cell] image in
                    guard let cell = cell, (cell.objectValue as? String) == path else { return }
                    cell.imageView?.image = image
                }
            }
            return cell
        }
    }

    private func resultCell(in tableView: NSTableView) -> NSTableCellView {
        let identifier = NSUserInterfaceItemIdentifier("NexusSearchResult")
        if let reused = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView {
            reused.objectValue = nil
            return reused
        }
        let cell = NSTableCellView()
        cell.identifier = identifier

        let icon = NSImageView()
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.imageScaling = .scaleProportionallyUpOrDown
        cell.addSubview(icon)
        cell.imageView = icon

        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = NSFont.systemFont(ofSize: 14)
        label.lineBreakMode = .byTruncatingTail
        cell.addSubview(label)
        cell.textField = label

        NSLayoutConstraint.activate([
            icon.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 8),
            icon.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: SearchController.iconSize),
            icon.heightAnchor.constraint(equalToConstant: SearchController.iconSize),
            label.leadingAnchor.constraint(equalTo: icon.trailingAnchor, constant: 10),
            label.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
            label.centerYAnchor.constraint(equalTo: cell.centerYAnchor)
        ])
        return cell
    }

    private func headerCell(in tableView: NSTableView) -> NSTableCellView {
        let identifier = NSUserInterfaceItemIdentifier("NexusSearchHeader")
        if let reused = tableView.makeView(withIdentifier: identifier, owner: self) as? NSTableCellView {
            return reused
        }
        let cell = NSTableCellView()
        cell.identifier = identifier
        let label = NSTextField(labelWithString: "")
        label.translatesAutoresizingMaskIntoConstraints = false
        label.font = NSFont.systemFont(ofSize: 10, weight: .semibold)
        cell.addSubview(label)
        cell.textField = label
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 8),
            label.bottomAnchor.constraint(equalTo: cell.bottomAnchor, constant: -4)
        ])
        return cell
    }
}
