//
//  AppScanner.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Finds installed applications. Scanning is read-only: NEXUS never moves,
//  modifies, or deletes any application or system file.
//

import Cocoa

struct AppEntry: Equatable {
    let name: String
    let url: URL
    let bundleIdentifier: String?
    /// Lowercased, accent-folded name used for fast matching.
    let searchKey: String

    var path: String { return url.path }

    init(name: String, url: URL, bundleIdentifier: String?) {
        self.name = name
        self.url = url
        self.bundleIdentifier = bundleIdentifier
        self.searchKey = AppEntry.normalize(name)
    }

    static func normalize(_ text: String) -> String {
        return text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).lowercased()
    }

    static func == (lhs: AppEntry, rhs: AppEntry) -> Bool {
        return lhs.path == rhs.path
    }
}

final class AppScanner {

    static let shared = AppScanner()
    static let didUpdateNotification = Notification.Name("NexusAppLibraryDidUpdate")

    /// Sorted alphabetically. Only read/written on the main thread.
    private(set) var apps: [AppEntry] = []
    private(set) var isScanning = false
    private(set) var hasCompletedScan = false

    private let queue = DispatchQueue(label: "com.jomarandres.nexus.scanner", qos: .utility)

    /// Folder depth below each root. 3 covers /Applications/Utilities and
    /// vendor folders such as /Applications/Microsoft Office/…
    private let maxDepth = 3

    var searchRoots: [URL] {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            home.appendingPathComponent("Applications", isDirectory: true),
            // Exists only on macOS 10.15+; harmlessly skipped on High Sierra.
            URL(fileURLWithPath: "/System/Applications", isDirectory: true)
        ]
    }

    /// Individual apps outside the scanned folders that users expect to see.
    var extraApplications: [URL] {
        return [URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app", isDirectory: true)]
    }

    // MARK: Lookup

    func app(atPath path: String) -> AppEntry? {
        return apps.first { $0.path == path }
    }

    // MARK: Scanning

    /// Rescans in the background and posts `didUpdateNotification` on the main
    /// thread when done. Repeated calls while a scan is running are ignored.
    func refresh(completion: (() -> Void)? = nil) {
        assert(Thread.isMainThread)
        guard !isScanning else { return }
        isScanning = true
        let roots = searchRoots
        let extras = extraApplications
        let depth = maxDepth
        queue.async { [weak self] in
            let found = AppScanner.scan(roots: roots, extras: extras, maxDepth: depth)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.apps = found
                self.isScanning = false
                self.hasCompletedScan = true
                Log.debug("Scan finished: \(found.count) applications")
                NotificationCenter.default.post(name: AppScanner.didUpdateNotification, object: self)
                completion?()
            }
        }
    }

    /// Pure function so it can run on any thread.
    static func scan(roots: [URL], extras: [URL], maxDepth: Int) -> [AppEntry] {
        let fm = FileManager.default
        var seen = Set<String>()
        var result: [AppEntry] = []

        func consider(_ url: URL) {
            let resolved = url.resolvingSymlinksInPath()
            guard fm.fileExists(atPath: resolved.path) else { return }
            guard seen.insert(resolved.path).inserted else { return }
            if let entry = makeEntry(url: url) {
                result.append(entry)
            }
        }

        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey]
        for root in roots {
            var isDirectory: ObjCBool = false
            guard fm.fileExists(atPath: root.path, isDirectory: &isDirectory), isDirectory.boolValue else { continue }

            let rootDepth = root.standardizedFileURL.pathComponents.count
            let enumerator = fm.enumerator(at: root,
                                           includingPropertiesForKeys: keys,
                                           options: [.skipsHiddenFiles, .skipsPackageDescendants],
                                           errorHandler: { url, error in
                                               // Unreadable folders are skipped, never fatal.
                                               Log.debug("Skipping \(url.path): \(error.localizedDescription)")
                                               return true
                                           })
            guard let files = enumerator else { continue }

            for case let url as URL in files {
                if url.pathExtension.caseInsensitiveCompare("app") == .orderedSame {
                    files.skipDescendants()
                    consider(url)
                } else if url.standardizedFileURL.pathComponents.count - rootDepth >= maxDepth {
                    files.skipDescendants()
                }
            }
        }

        for url in extras {
            consider(url)
        }

        result.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        return result
    }

    private static func makeEntry(url: URL) -> AppEntry? {
        let fm = FileManager.default
        // displayName(atPath:) hides ".app" and returns the localized name.
        var name = fm.displayName(atPath: url.path)
        if name.lowercased().hasSuffix(".app") {
            name = String(name.dropLast(4))
        }
        guard !name.isEmpty else { return nil }
        let bundleID = Bundle(url: url)?.bundleIdentifier
        return AppEntry(name: name, url: url, bundleIdentifier: bundleID)
    }

    // MARK: Search

    /// Ranked, case- and accent-insensitive search.
    /// Order: name prefix, then word prefix, then substring; ties stay alphabetical.
    func search(_ query: String, limit: Int? = nil) -> [AppEntry] {
        let needle = AppEntry.normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !needle.isEmpty else { return apps }

        var prefix: [AppEntry] = []
        var wordPrefix: [AppEntry] = []
        var contains: [AppEntry] = []
        let spacedNeedle = " " + needle

        for app in apps {
            let key = app.searchKey
            if key.hasPrefix(needle) {
                prefix.append(app)
            } else if key.contains(spacedNeedle) {
                wordPrefix.append(app)
            } else if key.contains(needle) {
                contains.append(app)
            }
        }

        let ranked = prefix + wordPrefix + contains
        if let limit = limit, ranked.count > limit {
            return Array(ranked.prefix(limit))
        }
        return ranked
    }
}
