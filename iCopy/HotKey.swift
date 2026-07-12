//
//  HotKey.swift
//  iCopy
//

import AppKit
import Carbon.HIToolbox

/// Global ⌘⇧V hotkey via Carbon's `RegisterEventHotKey`, which — unlike
/// NSEvent global monitors — works without Accessibility permission.
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    var onHotKey: (() -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?

    var isRegistered: Bool { hotKeyRef != nil }

    private init() {}

    func setEnabled(_ enabled: Bool) {
        enabled ? register() : unregister()
    }

    func register() {
        guard hotKeyRef == nil else { return }

        if eventHandler == nil {
            var eventType = EventTypeSpec(
                eventClass: OSType(kEventClassKeyboard),
                eventKind: UInt32(kEventHotKeyPressed)
            )
            InstallEventHandler(
                GetEventDispatcherTarget(),
                { _, _, userData -> OSStatus in
                    guard let userData else { return noErr }
                    let center = Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
                    DispatchQueue.main.async {
                        center.onHotKey?()
                    }
                    return noErr
                },
                1,
                &eventType,
                Unmanaged.passUnretained(self).toOpaque(),
                &eventHandler
            )
        }

        let hotKeyID = EventHotKeyID(signature: OSType(0x6943_5059), id: 1) // 'iCPY'
        RegisterEventHotKey(
            UInt32(kVK_ANSI_V),
            UInt32(cmdKey | shiftKey),
            hotKeyID,
            GetEventDispatcherTarget(),
            0,
            &hotKeyRef
        )
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
    }
}
