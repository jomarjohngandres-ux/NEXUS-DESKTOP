//
//  ThemeManager.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Central source of colors, appearance and performance-related visual flags.
//  The look is inspired by macOS Tahoe's "Liquid Glass" style but is built
//  only from High Sierra-era AppKit (NSVisualEffectView + vibrant
//  appearances). It does not use any Tahoe API.
//

import Cocoa

struct Theme: Equatable {

    let appearance: Preferences.Appearance
    let accentChoice: Preferences.AccentColor
    let blurEnabled: Bool
    let shadowsEnabled: Bool
    let animationsEnabled: Bool
    let glassOpacity: CGFloat
    let cornerRadius: CGFloat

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

    /// Solid color used instead of blur when blur is off.
    var panelFallback: NSColor {
        let alpha = 0.55 + 0.41 * glassOpacity
        return isDark ? NSColor(calibratedWhite: 0.11, alpha: alpha) : NSColor(calibratedWhite: 0.97, alpha: alpha)
    }

    /// Thin highlight around glass panels.
    var panelBorder: NSColor {
        return isDark ? NSColor(calibratedWhite: 1.0, alpha: 0.12) : NSColor(calibratedWhite: 0.0, alpha: 0.10)
    }

    var accent: NSColor {
        switch accentChoice {
        case .blue: return NSColor(calibratedRed: 0.04, green: 0.52, blue: 1.00, alpha: 1)
        case .purple: return NSColor(calibratedRed: 0.58, green: 0.35, blue: 0.96, alpha: 1)
        case .pink: return NSColor(calibratedRed: 0.97, green: 0.31, blue: 0.62, alpha: 1)
        case .red: return NSColor(calibratedRed: 1.00, green: 0.27, blue: 0.27, alpha: 1)
        case .orange: return NSColor(calibratedRed: 1.00, green: 0.58, blue: 0.04, alpha: 1)
        case .green: return NSColor(calibratedRed: 0.20, green: 0.78, blue: 0.35, alpha: 1)
        case .graphite: return NSColor(calibratedWhite: 0.55, alpha: 1)
        }
    }

    var selectionFill: NSColor { return accent.withAlphaComponent(isDark ? 0.35 : 0.22) }
    var hoverFill: NSColor { return isDark ? NSColor(calibratedWhite: 1, alpha: 0.08) : NSColor(calibratedWhite: 0, alpha: 0.06) }

    var dimOverlay: NSColor {
        return NSColor(calibratedWhite: 0.0, alpha: isDark ? 0.45 : 0.25)
    }

    /// Standard short animation duration, or 0 when animations are off.
    var animationDuration: TimeInterval { return animationsEnabled ? 0.15 : 0 }

    static func == (lhs: Theme, rhs: Theme) -> Bool {
        return lhs.appearance == rhs.appearance
            && lhs.accentChoice == rhs.accentChoice
            && lhs.blurEnabled == rhs.blurEnabled
            && lhs.shadowsEnabled == rhs.shadowsEnabled
            && lhs.animationsEnabled == rhs.animationsEnabled
            && lhs.glassOpacity == rhs.glassOpacity
            && lhs.cornerRadius == rhs.cornerRadius
    }
}

final class ThemeManager {

    static let shared = ThemeManager()
    /// Posted only when something visual actually changed.
    static let didChangeNotification = Notification.Name("NexusThemeDidChange")

    private(set) var current: Theme

    private init() {
        current = ThemeManager.makeTheme()
        NotificationCenter.default.addObserver(self, selector: #selector(preferencesDidChange(_:)),
                                               name: Preferences.didChangeNotification, object: nil)
    }

    /// Builds the theme from preferences. Low Performance Mode overrides the
    /// individual blur/shadow/animation switches, and the system "Reduce
    /// transparency" / "Reduce motion" accessibility options are honored.
    private static func makeTheme() -> Theme {
        let prefs = Preferences.shared
        let workspace = NSWorkspace.shared
        let low = prefs.lowPerformanceMode
        let systemReduceTransparency = workspace.accessibilityDisplayShouldReduceTransparency
        var systemReduceMotion = false
        if #available(macOS 10.12, *) {
            systemReduceMotion = workspace.accessibilityDisplayShouldReduceMotion
        }
        return Theme(appearance: prefs.appearance,
                     accentChoice: prefs.accentColor,
                     blurEnabled: !(low || prefs.reduceBlur || systemReduceTransparency),
                     shadowsEnabled: !(low || prefs.reduceShadows),
                     animationsEnabled: !(low || prefs.disableAnimations || systemReduceMotion),
                     glassOpacity: CGFloat(prefs.glassOpacity),
                     cornerRadius: CGFloat(prefs.cornerRadius))
    }

    @objc private func preferencesDidChange(_ note: Notification) {
        refresh()
    }

    /// Recomputes the theme and broadcasts it if anything visual changed.
    func refresh() {
        let theme = ThemeManager.makeTheme()
        guard theme != current else { return }
        current = theme
        NotificationCenter.default.post(name: ThemeManager.didChangeNotification, object: self)
    }

    func setAppearance(_ appearance: Preferences.Appearance) {
        Preferences.shared.appearance = appearance
    }

    func toggleAppearance() {
        setAppearance(current.isDark ? .light : .dark)
    }

    /// Runs an animation only when animations are enabled.
    static func animate(_ changes: @escaping (NSAnimationContext) -> Void, completion: (() -> Void)? = nil) {
        let duration = shared.current.animationDuration
        if duration <= 0 {
            NSAnimationContext.beginGrouping()
            NSAnimationContext.current.duration = 0
            changes(NSAnimationContext.current)
            NSAnimationContext.endGrouping()
            completion?()
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            changes(context)
        }, completionHandler: completion)
    }
}
