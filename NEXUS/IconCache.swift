//
//  IconCache.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Application icons (.icns) can contain images up to 1024×1024. Keeping those
//  around for 100+ apps would waste a lot of RAM on a 2 GB/4 GB MacBook Air,
//  so each icon is rendered once, off the main thread, into a small bitmap at
//  exactly the size it is displayed, then cached in an NSCache (which the
//  system can purge automatically under memory pressure).
//

import Cocoa

final class IconCache {

    static let shared = IconCache()

    private let cache = NSCache<NSString, NSImage>()
    private let queue = DispatchQueue(label: "com.jomarandres.nexus.icons", qos: .userInitiated)
    /// Callbacks waiting for an icon already being rendered. Main thread only.
    private var pending: [String: [(NSImage) -> Void]] = [:]

    private init() {
        cache.countLimit = 500
    }

    private func key(path: String, size: CGFloat) -> String {
        return "\(Int(size))|\(path)"
    }

    /// Returns a cached icon immediately, or nil if it has not been rendered yet.
    func cachedIcon(forPath path: String, size: CGFloat) -> NSImage? {
        return cache.object(forKey: key(path: path, size: size) as NSString)
    }

    /// Delivers the icon on the main thread. Never fails: missing or unreadable
    /// apps get the generic application icon.
    func icon(forPath path: String, size: CGFloat, completion: @escaping (NSImage) -> Void) {
        assert(Thread.isMainThread)
        let cacheKey = key(path: path, size: size)
        if let image = cache.object(forKey: cacheKey as NSString) {
            completion(image)
            return
        }
        if pending[cacheKey] != nil {
            pending[cacheKey]?.append(completion)
            return
        }
        pending[cacheKey] = [completion]

        let scale = NSScreen.main?.backingScaleFactor ?? 1
        queue.async { [weak self] in
            let image = IconCache.render(path: path, size: size, scale: scale)
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.cache.setObject(image, forKey: cacheKey as NSString)
                let waiting = self.pending.removeValue(forKey: cacheKey) ?? []
                for callback in waiting {
                    callback(image)
                }
            }
        }
    }

    func removeAll() {
        cache.removeAllObjects()
    }

    private static func render(path: String, size: CGFloat, scale: CGFloat) -> NSImage {
        let workspace = NSWorkspace.shared
        let source: NSImage
        if FileManager.default.fileExists(atPath: path) {
            source = workspace.icon(forFile: path)
        } else {
            source = workspace.icon(forFileType: "com.apple.application-bundle")
        }

        let pixels = max(1, Int((size * scale).rounded()))
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil,
                                         pixelsWide: pixels,
                                         pixelsHigh: pixels,
                                         bitsPerSample: 8,
                                         samplesPerPixel: 4,
                                         hasAlpha: true,
                                         isPlanar: false,
                                         colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0,
                                         bitsPerPixel: 0) else {
            return source
        }
        rep.size = NSSize(width: size, height: size)

        NSGraphicsContext.saveGraphicsState()
        if let context = NSGraphicsContext(bitmapImageRep: rep) {
            NSGraphicsContext.current = context
            context.imageInterpolation = .high
            source.draw(in: NSRect(x: 0, y: 0, width: size, height: size),
                        from: .zero,
                        operation: .sourceOver,
                        fraction: 1)
            context.flushGraphics()
        }
        NSGraphicsContext.restoreGraphicsState()

        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}
