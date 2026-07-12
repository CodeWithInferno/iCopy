//
//  ClipboardHistoryViewModel.swift
//  iCopy
//
//  Created by Pratham Patel on 2/4/26.
//

import Foundation
import SwiftUI
import Combine

@MainActor
class ClipboardHistoryViewModel: ObservableObject {
    @Published var selectedItem: ClipboardItem?
    
    private var filteredHistory: [ClipboardItem] = []
    
    func updateFilteredHistory(_ items: [ClipboardItem]) {
        self.filteredHistory = items
        if selectedItem == nil || !items.contains(where: { $0.id == selectedItem?.id }) {
            selectedItem = items.first
        }
    }
    
    func selectNext() {
        guard let current = selectedItem,
              let index = filteredHistory.firstIndex(where: { $0.id == current.id }),
              index < filteredHistory.count - 1 else {
            selectedItem = filteredHistory.first
            return
        }
        selectedItem = filteredHistory[index + 1]
        print("✅ Selected item: \(selectedItem?.content.prefix(30) ?? "nil")")
    }
    
    func selectPrevious() {
        guard let current = selectedItem,
              let index = filteredHistory.firstIndex(where: { $0.id == current.id }),
              index > 0 else {
            selectedItem = filteredHistory.last
            return
        }
        selectedItem = filteredHistory[index - 1]
        print("✅ Selected item: \(selectedItem?.content.prefix(30) ?? "nil")")
    }
}
