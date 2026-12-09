//
//  MainWindowController.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Owns the main NEXUS window. The title bar is transparent and the content
//  extends underneath it so the top bar can sit where the title would be.
//

import Cocoa

final class MainWindowController: NSWindowController, NSWindowDelegate {

    let desktopViewController = DesktopViewController()

    init() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1100, height: 720),
                              styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
                              backing: .buffered,
                              defer: false)
        window.title = "NEXUS Desktop"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = false
        window.minSize = NSSize(width: 900, height: 640)
        window.backgroundColor = .black
        window.appearance = ThemeManager.shared.current.nsAppearance
        window.collectionBehavior = [.fullScreenPrimary]
        window.contentViewController = desktopViewController
        super.init(window: window)
        window.delegate = self

        // Restore the last size/position; centre the window on first launch.
        if !window.setFrameUsingName("NexusMainWindow") {
            window.setContentSize(NSSize(width: 1100, height: 720))
            window.center()
        }
        window.setFrameAutosaveName("NexusMainWindow")
    }

    required init?(coder: NSCoder) {
        fatalError("MainWindowController is created in code")
    }

    func toggleSearch() {
        desktopViewController.toggleSearch()
    }

    func refreshLibrary() {
        desktopViewController.refreshLibrary(nil)
    }

    func showSearch() {
        desktopViewController.showSearch()
    }

    func showSettings() {
        desktopViewController.showSettings()
    }
}
