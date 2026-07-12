//
//  SettingsView.swift
//  iCopy
//

import ServiceManagement
import SwiftUI

struct SettingsView: View {
    weak var store: ClipboardStore?

    @AppStorage(SettingsKeys.hotkeyEnabled) private var hotkeyEnabled = true
    @AppStorage(SettingsKeys.maxItems) private var maxItems = 200
    @AppStorage(SettingsKeys.autoPaste) private var autoPaste = true
    @AppStorage(SettingsKeys.defaultPasteFormat) private var defaultPasteFormat = "plain"
    @AppStorage(SettingsKeys.secretDetection) private var secretDetection = "normal"
    @AppStorage(SettingsKeys.secretRetention) private var secretRetention = 300.0
    @AppStorage(SettingsKeys.paranoidNoSecrets) private var paranoidNoSecrets = false

    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var axTrusted = AXIsProcessTrusted()
    @State private var perAppPrefs: [String: String] = [:]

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

                Picker(selection: $defaultPasteFormat) {
                    Text("Plain text").tag("plain")
                    Text("Keep formatting").tag("rich")
                } label: {
                    Text("When iCopy can't tell")
                    Text("⏎ decides per destination; ⌘⏎ forces plain, ⌥⏎ keeps formatting.")
                }

                if !perAppPrefs.isEmpty {
                    ForEach(perAppPrefs.sorted(by: { $0.key < $1.key }), id: \.key) { bundleID, format in
                        LabeledContent {
                            HStack(spacing: 8) {
                                Text(format == "plain" ? "Always plain" : "Always rich")
                                    .foregroundStyle(.secondary)
                                Button {
                                    PasteEngine.setPerAppPreference(nil, for: bundleID)
                                    reloadPerAppPrefs()
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(.secondary)
                            }
                        } label: {
                            Text(appName(for: bundleID))
                        }
                    }
                }
            }

            Section("Secrets") {
                if let store, !store.keychain.isVaultAvailable {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Secret vault unavailable in this build")
                            Text("Secrets are skipped, never stored unprotected. A signed build with the Keychain Sharing capability enables the Touch ID vault.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }

                Picker(selection: $secretDetection) {
                    Text("Off").tag("off")
                    Text("Normal").tag("normal")
                    Text("Aggressive").tag("aggressive")
                } label: {
                    Text("Detection")
                    Text("Concealed copies and password-manager apps are always vaulted. Normal adds API keys, tokens, and card numbers; Aggressive adds any high-entropy string.")
                }

                Picker(selection: $secretRetention) {
                    Text("30 seconds").tag(30.0)
                    Text("5 minutes").tag(300.0)
                    Text("1 hour").tag(3600.0)
                } label: {
                    Text("Keep secrets for")
                    Text("Vaulted in the Keychain behind Touch ID, then deleted.")
                }

                Toggle(isOn: $paranoidNoSecrets) {
                    Text("Never store secrets")
                    Text("Skip anything secret-looking entirely instead of vaulting it.")
                }
            }

            Section("Privacy") {
                Label {
                    Text("Everything stays on this Mac. Secret bodies live only in the Keychain — never in the history file, search, or UI.")
                } icon: {
                    Image(systemName: "lock.shield")
                }
                .font(.callout)
                .foregroundStyle(.secondary)

                if let store, !store.outcomes.isEmpty {
                    DisclosureGroup("Recent capture decisions") {
                        ForEach(store.outcomes.prefix(12)) { record in
                            LabeledContent {
                                Text(record.detail)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            } label: {
                                Text(record.outcome.rawValue.replacingOccurrences(of: "_", with: " "))
                            }
                            .font(.caption)
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear { reloadPerAppPrefs() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            axTrusted = AXIsProcessTrusted()
            launchAtLogin = SMAppService.mainApp.status == .enabled
            reloadPerAppPrefs()
        }
    }

    private func reloadPerAppPrefs() {
        perAppPrefs = (UserDefaults.standard.dictionary(forKey: SettingsKeys.perAppPasteFormat) as? [String: String]) ?? [:]
    }

    private func appName(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path)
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
    static let iCopyVaultUnavailable = Notification.Name("com.pratham.iCopy.vaultUnavailable")
    static let iCopyTestSetQuery = Notification.Name("com.pratham.iCopy.test.setQuery")
    static let iCopyTestMoveSelection = Notification.Name("com.pratham.iCopy.test.moveSelection")
}
