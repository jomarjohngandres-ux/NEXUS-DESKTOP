//
//  WallpaperManager.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Built-in Tahoe-inspired gradient wallpapers plus an optional user image.
//
//  Performance notes for the 2010 MacBook Air:
//  • Gradients are a static CAGradientLayer — drawn once by the GPU and never
//    redrawn on a timer.
//  • Custom images are decoded once on a background thread and downsampled
//    to the screen size, so a 20-megapixel photo does not sit in RAM at full
//    resolution.
//

import Cocoa
import ImageIO

final class WallpaperManager {

    static let shared = WallpaperManager()

    private let queue = DispatchQueue(label: "com.jomarandres.nexus.wallpaper", qos: .utility)
    private var cachedImagePath: String?
    private var cachedImage: CGImage?

    private init() {}

    /// The wallpaper that should be shown right now.
    func resolvedWallpaper(for theme: Theme) -> Preferences.Wallpaper {
        let choice = Preferences.shared.wallpaper
        switch choice {
        case .automatic:
            return theme.isDark ? .tahoeNight : .tahoeDawn
        case .custom:
            if let path = Preferences.shared.customWallpaperPath, FileManager.default.isReadableFile(atPath: path) {
                return .custom
            }
            return theme.isDark ? .tahoeNight : .tahoeDawn
        default:
            return choice
        }
    }

    /// Gradient stops (top → bottom) for the built-in wallpapers.
    func gradientColors(for wallpaper: Preferences.Wallpaper) -> [NSColor] {
        switch wallpaper {
        case .tahoeDawn:
            return [NSColor(calibratedRed: 0.73, green: 0.84, blue: 0.96, alpha: 1),
                    NSColor(calibratedRed: 0.86, green: 0.91, blue: 0.98, alpha: 1),
                    NSColor(calibratedRed: 0.55, green: 0.74, blue: 0.92, alpha: 1),
                    NSColor(calibratedRed: 0.36, green: 0.56, blue: 0.80, alpha: 1)]
        case .lakeBlue:
            return [NSColor(calibratedRed: 0.02, green: 0.16, blue: 0.33, alpha: 1),
                    NSColor(calibratedRed: 0.00, green: 0.36, blue: 0.60, alpha: 1),
                    NSColor(calibratedRed: 0.05, green: 0.52, blue: 0.72, alpha: 1),
                    NSColor(calibratedRed: 0.01, green: 0.14, blue: 0.27, alpha: 1)]
        case .charcoal:
            return [NSColor(calibratedWhite: 0.13, alpha: 1),
                    NSColor(calibratedWhite: 0.13, alpha: 1),
                    NSColor(calibratedWhite: 0.13, alpha: 1),
                    NSColor(calibratedWhite: 0.13, alpha: 1)]
        default: // tahoeNight
            return [NSColor(calibratedRed: 0.02, green: 0.03, blue: 0.07, alpha: 1),
                    NSColor(calibratedRed: 0.04, green: 0.09, blue: 0.20, alpha: 1),
                    NSColor(calibratedRed: 0.03, green: 0.20, blue: 0.36, alpha: 1),
                    NSColor(calibratedRed: 0.01, green: 0.04, blue: 0.09, alpha: 1)]
        }
    }

    /// Asks the user for an image and makes it the wallpaper.
    func chooseCustomImage(for window: NSWindow?, completion: ((Bool) -> Void)? = nil) {
        let panel = NSOpenPanel()
        panel.title = "Choose a Wallpaper"
        panel.prompt = "Use as Wallpaper"
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedFileTypes = ["public.image"]
        panel.directoryURL = URL(fileURLWithPath: "/Library/Desktop Pictures", isDirectory: true)

        let handler: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else {
                completion?(false)
                return
            }
            Preferences.shared.performBatch {
                Preferences.shared.customWallpaperPath = url.path
                Preferences.shared.wallpaper = .custom
            }
            completion?(true)
        }
        if let window = window {
            panel.beginSheetModal(for: window, completionHandler: handler)
        } else {
            handler(panel.runModal())
        }
    }

    /// Loads and downsamples the custom image off the main thread.
    func loadCustomImage(maxPixelSize: CGFloat, completion: @escaping (CGImage?) -> Void) {
        guard let path = Preferences.shared.customWallpaperPath else {
            completion(nil)
            return
        }
        if path == cachedImagePath, let image = cachedImage {
            completion(image)
            return
        }
        queue.async { [weak self] in
            let url = URL(fileURLWithPath: path) as CFURL
            var image: CGImage?
            if let source = CGImageSourceCreateWithURL(url, nil) {
                let options: [CFString: Any] = [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceShouldCacheImmediately: true,
                    kCGImageSourceThumbnailMaxPixelSize: max(512, Int(maxPixelSize))
                ]
                image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
            }
            DispatchQueue.main.async {
                self?.cachedImagePath = path
                self?.cachedImage = image
                completion(image)
            }
        }
    }
}

final class WallpaperView: NSView {

    private let gradient = CAGradientLayer()
    private let horizon = CAGradientLayer()
    private let imageLayer = CALayer()
    private var currentImagePath: String?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        commonInit()
    }

    required init?(coder decoder: NSCoder) {
        super.init(coder: decoder)
        commonInit()
    }

    private func commonInit() {
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        imageLayer.contentsGravity = .resizeAspectFill
        imageLayer.masksToBounds = true
        imageLayer.isHidden = true
        layer?.addSublayer(gradient)
        layer?.addSublayer(horizon)
        layer?.addSublayer(imageLayer)
        apply(theme: ThemeManager.shared.current)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = bounds
        imageLayer.frame = bounds
        // A soft "lake horizon" band across the lower half.
        horizon.frame = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height * 0.55)
        CATransaction.commit()
    }

    func apply(theme: Theme) {
        let manager = WallpaperManager.shared
        let wallpaper = manager.resolvedWallpaper(for: theme)

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Layer coordinates on macOS: (0,0) is bottom-left.
        gradient.startPoint = CGPoint(x: 0.5, y: 1.0)
        gradient.endPoint = CGPoint(x: 0.5, y: 0.0)
        gradient.colors = manager.gradientColors(for: wallpaper == .custom ? (theme.isDark ? .tahoeNight : .tahoeDawn) : wallpaper).map { $0.cgColor }
        gradient.locations = [0.0, 0.45, 0.72, 1.0]

        horizon.startPoint = CGPoint(x: 0.0, y: 0.0)
        horizon.endPoint = CGPoint(x: 1.0, y: 1.0)
        let glow: NSColor = theme.isDark
            ? NSColor(calibratedRed: 0.0, green: 0.45, blue: 0.90, alpha: 0.22)
            : NSColor(calibratedWhite: 1.0, alpha: 0.30)
        horizon.colors = [glow.cgColor, glow.withAlphaComponent(0).cgColor]
        horizon.isHidden = (wallpaper == .charcoal || wallpaper == .custom)
        CATransaction.commit()

        if wallpaper == .custom {
            let path = Preferences.shared.customWallpaperPath
            guard path != currentImagePath || imageLayer.contents == nil else {
                imageLayer.isHidden = false
                return
            }
            currentImagePath = path
            let screen = window?.screen ?? NSScreen.main
            let scale = screen?.backingScaleFactor ?? 1
            let longest = max(screen?.frame.width ?? 1440, screen?.frame.height ?? 900) * scale
            manager.loadCustomImage(maxPixelSize: longest) { [weak self] image in
                guard let self = self else { return }
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                self.imageLayer.contents = image
                self.imageLayer.isHidden = (image == nil)
                CATransaction.commit()
            }
        } else {
            imageLayer.isHidden = true
            imageLayer.contents = nil
            currentImagePath = nil
        }
    }
}
