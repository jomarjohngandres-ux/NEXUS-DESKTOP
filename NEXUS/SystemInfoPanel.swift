//
//  SystemInfoPanel.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Popover opened from the top bar's info button: a compact "About This Mac".
//

import Cocoa

final class SystemInfoViewController: NSViewController {

    private let grid = NSGridView()

    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 340, height: 220))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let title = NSTextField(labelWithString: "This Mac")
        title.font = NSFont.systemFont(ofSize: 15, weight: .semibold)
        title.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(title)

        grid.translatesAutoresizingMaskIntoConstraints = false
        grid.rowSpacing = 6
        grid.columnSpacing = 12
        view.addSubview(grid)

        let open = NSButton(title: "Open System Report\u{2026}", target: self, action: #selector(openSystemReport(_:)))
        open.translatesAutoresizingMaskIntoConstraints = false
        open.bezelStyle = .rounded
        view.addSubview(open)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            title.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            grid.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            grid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            grid.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -18),
            open.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: 14),
            open.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            open.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14)
        ])
        reload()
    }

    override func viewWillAppear() {
        super.viewWillAppear()
        reload()
    }

    private func reload() {
        while grid.numberOfRows > 0 {
            grid.removeRow(at: 0)
        }
        var rows: [(String, String)] = [
            ("Model", SystemInfo.modelName),
            ("Identifier", SystemInfo.modelIdentifier),
            ("Processor", "\(SystemInfo.cpuBrand) (\(SystemInfo.cpuCoreCount) cores)"),
            ("Memory", SystemInfo.formatMemory(SystemInfo.physicalMemory)),
            ("System", SystemInfo.osDescription)
        ]
        if let disk = SystemInfo.storage() {
            rows.append(("Startup Disk", "\(SystemInfo.formatBytes(disk.available)) free of \(SystemInfo.formatBytes(disk.total))"))
        }
        if let battery = SystemInfo.battery() {
            rows.append(("Battery", "\(battery.percentage)%\(battery.isCharging ? " (charging)" : "")"))
        }
        for (key, value) in rows {
            let keyLabel = NSTextField(labelWithString: key)
            keyLabel.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            keyLabel.textColor = .secondaryLabelColor
            keyLabel.alignment = .right
            let valueLabel = NSTextField(labelWithString: value)
            valueLabel.font = NSFont.systemFont(ofSize: 12)
            valueLabel.lineBreakMode = .byTruncatingTail
            valueLabel.isSelectable = true
            grid.addRow(with: [keyLabel, valueLabel])
        }
        grid.column(at: 0).xPlacement = .trailing
    }

    @objc private func openSystemReport(_ sender: Any?) {
        let path = "/Applications/Utilities/System Information.app"
        if FileManager.default.fileExists(atPath: path) {
            NSWorkspace.shared.open(URL(fileURLWithPath: path))
        } else if let id = NSWorkspace.shared.absolutePathForApplication(withBundleIdentifier: "com.apple.SystemProfiler") {
            NSWorkspace.shared.open(URL(fileURLWithPath: id))
        }
    }
}
