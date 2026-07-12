//
//  PasteEngine.swift
//  iCopy
//

import Foundation

nonisolated enum PasteFormat: String {
    case plain, rich
}

nonisolated enum PasteForce {
    case none, plain, rich
}

/// Format is decided at paste time from destination + modifiers + per-app
/// memory (§3.5B) — never baked in at capture time.
nonisolated enum PasteEngine {
    static func choose(
        item: ClipboardItem,
        destBundleID: String?,
        force: PasteForce,
        defaults: UserDefaults = .standard
    ) -> PasteFormat {
        switch force {
        case .plain: return .plain
        case .rich: return item.hasRich ? .rich : .plain
        case .none: break
        }

        guard item.kind == .text, item.hasRich else { return .plain }

        if let dest = destBundleID {
            if let pref = perAppPreference(dest, defaults: defaults) {
                return pref
            }
            if AppSets.isCodeApp(dest) || AppSets.chat.contains(dest) {
                return .plain
            }
        }

        if item.singleLine || item.codeLike {
            return .plain
        }

        if let dest = destBundleID, AppSets.richDocs.contains(dest), item.structured {
            return .rich
        }

        return PasteFormat(rawValue: defaults.string(forKey: SettingsKeys.defaultPasteFormat) ?? "") ?? .plain
    }

    static func perAppPreference(_ bundleID: String, defaults: UserDefaults = .standard) -> PasteFormat? {
        guard let dict = defaults.dictionary(forKey: SettingsKeys.perAppPasteFormat) as? [String: String],
              let raw = dict[bundleID] else { return nil }
        return PasteFormat(rawValue: raw)
    }

    static func setPerAppPreference(_ format: PasteFormat?, for bundleID: String, defaults: UserDefaults = .standard) {
        var dict = (defaults.dictionary(forKey: SettingsKeys.perAppPasteFormat) as? [String: String]) ?? [:]
        dict[bundleID] = format?.rawValue
        defaults.set(dict, forKey: SettingsKeys.perAppPasteFormat)
    }

    /// Learning rule (§3.5D): the second consecutive same-direction force into an
    /// app locks that preference in. Returns true when it just learned, so the
    /// caller can announce it once.
    static func recordForce(_ format: PasteFormat, dest: String?, defaults: UserDefaults = .standard) -> Bool {
        guard let dest else { return false }
        guard perAppPreference(dest, defaults: defaults) != format else { return false }
        var counts = (defaults.dictionary(forKey: SettingsKeys.forceFormatCounts) as? [String: String]) ?? [:]
        let previous = counts[dest]
        if previous == format.rawValue {
            counts[dest] = nil
            defaults.set(counts, forKey: SettingsKeys.forceFormatCounts)
            setPerAppPreference(format, for: dest, defaults: defaults)
            return true
        }
        counts[dest] = format.rawValue
        defaults.set(counts, forKey: SettingsKeys.forceFormatCounts)
        return false
    }
}
