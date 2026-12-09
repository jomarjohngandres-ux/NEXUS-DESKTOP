//
//  AppLauncher.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Opens applications through NSWorkspace, the standard and safe way to launch
//  apps on macOS. Failures are reported to the user instead of crashing.
//

import Cocoa

enum LaunchError: LocalizedError {
    case missing(name: String)
    case failed(name: String, underlying: Error)

    var errorDescription: String? {
        switch self {
        case .missing(let name):
            return "\u{201C}\(name)\u{201D} could not be found."
        case .failed(let name, _):
            return "\u{201C}\(name)\u{201D} could not be opened."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .missing:
            return "It may have been moved or deleted. NEXUS will refresh the application library."
        case .failed(_, let underlying):
            return underlying.localizedDescription
        }
    }
}

final class AppLauncher {

    static let shared = AppLauncher()
    static let didLaunchNotification = Notification.Name("NexusDidLaunchApplication")

    private init() {}

    @discardableResult
    func launch(_ app: AppEntry) -> Bool {
        guard FileManager.default.fileExists(atPath: app.path) else {
            present(.missing(name: app.name))
            AppScanner.shared.refresh()
            return false
        }

        do {
            // launchApplication(at:options:configuration:) is available on
            // 10.13. Its replacement, openApplication(at:configuration:), is
            // 10.15+ and not present in the Xcode 10 SDK, so it is not used.
            _ = try NSWorkspace.shared.launchApplication(at: app.url,
                                                         options: [.async],
                                                         configuration: [:])
            Preferences.shared.recordLaunch(path: app.path)
            NotificationCenter.default.post(name: AppLauncher.didLaunchNotification, object: self)
            Log.debug("Launched \(app.name)")
            return true
        } catch {
            present(.failed(name: app.name, underlying: error))
            return false
        }
    }

    /// Opens a Finder window with the application selected. Read-only.
    func revealInFinder(_ app: AppEntry) {
        guard FileManager.default.fileExists(atPath: app.path) else {
            present(.missing(name: app.name))
            return
        }
        NSWorkspace.shared.activateFileViewerSelecting([app.url])
    }

    private func present(_ error: LaunchError) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = error.errorDescription ?? "The application could not be opened."
        alert.informativeText = error.recoverySuggestion ?? ""
        alert.addButton(withTitle: "OK")
        if let window = NSApp.mainWindow ?? NSApp.windows.first(where: { $0.isVisible }) {
            alert.beginSheetModal(for: window, completionHandler: nil)
        } else {
            alert.runModal()
        }
    }
}
