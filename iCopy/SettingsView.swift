//
//  SettingsView.swift
//  iCopy
//

import ServiceManagement
import SwiftUI

struct SettingsView: View {
    @AppStorage(SettingsKeys.hotkeyEnabled) private var hotkeyEnabled = true
    @AppStorage(SettingsKeys.maxItems) private var maxItems = 200
    @AppStorage(SettingsKeys.autoPaste) private var autoPaste = true

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = AXIsProcessTrusted()

    var body: some View {
        Form {
            Section("General") {
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enable in updateLoginItem(enable) }

                Toggle(isOn: $hotkeyEnabled) {
                    Text("Global shortcut")
                    Text("Press ⌘⇧V anywhere to open iCopy.")
                }
                .onChange(of: hotkeyEnabled) { _, on in
                    HotKeyCenter.shared.setEnabled(on)
                }

                Picker("History limit", selection: $maxItems) {
                    ForEach([50, 100, 200, 500], id: \.self) { limit in
                        Text("\(limit) clips").tag(limit)
                    }
                }
                .onChange(of: maxItems) { _, _ in
                    NotificationCenter.default.post(name: .iCopyLimitChanged, object: nil)
                }
            }

            Section("Pasting") {
                Toggle(isOn: $autoPaste) {
                    Text("Paste into the frontmost app")
                    Text("After you pick a clip, iCopy presses ⌘V for you. Needs Accessibility access.")
                }
                .onChange(of: autoPaste) { _, on in
                    if on, !axTrusted { openAccessibilityPane() }
                }

                if autoPaste, !axTrusted {
                    LabeledContent {
                        Button("Open Accessibility Settings") { openAccessibilityPane() }
                    } label: {
                        Label("Accessibility access is off", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
            }

            Section("Privacy") {
                Label {
                    Text("Content marked concealed by password managers is never recorded. Your history never leaves this Mac.")
                } icon: {
                    Image(systemName: "lock.shield")
                }
                .font(.callout)
                .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 430)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = AXIsProcessTrusted()
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func updateLoginItem(_ enable: Bool) {
        do {
            if enable {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            launchAtLogin = SMAppService.mainApp.status == .enabled
        }
    }

    private func openAccessibilityPane() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

extension Notification.Name {
    static let iCopyLimitChanged = Notification.Name("com.pratham.iCopy.limitChanged")
    static let iCopyTestSetQuery = Notification.Name("com.pratham.iCopy.test.setQuery")
    static let iCopyTestMoveSelection = Notification.Name("com.pratham.iCopy.test.moveSelection")
}
