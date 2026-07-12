//
//  ContentView.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var clipboardManager: ClipboardManager
    @Environment(\.openWindow) private var openWindow
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.on.clipboard.fill")
                .imageScale(.large)
                .font(.system(size: 60))
                .foregroundStyle(.tint)
            
            Text("iCopy")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Text("Your clipboard history manager")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Divider()
                .padding(.vertical)
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                    Text("Clipboard monitoring is active")
                }
                
                HStack {
                    Image(systemName: "number")
                        .foregroundColor(.blue)
                    Text("\(clipboardManager.history.count) items in history")
                }
                
                HStack {
                    Image(systemName: "command")
                        .foregroundColor(.purple)
                    Text("Press ⌘⇧V to show history")
                }
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            .cornerRadius(10)
            
            Button {
                openWindow(id: "clipboard-history")
            } label: {
                Label("Show Clipboard History", systemImage: "clock.arrow.circlepath")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(40)
        .frame(minWidth: 400, minHeight: 400)
    }
}

#Preview {
    ContentView()
        .environmentObject(ClipboardManager())
}
