//
//  iCopyApp.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import SwiftUI

@main
struct iCopyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // We use Settings instead of WindowGroup to avoid showing a window by default
        Settings {
            EmptyView()
        }
    }
}

