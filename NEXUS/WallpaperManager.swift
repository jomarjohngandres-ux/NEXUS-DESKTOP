//
//  WallpaperManager.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Version 1.0 ships the built-in Tahoe-inspired gradient wallpapers.
//  User-selected images arrive in version 1.2.
//
//  The wallpaper is a single static CAGradientLayer: it is drawn once by the
//  GPU and never redrawn on a timer, so it costs almost nothing at idle.
//

import Cocoa

final class WallpaperView: NSView {

    private let gradient = CAGradientLayer()
    private let horizon = CAGradientLayer()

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
        layer?.addSublayer(gradient)
        layer?.addSublayer(horizon)
        apply(theme: ThemeManager.shared.current)
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        gradient.frame = bounds
        // A soft "lake horizon" band across the lower third.
        horizon.frame = NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height * 0.55)
        CATransaction.commit()
    }

    func apply(theme: Theme) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Layer coordinates on macOS: (0,0) is bottom-left.
        gradient.startPoint = CGPoint(x: 0.5, y: 1.0)
        gradient.endPoint = CGPoint(x: 0.5, y: 0.0)
        horizon.startPoint = CGPoint(x: 0.0, y: 0.0)
        horizon.endPoint = CGPoint(x: 1.0, y: 1.0)

        if theme.isDark {
            gradient.colors = [
                NSColor(calibratedRed: 0.02, green: 0.03, blue: 0.07, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.04, green: 0.09, blue: 0.20, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.03, green: 0.20, blue: 0.36, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.01, green: 0.04, blue: 0.09, alpha: 1).cgColor
            ]
            gradient.locations = [0.0, 0.45, 0.72, 1.0]
            horizon.colors = [
                NSColor(calibratedRed: 0.00, green: 0.45, blue: 0.90, alpha: 0.22).cgColor,
                NSColor(calibratedRed: 0.00, green: 0.00, blue: 0.00, alpha: 0.0).cgColor
            ]
        } else {
            gradient.colors = [
                NSColor(calibratedRed: 0.73, green: 0.84, blue: 0.96, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.86, green: 0.91, blue: 0.98, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.55, green: 0.74, blue: 0.92, alpha: 1).cgColor,
                NSColor(calibratedRed: 0.36, green: 0.56, blue: 0.80, alpha: 1).cgColor
            ]
            gradient.locations = [0.0, 0.45, 0.72, 1.0]
            horizon.colors = [
                NSColor(calibratedRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.30).cgColor,
                NSColor(calibratedRed: 1.0, green: 1.0, blue: 1.0, alpha: 0.0).cgColor
            ]
        }
        CATransaction.commit()
    }
}
