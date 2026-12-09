//
//  ThemeManager.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Central source of colors and appearance. The look is inspired by macOS
//  Tahoe's "Liquid Glass" style but is built only from High Sierra-era AppKit
//  (NSVisualEffectView + vibrant appearances). It does not use any Tahoe API.
//

import Cocoa

struct Theme {

    let appearance: Preferences.Appearance

    var isDark: Bool { return appearance == .dark }

    /// Vibrant appearances exist since macOS 10.10, so they are safe on 10.13.
    /// (NSAppearance.Name.darkAqua is 10.14+ and is intentionally not used.)
    var nsAppearance: NSAppearance? {
        return NSAppearance(named: isDark ? .vibrantDark : .vibrantLight)
    }

    /// Semantic material available since 10.11; the appearance decides dark/light.
    var glassMaterial: NSVisualEffectView.Material { return .popover }

    var primaryText: NSColor {
        return isDark ? NSColor(calibratedWhite: 1.0, alpha: 0.95) : NSColor(calibratedWhite: 0.07, alpha: 0.95)
    }

    var secondaryText: NSColor {
        return isDark ? NSColor(calibratedWhite: 1.0, alpha: 0.60) : NSColor(calibratedWhite: 0.0, alpha: 0.55)
    }

    /// Solid color used instead of blur when transparency is reduced.
    var panelFallback: NSColor {
        return isDark ? NSColor(calibratedWhite: 0.11, alpha: 0.96) : NSColor(calibratedWhite: 0.97, alpha: 0.96)
    }

    /// Thin highlight around glass panels.
    var panelBorder: NSColor {
        return isDark ? NSColor(calibratedWhite: 1.0, alpha: 0.12) : NSColor(calibratedWhite: 0.0, alpha: 0.10)
    }

    /// NEXUS blue accent.
    var accent: NSColor {
        return NSColor(calibratedRed: 0.04, green: 0.52, blue: 1.0, alpha: 1.0)
    }

    var selectionFill: NSColor { return accent.withAlphaComponent(isDark ? 0.35 : 0.22) }

    var dimOverlay: NSColor {
        return NSColor(calibratedWhite: 0.0, alpha: isDark ? 0.45 : 0.25)
    }
}

final class ThemeManager {

    static let shared = ThemeManager()
    static let didChangeNotification = Notification.Name("NexusThemeDidChange")

    private(set) var current: Theme

    private init() {
        current = Theme(appearance: Preferences.shared.appearance)
    }

    /// Real blur is used unless the user enabled "Reduce transparency" in
    /// System Preferences > Accessibility (10.10+). Low Performance Mode will
    /// also feed into this in version 1.3.
    var blurEnabled: Bool {
        return !NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
    }

    func setAppearance(_ appearance: Preferences.Appearance) {
        guard appearance != current.appearance else { return }
        Preferences.shared.appearance = appearance
        current = Theme(appearance: appearance)
        NotificationCenter.default.post(name: ThemeManager.didChangeNotification, object: self)
    }

    func toggleAppearance() {
        setAppearance(current.isDark ? .light : .dark)
    }

    /// Re-broadcast so views can react to system accessibility changes.
    func refresh() {
        NotificationCenter.default.post(name: ThemeManager.didChangeNotification, object: self)
    }
}
