//
//  iCopyApp.swift
//  iCopy
//

import SwiftUI

@main
struct iCopyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(store: appDelegate.store)
        }
    }
}
