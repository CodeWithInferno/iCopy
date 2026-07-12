//
//  PasteQueue.swift
//  iCopy
//

import Combine
import Foundation

/// Explicit FIFO queue (§5.5 Mode A): you choose what goes in with ⌘⇧C, and
/// ⌘⌥V pastes the next one — copy order is paste order. ⌘V is never hijacked.
@MainActor
final class PasteQueue: ObservableObject {
    @Published private(set) var ids: [UUID] = []
    @Published private(set) var position = 0

    var isActive: Bool { position < ids.count }
    var total: Int { ids.count }
    /// 1-based index of the clip ⌘⌥V will paste next.
    var nextNumber: Int { min(position + 1, ids.count) }

    func enqueue(_ id: UUID) {
        // A finished queue starts fresh rather than growing forever.
        if !isActive, position > 0 {
            ids.removeAll()
            position = 0
        }
        ids.append(id)
    }

    func peek() -> UUID? {
        isActive ? ids[position] : nil
    }

    func advance() {
        guard isActive else { return }
        position += 1
    }

    /// Drops an id that no longer exists in history (deleted or expired).
    func drop(_ id: UUID) {
        guard let index = ids.firstIndex(of: id) else { return }
        ids.remove(at: index)
        if index < position { position -= 1 }
    }

    func clear() {
        ids.removeAll()
        position = 0
    }
}
