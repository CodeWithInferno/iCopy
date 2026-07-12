//
//  PasteboardWatcher.swift
//  iCopy
//

import AppKit

/// Polls `NSPasteboard.general.changeCount` — the only mechanism macOS offers to
/// observe the pasteboard. The comparison is a single integer read, so the timer
/// costs effectively nothing; leeway lets the system coalesce wakeups.
final class PasteboardWatcher {
    var onChange: ((NSPasteboard) -> Void)?

    private var timer: DispatchSourceTimer?
    private var lastChangeCount = NSPasteboard.general.changeCount

    var isRunning: Bool { timer != nil }

    func start(interval: TimeInterval = 0.3) {
        guard timer == nil else { return }
        lastChangeCount = NSPasteboard.general.changeCount
        let source = DispatchSource.makeTimerSource(queue: .main)
        source.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(150))
        source.setEventHandler { [weak self] in
            self?.tick()
        }
        source.resume()
        timer = source
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    /// Call after writing to the pasteboard ourselves so the write isn't re-captured.
    func syncChangeCount() {
        lastChangeCount = NSPasteboard.general.changeCount
    }

    private func tick() {
        let pasteboard = NSPasteboard.general
        let count = pasteboard.changeCount
        guard count != lastChangeCount else { return }
        lastChangeCount = count
        onChange?(pasteboard)
    }

    deinit {
        timer?.cancel()
    }
}
