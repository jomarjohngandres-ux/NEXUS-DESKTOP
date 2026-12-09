//
//  Preferences.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Typed wrapper around UserDefaults. Every setting is stored locally on the
//  Mac; nothing is ever sent over the network.
//

import Foundation

final class Preferences {

    static let shared = Preferences()

    enum Appearance: String {
        case dark
        case light
    }

    /// Limits keep the stored lists tiny and lookups trivially fast.
    static let maxRecents = 12
    static let maxSearchHistory = 8

    private enum Key {
        static let appearance = "nexus.appearance"
        static let recents = "nexus.recentApplicationPaths"
        static let searchHistory = "nexus.searchHistory"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.appearance: Appearance.dark.rawValue
        ])
    }

    // MARK: Appearance

    var appearance: Appearance {
        get {
            return Appearance(rawValue: defaults.string(forKey: Key.appearance) ?? "") ?? .dark
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.appearance)
        }
    }

    // MARK: Recently launched applications

    /// Paths of recently launched applications, most recent first.
    var recentApplicationPaths: [String] {
        get { return defaults.stringArray(forKey: Key.recents) ?? [] }
        set { defaults.set(Array(newValue.prefix(Preferences.maxRecents)), forKey: Key.recents) }
    }

    func recordLaunch(path: String) {
        var list = recentApplicationPaths
        list.removeAll { $0 == path }
        list.insert(path, at: 0)
        recentApplicationPaths = list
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
}
