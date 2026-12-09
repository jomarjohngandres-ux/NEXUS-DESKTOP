//
//  HotKey.swift
//  NEXUS DESKTOP — Tahoe Edition
//
//  System-wide ⌥Space shortcut that brings NEXUS forward with search open.
//
//  Uses Carbon's RegisterEventHotKey, which has been available since
//  Mac OS X 10.0 and — unlike a global NSEvent monitor — needs no
//  Accessibility permission and receives only this one key combination
//  (NEXUS never sees any other keystrokes).
//

import Cocoa
import Carbon

final class HotKey {

    static let shared = HotKey()
    static let pressedNotification = Notification.Name("NexusGlobalHotKeyPressed")

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let signature: OSType = 0x4E58_5553 // 'NXUS'

    private init() {}

    var isRegistered: Bool { return hotKeyRef != nil }

    /// Registers ⌥Space. Returns false if another app already owns it.
    @discardableResult
    func register() -> Bool {
        guard hotKeyRef == nil else { return true }
        installHandlerIfNeeded()

        let id = EventHotKeyID(signature: signature, id: 1)
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(UInt32(kVK_Space),
                                         UInt32(optionKey),
                                         id,
                                         GetApplicationEventTarget(),
                                         0,
                                         &ref)
        guard status == noErr, let registered = ref else {
            Log.debug("RegisterEventHotKey failed: \(status)")
            return false
        }
        hotKeyRef = registered
        return true
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func installHandlerIfNeeded() {
        guard handlerRef == nil else { return }
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        // The C callback cannot capture context, so it simply posts a
        // notification that the app delegate listens for.
        let callback: EventHandlerUPP = { _, _, _ -> OSStatus in
            DispatchQueue.main.async {
                NotificationCenter.default.post(name: HotKey.pressedNotification, object: nil)
            }
            return noErr
        }
        var ref: EventHandlerRef?
        let status = InstallEventHandler(GetApplicationEventTarget(), callback, 1, &eventType, nil, &ref)
        if status == noErr {
            handlerRef = ref
        }
    }
}
