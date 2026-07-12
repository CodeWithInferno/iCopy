//
//  ClipboardHistoryView.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import SwiftUI
import Combine

struct ClipboardHistoryView: View {
    @ObservedObject var clipboardManager: ClipboardManager
    @ObservedObject var viewModel: ClipboardHistoryViewModel
    @State private var searchText = ""
    var onItemSelected: ((ClipboardItem) -> Void)?
    var onClose: (() -> Void)?
    
    var filteredHistory: [ClipboardItem] {
        if searchText.isEmpty {
            return clipboardManager.history
        }
        return clipboardManager.history.filter { item in
            item.content.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Clipboard History")
                    .font(.headline)
                
                Spacer()
                
                Button {
                    clipboardManager.clearHistory()
                } label: {
                    Label("Clear All", systemImage: "trash")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.plain)
                .help("Clear all history")
                
                Button {
                    closeView()
                } label: {
                    Label("Close", systemImage: "xmark.circle.fill")
                        .labelStyle(.iconOnly)
                }
                .buttonStyle(.plain)
                .help("Cfasdfasdfsadflose (Esc)")
            }
            .padding()
            .background(Color(nsColor: .controlBackgroundColor))
            
            Divider()
            
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                TextField("Search clipboard...", text: $searchText)
                    .textFieldStyle(.plain)
                
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color(nsColor: .textBackgroundColor))
            .cornerRadius(6)
            .padding(.horizontal)
            .padding(.vertical, 8)
            
            Divider()
            
            // History list
            if filteredHistory.isEmpty {
                ContentUnavailableView {
                    Label("No Clipboard History", systemImage: "doc.on.clipboard")
                } description: {
                    Text(searchText.isEmpty ? "Copy some text to see it here" : "No matching items")
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 1) {
                        ForEach(filteredHistory) { item in
                            ClipboardItemRow(
                                item: item,
                                isSelected: viewModel.selectedItem?.id == item.id
                            )
                            .contentShape(Rectangle())
                            .onTapGesture {
                                onItemSelected?(item)
                            }
                            .onHover { hovering in
                                if hovering {
                                    viewModel.selectedItem = item
                                }
                            }
                        }
                    }
                }
            }
            
            Divider()
            
            // Footer hint
            HStack {
                Text("Click to copy • Space to preview • ⌘V to paste • Esc to close")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(8)
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: .controlBackgroundColor))
        }
        .frame(width: 450, height: 500)
        .background(Color(nsColor: .windowBackgroundColor))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        .onAppear {
            viewModel.updateFilteredHistory(filteredHistory)
        }
        .onChange(of: searchText) { _, _ in
            viewModel.updateFilteredHistory(filteredHistory)
        }
        .onChange(of: clipboardManager.history) { _, _ in
            viewModel.updateFilteredHistory(filteredHistory)
        }
    }
    
    private func closeView() {
        onClose?()
        NSApp.keyWindow?.close()
    }
}

struct ClipboardItemRow: View {
    let item: ClipboardItem
    let isSelected: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon or Image Preview
            if item.type == .image {
                Group {
                    if let image = item.image {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(width: 60, height: 60)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(isSelected ? Color.white.opacity(0.5) : Color.gray.opacity(0.3), lineWidth: 2)
                            )
                            .shadow(color: .black.opacity(0.2), radius: 2, x: 0, y: 1)
                    } else {
                        Image(systemName: "photo")
                            .font(.title2)
                            .foregroundColor(isSelected ? .white : .secondary)
                            .frame(width: 60, height: 60)
                            .background(Color.gray.opacity(0.2))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
            } else {
                Image(systemName: iconName)
                    .font(.title3)
                    .foregroundColor(isSelected ? .white : .accentColor)
                    .frame(width: 24, height: 24)
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(item.content)
                    .lineLimit(item.type == .image ? 1 : 3)
                    .font(.system(.body, design: .default))
                    .foregroundColor(isSelected ? .white : .primary)
                
                HStack(spacing: 4) {
                    Text(item.formattedDate)
                        .font(.caption)
                        .foregroundColor(isSelected ? .white.opacity(0.8) : .secondary)
                    
                    if item.type == .image {
                        Text("• Press Space to preview")
                            .font(.caption2)
                            .foregroundColor(isSelected ? .white.opacity(0.6) : .secondary.opacity(0.8))
                    }
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(isSelected ? Color.accentColor : Color.clear)
        .cornerRadius(8)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
    }
    
    private var iconName: String {
        switch item.type {
        case .text:
            if item.content.starts(with: "http://") || item.content.starts(with: "https://") {
                return "link"
            }
            return "doc.text"
        case .image:
            return "photo"
        case .url:
            return "link"
        }
    }
}

#Preview {
    ClipboardHistoryView(
        clipboardManager: ClipboardManager(),
        viewModel: ClipboardHistoryViewModel(),
        onItemSelected: nil,
        onClose: nil
    )
}
