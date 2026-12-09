//
//  Log.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  Debug-only logging. In Release builds the message closure is never
//  evaluated, so logging costs nothing on the target hardware.
//

import Foundation

enum Log {
    static func debug(_ message: @autoclosure () -> String) {
        #if DEBUG
        print("[NEXUS] \(message())")
        #endif
    }
}
