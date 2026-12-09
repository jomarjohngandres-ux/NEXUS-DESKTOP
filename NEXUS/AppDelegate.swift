//
//  AppDelegate.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Created by Jomar Andres.
//
//  Application entry point: builds the menu bar, opens the main window and
//  starts the first (background) application scan.
//

import Cocoa

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuItemValidation {

    private var mainWindowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = buildMainMenu()

        let controller = MainWindowController()
        mainWindowController = controller
        controller.showWindow(nil)
        if Preferences.shared.startMinimized {
            controller.window?.miniaturize(nil)
        } else {
            NSApp.activate(ignoringOtherApps: true)
        }

        AppScanner.shared.refresh()
        updateHotKeyRegistration()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(globalHotKeyPressed(_:)),
            name: HotKey.pressedNotification,
            object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(preferencesDidChange(_:)),
            name: Preferences.didChangeNotification,
            object: nil)

        offerLowPerformanceModeIfNeeded()

        // Follow "Reduce transparency" changes from System Preferences.
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(accessibilityDisplayOptionsDidChange(_:)),
            name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification,
            object: nil)

        // Picks up apps installed or removed while NEXUS was in the background.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(applicationDidBecomeActive(_:)),
            name: NSApplication.didBecomeActiveNotification,
            object: nil)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { showMainWindow(nil) }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        HotKey.shared.unregister()
    }

    // MARK: Global shortcut

    private func updateHotKeyRegistration() {
        if Preferences.shared.globalHotKeyEnabled {
            HotKey.shared.register()
        } else {
            HotKey.shared.unregister()
        }
    }

    @objc private func preferencesDidChange(_ note: Notification) {
        if Preferences.shared.globalHotKeyEnabled != HotKey.shared.isRegistered {
            updateHotKeyRegistration()
        }
    }

    /// ⌥Space: bring NEXUS forward with search open (or close it if open).
    @objc private func globalHotKeyPressed(_ note: Notification) {
        let wasActive = NSApp.isActive
        NSApp.activate(ignoringOtherApps: true)
        showMainWindow(nil)
        if wasActive {
            mainWindowController?.toggleSearch()
        } else {
            mainWindowController?.showSearch()
        }
    }

    // MARK: First run on older hardware

    /// On a 2010–2011 MacBook Air, offer Low Performance Mode once.
    private func offerLowPerformanceModeIfNeeded() {
        let key = "nexus.offeredLowPerformanceMode"
        let defaults = UserDefaults.standard
        guard SystemInfo.isLegacyMacBookAir,
              !defaults.bool(forKey: key),
              !Preferences.shared.lowPerformanceMode,
              let window = mainWindowController?.window else { return }
        defaults.set(true, forKey: key)

        let alert = NSAlert()
        alert.messageText = "Turn on Low Performance Mode?"
        alert.informativeText = "NEXUS detected a \(SystemInfo.modelName). Low Performance Mode turns off blur, shadows and animations so NEXUS stays fast. You can change this any time in Settings \u{203A} Performance."
        alert.addButton(withTitle: "Turn On")
        alert.addButton(withTitle: "Not Now")
        alert.beginSheetModal(for: window) { response in
            if response == .alertFirstButtonReturn {
                Preferences.shared.lowPerformanceMode = true
            }
        }
    }

    @objc private func accessibilityDisplayOptionsDidChange(_ note: Notification) {
        ThemeManager.shared.refresh()
    }

    private var lastActivationRescan = Date()

    @objc private func applicationDidBecomeActive(_ note: Notification) {
        // Throttle: at most one automatic rescan every two minutes.
        guard Date().timeIntervalSince(lastActivationRescan) > 120 else { return }
        lastActivationRescan = Date()
        AppScanner.shared.refresh()
    }

    // MARK: Menu actions

    @objc func showMainWindow(_ sender: Any?) {
        mainWindowController?.showWindow(sender)
        mainWindowController?.window?.makeKeyAndOrderFront(sender)
    }

    @objc func toggleSearch(_ sender: Any?) {
        showMainWindow(sender)
        mainWindowController?.toggleSearch()
    }

    @objc func showSettings(_ sender: Any?) {
        showMainWindow(sender)
        mainWindowController?.showSettings()
    }

    @objc func toggleLowPerformanceMode(_ sender: Any?) {
        Preferences.shared.lowPerformanceMode = !Preferences.shared.lowPerformanceMode
    }

    @objc func toggleDock(_ sender: Any?) {
        Preferences.shared.showDock = !Preferences.shared.showDock
    }

    @objc func toggleAppearance(_ sender: Any?) {
        ThemeManager.shared.toggleAppearance()
    }

    @objc func refreshLibrary(_ sender: Any?) {
        mainWindowController?.refreshLibrary()
    }

    @objc func showAbout(_ sender: Any?) {
        let credits = NSAttributedString(
            string: "A lightweight, Tahoe-inspired application launcher for macOS High Sierra.\nCreated by Jomar Andres.",
            attributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.labelColor
            ])
        NSApp.orderFrontStandardAboutPanel(options: [
            NSApplication.AboutPanelOptionKey.applicationName: "NEXUS Desktop — Tahoe Edition",
            NSApplication.AboutPanelOptionKey.credits: credits
        ])
    }

    // MARK: Menu bar

    private func buildMainMenu() -> NSMenu {
        let main = NSMenu()

        // NEXUS
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About NEXUS", action: #selector(showAbout(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        let settings = appMenu.addItem(withTitle: "Settings\u{2026}", action: #selector(showSettings(_:)), keyEquivalent: ",")
        settings.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide NEXUS", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit NEXUS", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        addSubmenu(appMenu, title: "NEXUS", to: main)

        // Edit — required for copy/paste/select-all in the search fields.
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redo = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        addSubmenu(editMenu, title: "Edit", to: main)

        // View
        let viewMenu = NSMenu(title: "View")
        let search = viewMenu.addItem(withTitle: "Search Applications\u{2026}", action: #selector(toggleSearch(_:)), keyEquivalent: "f")
        search.target = self
        let refresh = viewMenu.addItem(withTitle: "Refresh Application Library", action: #selector(refreshLibrary(_:)), keyEquivalent: "r")
        refresh.target = self
        viewMenu.addItem(.separator())
        let appearance = viewMenu.addItem(withTitle: "Toggle Dark / Light Appearance", action: #selector(toggleAppearance(_:)), keyEquivalent: "l")
        appearance.keyEquivalentModifierMask = [.command, .shift]
        appearance.target = self
        let dockItem = viewMenu.addItem(withTitle: "Show NEXUS Dock", action: #selector(toggleDock(_:)), keyEquivalent: "d")
        dockItem.keyEquivalentModifierMask = [.command, .option]
        dockItem.target = self
        let lowItem = viewMenu.addItem(withTitle: "Low Performance Mode", action: #selector(toggleLowPerformanceMode(_:)), keyEquivalent: "p")
        lowItem.keyEquivalentModifierMask = [.command, .option]
        lowItem.target = self
        addSubmenu(viewMenu, title: "View", to: main)

        // Window
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        let show = windowMenu.addItem(withTitle: "NEXUS Desktop", action: #selector(showMainWindow(_:)), keyEquivalent: "1")
        show.target = self
        addSubmenu(windowMenu, title: "Window", to: main)
        NSApp.windowsMenu = windowMenu

        return main
    }

    // Keeps check marks in the View menu in sync with the settings.
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        switch menuItem.action {
        case #selector(toggleDock(_:))?:
            menuItem.state = Preferences.shared.showDock ? .on : .off
        case #selector(toggleLowPerformanceMode(_:))?:
            menuItem.state = Preferences.shared.lowPerformanceMode ? .on : .off
        default:
            break
        }
        return true
    }

    private func addSubmenu(_ submenu: NSMenu, title: String, to main: NSMenu) {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.submenu = submenu
        main.addItem(item)
    }
}
