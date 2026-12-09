//
//  LoginItem.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  "Launch at login" using the user's standard Login Items list
//  (System Preferences › Users & Groups › Login Items), managed through
//  System Events with a fixed AppleScript. Nothing is hidden: the entry is
//  visible there and can be removed by the user at any time.
//
//  Why not SMAppService / SMLoginItemSetEnabled? SMAppService is macOS 13+,
//  and SMLoginItemSetEnabled requires a separate helper app bundle. The
//  Login Items list works on High Sierra without either.
//
//  On macOS 10.14+ the system asks once for permission to control
//  System Events; on High Sierra no prompt is shown.
//

import Cocoa

enum LoginItem {

    /// Apple documents NSAppleScript as main-thread only, so scripts run on
    /// the main queue (deferred, so the UI updates first). They are tiny and
    /// only run when the user opens Settings or flips the switch.
    private static let queue = DispatchQueue.main

    private static var appPath: String { return Bundle.main.bundlePath }
    private static var itemName: String {
        return (appPath as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")
    }

    /// Escapes a string for use inside an AppleScript string literal.
    private static func quoted(_ text: String) -> String {
        let escaped = text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }

    /// Checks the Login Items list. Calls back on the main thread.
    static func isEnabled(completion: @escaping (Bool) -> Void) {
        let source = "tell application \"System Events\" to get the path of every login item"
        run(source) { result in
            guard let descriptor = result else { completion(false); return }
            var found = false
            let count = descriptor.numberOfItems
            if count > 0 {
                for index in 1...count {
                    if descriptor.atIndex(index)?.stringValue == appPath { found = true }
                }
            } else if descriptor.stringValue == appPath {
                found = true
            }
            completion(found)
        }
    }

    /// Adds or removes NEXUS from Login Items. Calls back on the main thread
    /// with an error message, or nil on success.
    static func setEnabled(_ enabled: Bool, completion: @escaping (String?) -> Void) {
        let source: String
        if enabled {
            source = """
            tell application "System Events"
                if not (exists login item \(quoted(itemName))) then
                    make login item at end with properties {path:\(quoted(appPath)), hidden:false}
                end if
            end tell
            """
        } else {
            source = """
            tell application "System Events"
                if exists login item \(quoted(itemName)) then delete login item \(quoted(itemName))
            end tell
            """
        }
        runReportingError(source, completion: completion)
    }

    private static func run(_ source: String, completion: @escaping (NSAppleEventDescriptor?) -> Void) {
        queue.async {
            var error: NSDictionary?
            let result = NSAppleScript(source: source)?.executeAndReturnError(&error)
            completion(error == nil ? result : nil)
        }
    }

    private static func runReportingError(_ source: String, completion: @escaping (String?) -> Void) {
        queue.async {
            var error: NSDictionary?
            _ = NSAppleScript(source: source)?.executeAndReturnError(&error)
            let message = error?["NSAppleScriptErrorMessage"] as? String
            completion(error == nil ? nil : (message ?? "Login Items could not be changed."))
        }
    }
}
