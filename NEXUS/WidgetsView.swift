//
//  WidgetsView.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Dashboard widget row: Battery, Storage, Memory, and This Mac.
//  Values are refreshed by DesktopViewController once per minute (every five
//  minutes in Low Performance Mode) and only while the window is visible.
//

import Cocoa

/// A small glass card: title, big value, detail line and an optional meter.
final class WidgetCard: GlassPanel {

    private let titleLabel = NSTextField(labelWithString: "")
    private let valueLabel = NSTextField(labelWithString: "")
    private let detailLabel = NSTextField(labelWithString: "")
    private let meterTrack = NSView()
    private let meterFill = NSView()
    private var meterWidth: NSLayoutConstraint?
    private var fraction: CGFloat = 0
    private var showsMeter = true

    init(title: String, showsMeter: Bool = true) {
        super.init(frame: .zero)
        self.showsMeter = showsMeter
        cornerRadius = nil
        titleLabel.stringValue = title.uppercased()
        build()
    }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        build()
    }

    private func build() {
        for label in [titleLabel, valueLabel, detailLabel] {
            label.translatesAutoresizingMaskIntoConstraints = false
            label.lineBreakMode = .byTruncatingTail
            label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            addSubview(label)
        }
        titleLabel.font = NSFont.systemFont(ofSize: 10, weight: .semibold)
        valueLabel.font = NSFont.systemFont(ofSize: 19, weight: .semibold)
        detailLabel.font = NSFont.systemFont(ofSize: 11)

        meterTrack.translatesAutoresizingMaskIntoConstraints = false
        meterTrack.wantsLayer = true
        meterTrack.layer?.cornerRadius = 2
        meterTrack.isHidden = !showsMeter
        addSubview(meterTrack)
        meterFill.translatesAutoresizingMaskIntoConstraints = false
        meterFill.wantsLayer = true
        meterFill.layer?.cornerRadius = 2
        meterTrack.addSubview(meterFill)

        let width = meterFill.widthAnchor.constraint(equalToConstant: 0)
        meterWidth = width
        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -14),

            valueLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            valueLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            valueLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -14),

            detailLabel.topAnchor.constraint(equalTo: valueLabel.bottomAnchor, constant: 1),
            detailLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            detailLabel.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -14),

            meterTrack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            meterTrack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
            meterTrack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10),
            meterTrack.heightAnchor.constraint(equalToConstant: 4),

            meterFill.leadingAnchor.constraint(equalTo: meterTrack.leadingAnchor),
            meterFill.topAnchor.constraint(equalTo: meterTrack.topAnchor),
            meterFill.bottomAnchor.constraint(equalTo: meterTrack.bottomAnchor),
            width
        ])
        applyCardTheme()
        NotificationCenter.default.addObserver(self, selector: #selector(cardThemeDidChange(_:)),
                                               name: ThemeManager.didChangeNotification, object: nil)
    }

    @objc private func cardThemeDidChange(_ note: Notification) {
        applyCardTheme()
    }

    private func applyCardTheme() {
        let theme = ThemeManager.shared.current
        titleLabel.textColor = theme.secondaryText
        valueLabel.textColor = theme.primaryText
        detailLabel.textColor = theme.secondaryText
        meterTrack.layer?.backgroundColor = theme.hoverFill.cgColor
        meterFill.layer?.backgroundColor = theme.accent.cgColor
    }

    func update(value: String, detail: String, fraction: Double?) {
        valueLabel.stringValue = value
        detailLabel.stringValue = detail
        self.fraction = CGFloat(min(1, max(0, fraction ?? 0)))
        meterTrack.isHidden = !showsMeter || fraction == nil
        needsLayout = true
    }

    override func layout() {
        super.layout()
        meterWidth?.constant = meterTrack.bounds.width * fraction
    }
}

final class WidgetsView: NSView {

    static let height: CGFloat = 86

    private let stack = NSStackView()
    private let battery = WidgetCard(title: "Battery")
    private let storage = WidgetCard(title: "Storage")
    private let memory = WidgetCard(title: "Memory")
    private let thisMac = WidgetCard(title: "This Mac", showsMeter: false)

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
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.distribution = .fillEqually
        stack.spacing = 12
        for card in [battery, storage, memory, thisMac] {
            stack.addArrangedSubview(card)
            card.heightAnchor.constraint(equalToConstant: WidgetsView.height).isActive = true
        }
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        thisMac.update(value: SystemInfo.modelName,
                       detail: "\(SystemInfo.osDescription) \u{00B7} \(SystemInfo.cpuCoreCount)-core",
                       fraction: nil)
        refresh()
    }

    /// Takes one fresh reading of each value. Cheap (a few system calls).
    func refresh() {
        if let status = SystemInfo.battery() {
            let state: String
            if status.isCharging {
                state = "Charging"
            } else if status.isOnACPower {
                state = "On power adapter"
            } else {
                state = "On battery"
            }
            battery.update(value: "\(status.percentage)%", detail: state, fraction: Double(status.percentage) / 100)
        } else {
            battery.update(value: "\u{2014}", detail: "No battery detected", fraction: nil)
        }

        if let disk = SystemInfo.storage() {
            storage.update(value: "\(SystemInfo.formatBytes(disk.available)) free",
                           detail: "of \(SystemInfo.formatBytes(disk.total)) on startup disk",
                           fraction: disk.usedFraction)
        } else {
            storage.update(value: "\u{2014}", detail: "Unavailable", fraction: nil)
        }

        if let ram = SystemInfo.memory() {
            memory.update(value: "\(Int((ram.usedFraction * 100).rounded()))% used",
                          detail: "\(SystemInfo.formatMemory(ram.used)) of \(SystemInfo.formatMemory(ram.total))",
                          fraction: ram.usedFraction)
        } else {
            memory.update(value: SystemInfo.formatMemory(SystemInfo.physicalMemory),
                          detail: "Installed memory",
                          fraction: nil)
        }
    }
}
