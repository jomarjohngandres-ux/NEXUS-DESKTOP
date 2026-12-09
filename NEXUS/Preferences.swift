//
//  Preferences.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Typed wrapper around UserDefaults. Every setting is stored locally on the
//  Mac (~/Library/Preferences/com.jomarandres.nexus-desktop.plist); nothing is
//  ever sent over the network.
//

import Foundation

final class Preferences {

    static let shared = Preferences()
    /// Posted (on the main thread) whenever any preference changes.
    static let didChangeNotification = Notification.Name("NexusPreferencesDidChange")

    enum Appearance: String {
        case dark
        case light
    }

    enum AccentColor: String, CaseIterable {
        case blue, purple, pink, red, orange, green, graphite

        var title: String { return rawValue.capitalized }
    }

    enum DockPosition: String, CaseIterable {
        case bottom, left, right

        var title: String { return rawValue.capitalized }
    }

    enum Wallpaper: String, CaseIterable {
        /// Follows the dark/light appearance.
        case automatic
        case tahoeNight
        case tahoeDawn
        case lakeBlue
        case charcoal
        case custom

        var title: String {
            switch self {
            case .automatic: return "Automatic (matches appearance)"
            case .tahoeNight: return "Tahoe Night"
            case .tahoeDawn: return "Tahoe Dawn"
            case .lakeBlue: return "Lake Blue"
            case .charcoal: return "Charcoal (solid)"
            case .custom: return "Custom Image\u{2026}"
            }
        }
    }

    /// Limits keep the stored lists tiny and lookups trivially fast.
    static let maxRecents = 12
    static let maxSearchHistory = 8
    static let dockIconSizeRange: ClosedRange<Double> = 32...64
    static let transparencyRange: ClosedRange<Double> = 0.4...1.0
    static let cornerRadiusRange: ClosedRange<Double> = 0...24

    private enum Key {
        static let appearance = "nexus.appearance"
        static let accentColor = "nexus.accentColor"
        static let wallpaper = "nexus.wallpaper"
        static let customWallpaperPath = "nexus.customWallpaperPath"
        static let glassOpacity = "nexus.glassOpacity"
        static let cornerRadius = "nexus.cornerRadius"
        static let lowPerformanceMode = "nexus.lowPerformanceMode"
        static let disableAnimations = "nexus.disableAnimations"
        static let reduceBlur = "nexus.reduceBlur"
        static let reduceShadows = "nexus.reduceShadows"
        static let showDock = "nexus.showDock"
        static let dockIconSize = "nexus.dockIconSize"
        static let dockPosition = "nexus.dockPosition"
        static let showWidgets = "nexus.showWidgets"
        static let startMinimized = "nexus.startMinimized"
        static let globalHotKey = "nexus.globalHotKey"
        static let favorites = "nexus.favoritePaths"
        static let favoritesInitialized = "nexus.favoritesInitialized"
        static let recents = "nexus.recentApplicationPaths"
        static let searchHistory = "nexus.searchHistory"
    }

    private let defaults: UserDefaults
    /// Set while several values are changed together so only one
    /// notification is posted.
    private var batchDepth = 0
    private var batchedChange = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        registerDefaults()
    }

    private func registerDefaults() {
        defaults.register(defaults: [
            Key.appearance: Appearance.dark.rawValue,
            Key.accentColor: AccentColor.blue.rawValue,
            Key.wallpaper: Wallpaper.automatic.rawValue,
            Key.glassOpacity: 1.0,
            Key.cornerRadius: 16.0,
            Key.lowPerformanceMode: false,
            Key.disableAnimations: false,
            Key.reduceBlur: false,
            Key.reduceShadows: false,
            Key.showDock: true,
            Key.dockIconSize: 48.0,
            Key.dockPosition: DockPosition.bottom.rawValue,
            Key.showWidgets: true,
            Key.startMinimized: false,
            Key.globalHotKey: true
        ])
    }

    // MARK: Change notification

    private func changed() {
        if batchDepth > 0 {
            batchedChange = true
            return
        }
        NotificationCenter.default.post(name: Preferences.didChangeNotification, object: self)
    }

    /// Groups several changes into one notification.
    func performBatch(_ changes: () -> Void) {
        batchDepth += 1
        changes()
        batchDepth -= 1
        if batchDepth == 0 && batchedChange {
            batchedChange = false
            changed()
        }
    }

    // MARK: Appearance

    var appearance: Appearance {
        get { return Appearance(rawValue: defaults.string(forKey: Key.appearance) ?? "") ?? .dark }
        set { defaults.set(newValue.rawValue, forKey: Key.appearance); changed() }
    }

    var accentColor: AccentColor {
        get { return AccentColor(rawValue: defaults.string(forKey: Key.accentColor) ?? "") ?? .blue }
        set { defaults.set(newValue.rawValue, forKey: Key.accentColor); changed() }
    }

    var wallpaper: Wallpaper {
        get { return Wallpaper(rawValue: defaults.string(forKey: Key.wallpaper) ?? "") ?? .automatic }
        set { defaults.set(newValue.rawValue, forKey: Key.wallpaper); changed() }
    }

    var customWallpaperPath: String? {
        get { return defaults.string(forKey: Key.customWallpaperPath) }
        set { defaults.set(newValue, forKey: Key.customWallpaperPath); changed() }
    }

    /// 1.0 = full glass, lower values let more of the wallpaper show through.
    var glassOpacity: Double {
        get { return clamp(defaults.double(forKey: Key.glassOpacity), Preferences.transparencyRange) }
        set { defaults.set(clamp(newValue, Preferences.transparencyRange), forKey: Key.glassOpacity); changed() }
    }

    var cornerRadius: Double {
        get { return clamp(defaults.double(forKey: Key.cornerRadius), Preferences.cornerRadiusRange) }
        set { defaults.set(clamp(newValue, Preferences.cornerRadiusRange), forKey: Key.cornerRadius); changed() }
    }

    // MARK: Performance

    var lowPerformanceMode: Bool {
        get { return defaults.bool(forKey: Key.lowPerformanceMode) }
        set { defaults.set(newValue, forKey: Key.lowPerformanceMode); changed() }
    }

    var disableAnimations: Bool {
        get { return defaults.bool(forKey: Key.disableAnimations) }
        set { defaults.set(newValue, forKey: Key.disableAnimations); changed() }
    }

    var reduceBlur: Bool {
        get { return defaults.bool(forKey: Key.reduceBlur) }
        set { defaults.set(newValue, forKey: Key.reduceBlur); changed() }
    }

    var reduceShadows: Bool {
        get { return defaults.bool(forKey: Key.reduceShadows) }
        set { defaults.set(newValue, forKey: Key.reduceShadows); changed() }
    }

    // MARK: Dock

    var showDock: Bool {
        get { return defaults.bool(forKey: Key.showDock) }
        set { defaults.set(newValue, forKey: Key.showDock); changed() }
    }

    var dockIconSize: Double {
        get { return clamp(defaults.double(forKey: Key.dockIconSize), Preferences.dockIconSizeRange) }
        set { defaults.set(clamp(newValue, Preferences.dockIconSizeRange), forKey: Key.dockIconSize); changed() }
    }

    var dockPosition: DockPosition {
        get { return DockPosition(rawValue: defaults.string(forKey: Key.dockPosition) ?? "") ?? .bottom }
        set { defaults.set(newValue.rawValue, forKey: Key.dockPosition); changed() }
    }

    // MARK: General

    var showWidgets: Bool {
        get { return defaults.bool(forKey: Key.showWidgets) }
        set { defaults.set(newValue, forKey: Key.showWidgets); changed() }
    }

    var startMinimized: Bool {
        get { return defaults.bool(forKey: Key.startMinimized) }
        set { defaults.set(newValue, forKey: Key.startMinimized); changed() }
    }

    /// ⌥Space system-wide shortcut to bring up NEXUS search.
    var globalHotKeyEnabled: Bool {
        get { return defaults.bool(forKey: Key.globalHotKey) }
        set { defaults.set(newValue, forKey: Key.globalHotKey); changed() }
    }

    // MARK: Favorites (also the dock contents)

    var favoritesInitialized: Bool {
        get { return defaults.bool(forKey: Key.favoritesInitialized) }
        set { defaults.set(newValue, forKey: Key.favoritesInitialized) }
    }

    var favoritePaths: [String] {
        get { return defaults.stringArray(forKey: Key.favorites) ?? [] }
        set {
            var unique: [String] = []
            for path in newValue where !unique.contains(path) { unique.append(path) }
            defaults.set(unique, forKey: Key.favorites)
            favoritesInitialized = true
            changed()
        }
    }

    func isFavorite(path: String) -> Bool {
        return favoritePaths.contains(path)
    }

    func toggleFavorite(path: String) {
        var list = favoritePaths
        if let index = list.firstIndex(of: path) {
            list.remove(at: index)
        } else {
            list.append(path)
        }
        favoritePaths = list
    }

    func moveFavorite(from source: Int, to destination: Int) {
        var list = favoritePaths
        guard list.indices.contains(source) else { return }
        let item = list.remove(at: source)
        list.insert(item, at: min(max(0, destination), list.count))
        favoritePaths = list
    }

    // MARK: Recently launched applications

    /// Paths of recently launched applications, most recent first.
    var recentApplicationPaths: [String] {
        get { return defaults.stringArray(forKey: Key.recents) ?? [] }
        set { defaults.set(Array(newValue.prefix(Preferences.maxRecents)), forKey: Key.recents); changed() }
    }

    func recordLaunch(path: String) {
        var list = recentApplicationPaths
        list.removeAll { $0 == path }
        list.insert(path, at: 0)
        recentApplicationPaths = list
    }

    func clearRecents() {
        recentApplicationPaths = []
    }

    // MARK: Search history

    /// Previous search queries, most recent first.
    var searchHistory: [String] {
        get { return defaults.stringArray(forKey: Key.searchHistory) ?? [] }
        set { defaults.set(Array(newValue.prefix(Preferences.maxSearchHistory)), forKey: Key.searchHistory) }
    }

    func recordSearch(_ query: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        var list = searchHistory
        list.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        list.insert(trimmed, at: 0)
        searchHistory = list
    }

    func clearSearchHistory() {
        defaults.removeObject(forKey: Key.searchHistory)
    }

    // MARK: Reset

    /// Removes every NEXUS setting (favorites, recents, history included).
    func resetAll() {
        if let domain = Bundle.main.bundleIdentifier {
            defaults.removePersistentDomain(forName: domain)
        }
        registerDefaults()
        changed()
    }

    // MARK: Helpers

    private func clamp(_ value: Double, _ range: ClosedRange<Double>) -> Double {
        return min(max(value, range.lowerBound), range.upperBound)
    }
}
