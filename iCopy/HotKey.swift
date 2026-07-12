//
//  HotKey.swift
//  iCopy
//

import AppKit
import Carbon.HIToolbox

nonisolated enum HotKeyAction: UInt32 {
    case openHistory = 1
    case queueCopy = 2
    case pasteNext = 3

    var keyCode: UInt32 {
        switch self {
        case .openHistory: UInt32(kVK_ANSI_V)
        case .queueCopy: UInt32(kVK_ANSI_C)
        case .pasteNext: UInt32(kVK_ANSI_V)
        }
    }

    var modifiers: UInt32 {
        switch self {
        case .openHistory: UInt32(cmdKey | shiftKey)
        case .queueCopy: UInt32(cmdKey | shiftKey)
        case .pasteNext: UInt32(cmdKey | optionKey)
        }
    }

    var shortcutLabel: String {
        switch self {
        case .openHistory: "⌘⇧V"
        case .queueCopy: "⌘⇧C"
        case .pasteNext: "⌘⌥V"
        }
    }
}

/// Global hotkeys via Carbon's `RegisterEventHotKey`, which — unlike NSEvent
/// global monitors — work without Accessibility permission.
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    var onAction: ((HotKeyAction) -> Void)?

    private var refs: [HotKeyAction: EventHotKeyRef] = [:]
    private var eventHandler: EventHandlerRef?

    var isRegistered: Bool { !refs.isEmpty }

    private init() {}

    func setEnabled(_ enabled: Bool) {
        enabled ? register() : unregister()
    }

    func register() {
        guard refs.isEmpty else { return }
        installHandlerIfNeeded()

        for action in [HotKeyAction.openHistory, .queueCopy, .pasteNext] {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: OSType(0x6943_5059), id: action.rawValue) // 'iCPY'
            let status = RegisterEventHotKey(
                action.keyCode,
                action.modifiers,
                id,
                GetEventDispatcherTarget(),
                0,
                &ref
            )
            if status == noErr, let ref {
                refs[action] = ref
            }
        }
    }

    func unregister() {
        for ref in refs.values {
            UnregisterEventHotKey(ref)
        }
        refs.removeAll()
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetEventDispatcherTarget(),
            { _, event, userData -> OSStatus in
                guard let userData, let event else { return noErr }
                var id = EventHotKeyID()
                let status = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &id
                )
                guard status == noErr, let action = HotKeyAction(rawValue: id.id) else { return noErr }
                let center = Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    center.onAction?(action)
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }
}
