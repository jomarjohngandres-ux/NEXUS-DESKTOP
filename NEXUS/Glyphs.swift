//
//  Glyphs.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Small template icons drawn in code. SF Symbols do not exist on High Sierra,
//  so the toolbar icons are drawn with NSBezierPath. As template images they
//  are automatically tinted white or black by the current appearance.
//

import Cocoa

enum Glyphs {

    private static func template(size: CGFloat = 16, draw: @escaping (NSRect) -> Void) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size), flipped: false) { rect in
            NSColor.black.setStroke()
            NSColor.black.setFill()
            draw(rect)
            return true
        }
        image.isTemplate = true
        return image
    }

    static let search: NSImage = template { rect in
        let circle = NSBezierPath(ovalIn: NSRect(x: rect.width * 0.12, y: rect.height * 0.34,
                                                 width: rect.width * 0.52, height: rect.height * 0.52))
        circle.lineWidth = 1.7
        circle.stroke()
        let handle = NSBezierPath()
        handle.move(to: NSPoint(x: rect.width * 0.56, y: rect.height * 0.40))
        handle.line(to: NSPoint(x: rect.width * 0.86, y: rect.height * 0.10))
        handle.lineWidth = 2.0
        handle.lineCapStyle = .round
        handle.stroke()
    }

    /// Half-filled circle: toggles dark/light appearance.
    static let appearance: NSImage = template { rect in
        let inset = rect.insetBy(dx: rect.width * 0.14, dy: rect.height * 0.14)
        let ring = NSBezierPath(ovalIn: inset)
        ring.lineWidth = 1.6
        ring.stroke()
        let half = NSBezierPath()
        half.appendArc(withCenter: NSPoint(x: inset.midX, y: inset.midY),
                       radius: inset.width / 2,
                       startAngle: 90,
                       endAngle: 270,
                       clockwise: false)
        half.close()
        half.fill()
    }

    static let refresh: NSImage = template { rect in
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let radius = rect.width * 0.32
        let arc = NSBezierPath()
        arc.appendArc(withCenter: center, radius: radius, startAngle: 60, endAngle: 360, clockwise: false)
        arc.lineWidth = 1.6
        arc.lineCapStyle = .round
        arc.stroke()
        // Arrow head at the start of the arc.
        let tip = NSPoint(x: center.x + radius * cos(.pi / 3), y: center.y + radius * sin(.pi / 3))
        let head = NSBezierPath()
        head.move(to: NSPoint(x: tip.x - rect.width * 0.20, y: tip.y + rect.height * 0.06))
        head.line(to: tip)
        head.line(to: NSPoint(x: tip.x - rect.width * 0.04, y: tip.y - rect.height * 0.20))
        head.lineWidth = 1.6
        head.lineCapStyle = .round
        head.lineJoinStyle = .round
        head.stroke()
    }

    static let history: NSImage = template { rect in
        let inset = rect.insetBy(dx: rect.width * 0.14, dy: rect.height * 0.14)
        let ring = NSBezierPath(ovalIn: inset)
        ring.lineWidth = 1.5
        ring.stroke()
        let hands = NSBezierPath()
        hands.move(to: NSPoint(x: inset.midX, y: inset.midY + inset.height * 0.30))
        hands.line(to: NSPoint(x: inset.midX, y: inset.midY))
        hands.line(to: NSPoint(x: inset.midX + inset.width * 0.24, y: inset.midY - inset.height * 0.12))
        hands.lineWidth = 1.5
        hands.lineCapStyle = .round
        hands.stroke()
    }

    /// Gear for Settings.
    static let settings: NSImage = template { rect in
        let center = NSPoint(x: rect.midX, y: rect.midY)
        let teeth = NSBezierPath()
        teeth.lineWidth = 2.6
        teeth.lineCapStyle = .round
        for index in 0..<8 {
            let angle = CGFloat(index) * .pi / 4
            teeth.move(to: NSPoint(x: center.x + cos(angle) * rect.width * 0.30,
                                   y: center.y + sin(angle) * rect.height * 0.30))
            teeth.line(to: NSPoint(x: center.x + cos(angle) * rect.width * 0.42,
                                   y: center.y + sin(angle) * rect.height * 0.42))
        }
        teeth.stroke()
        let ring = NSBezierPath(ovalIn: rect.insetBy(dx: rect.width * 0.22, dy: rect.height * 0.22))
        ring.lineWidth = 2.2
        ring.stroke()
    }

    /// Circled "i" for System Information.
    static let info: NSImage = template { rect in
        let inset = rect.insetBy(dx: rect.width * 0.12, dy: rect.height * 0.12)
        let ring = NSBezierPath(ovalIn: inset)
        ring.lineWidth = 1.5
        ring.stroke()
        let stem = NSBezierPath()
        stem.move(to: NSPoint(x: rect.midX, y: rect.height * 0.28))
        stem.line(to: NSPoint(x: rect.midX, y: rect.height * 0.56))
        stem.lineWidth = 1.8
        stem.lineCapStyle = .round
        stem.stroke()
        let dotSize = rect.width * 0.13
        NSBezierPath(ovalIn: NSRect(x: rect.midX - dotSize / 2, y: rect.height * 0.66,
                                    width: dotSize, height: dotSize)).fill()
    }
}
