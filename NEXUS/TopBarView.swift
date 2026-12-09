//
//  TopBarView.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Menu-bar style strip across the top of the NEXUS window: logo, date,
//  clock, and quick actions. It sits inside the transparent title bar, so it
//  is exactly title-bar height and the window traffic lights line up with it.
//

import Cocoa

final class TopBarView: NSView {

    static let height: CGFloat = 28

    var onSearch: (() -> Void)?
    /// Called on every clock tick (once per minute).
    var onMinuteTick: (() -> Void)?
    var onToggleAppearance: (() -> Void)?
    var onSettings: (() -> Void)?
    /// Receives the button so a popover can be anchored to it.
    var onSystemInfo: ((NSView) -> Void)?

    private let background = GlassPanel()
    private let logoLabel = NSTextField(labelWithString: "")
    private let dateLabel = NSTextField(labelWithString: "")
    private let clockLabel = NSTextField(labelWithString: "")
    private let searchButton = NSButton()
    private let appearanceButton = NSButton()
    private let infoButton = NSButton()
    private let settingsButton = NSButton()

    private var clockTimer: Timer?
    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.setLocalizedDateFormatFromTemplate("EEE MMM d")
        return formatter
    }()
    private let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter
    }()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        build()
    }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        build()
    }

    deinit {
        clockTimer?.invalidate()
    }

    // Let the user drag the window by the bar, like a real title bar.
    override var mouseDownCanMoveWindow: Bool { return true }

    private func build() {
        translatesAutoresizingMaskIntoConstraints = false
        background.cornerRadius = 0
        background.showsBorder = false
        background.showsShadow = false
        addSubview(background)

        for label in [logoLabel, dateLabel, clockLabel] {
            label.translatesAutoresizingMaskIntoConstraints = false
            label.lineBreakMode = .byClipping
            addSubview(label)
        }
        dateLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
        clockLabel.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .semibold)

        configure(searchButton, image: Glyphs.search, tip: "Search Applications (\u{2318}F)", action: #selector(searchClicked(_:)))
        configure(appearanceButton, image: Glyphs.appearance, tip: "Switch Dark / Light Appearance (\u{2318}\u{21E7}L)", action: #selector(appearanceClicked(_:)))
        configure(infoButton, image: Glyphs.info, tip: "System Information", action: #selector(infoClicked(_:)))
        configure(settingsButton, image: Glyphs.settings, tip: "Settings (\u{2318},)", action: #selector(settingsClicked(_:)))

        NSLayoutConstraint.activate([
            background.leadingAnchor.constraint(equalTo: leadingAnchor),
            background.trailingAnchor.constraint(equalTo: trailingAnchor),
            background.topAnchor.constraint(equalTo: topAnchor),
            background.bottomAnchor.constraint(equalTo: bottomAnchor),

            // 80 pt leaves room for the close/minimize/zoom buttons.
            logoLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 80),
            logoLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            clockLabel.centerXAnchor.constraint(equalTo: centerXAnchor, constant: 40),
            clockLabel.centerYAnchor.constraint(equalTo: centerYAnchor),
            dateLabel.trailingAnchor.constraint(equalTo: clockLabel.leadingAnchor, constant: -10),
            dateLabel.centerYAnchor.constraint(equalTo: centerYAnchor),

            settingsButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            settingsButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            infoButton.trailingAnchor.constraint(equalTo: settingsButton.leadingAnchor, constant: -10),
            infoButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            appearanceButton.trailingAnchor.constraint(equalTo: infoButton.leadingAnchor, constant: -10),
            appearanceButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            searchButton.trailingAnchor.constraint(equalTo: appearanceButton.leadingAnchor, constant: -10),
            searchButton.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])

        applyTheme()
        updateClock()
    }

    private func configure(_ button: NSButton, image: NSImage, tip: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.image = image
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyDown
        button.toolTip = tip
        button.target = self
        button.action = action
        button.setAccessibilityLabel(tip)
        addSubview(button)
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(equalToConstant: 22),
            button.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    func applyTheme() {
        let theme = ThemeManager.shared.current
        let logo = NSMutableAttributedString(string: "NEXUS", attributes: [
            .font: NSFont.systemFont(ofSize: 13, weight: .heavy),
            .foregroundColor: theme.primaryText,
            .kern: 2.0
        ])
        logo.append(NSAttributedString(string: "  TAHOE", attributes: [
            .font: NSFont.systemFont(ofSize: 10, weight: .semibold),
            .foregroundColor: theme.accent,
            .kern: 1.5
        ]))
        logoLabel.attributedStringValue = logo
        dateLabel.textColor = theme.secondaryText
        clockLabel.textColor = theme.primaryText
    }

    // MARK: Clock

    /// The clock shows minutes, so it only needs to wake once per minute.
    /// The first tick is aligned to the next minute boundary, and a generous
    /// tolerance lets macOS coalesce the wake-up with other work (saves power).
    func startClock() {
        guard clockTimer == nil else { return }
        updateClock()
        let now = Date()
        let seconds = Calendar.current.component(.second, from: now)
        let fireDate = now.addingTimeInterval(TimeInterval(60 - seconds) + 0.05)
        let timer = Timer(fire: fireDate, interval: 60, repeats: true) { [weak self] _ in
            self?.updateClock()
            self?.onMinuteTick?()
        }
        timer.tolerance = 1.0
        RunLoop.main.add(timer, forMode: .common)
        clockTimer = timer
    }

    func stopClock() {
        clockTimer?.invalidate()
        clockTimer = nil
    }

    func updateClock() {
        let now = Date()
        dateLabel.stringValue = dateFormatter.string(from: now)
        clockLabel.stringValue = timeFormatter.string(from: now)
    }

    // MARK: Actions

    @objc private func searchClicked(_ sender: Any?) {
        onSearch?()
    }

    @objc private func appearanceClicked(_ sender: Any?) {
        onToggleAppearance?()
    }

    @objc private func settingsClicked(_ sender: Any?) {
        onSettings?()
    }

    @objc private func infoClicked(_ sender: NSButton) {
        onSystemInfo?(sender)
    }
}
