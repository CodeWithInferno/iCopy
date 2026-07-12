//
//  Capture.swift
//  iCopy
//

import Foundation

/// Every pasteboard change ends in exactly one of these — silence is forbidden (§4.5).
nonisolated enum CaptureOutcome: String, Codable {
    case stored
    case storedSecret = "stored_secret"
    case deduped
    case skippedTransient = "skipped_transient"
    case skippedOwnPaste = "skipped_own_paste"
    case skippedParanoid = "skipped_paranoid_secret"
    case skippedSize = "skipped_size"
    case partialTypes = "partial_types"
    case failedRace = "failed_race"
}

nonisolated struct OutcomeRecord: Codable, Identifiable {
    let id: UUID
    let at: Date
    let outcome: CaptureOutcome
    let detail: String

    init(outcome: CaptureOutcome, detail: String) {
        self.id = UUID()
        self.at = .now
        self.outcome = outcome
        self.detail = detail
    }
}

// MARK: - Destination app knowledge (§3.5B)

nonisolated enum AppSets {
    static let code: Set<String> = [
        "com.apple.Terminal", "com.googlecode.iterm2", "dev.warp.Warp-Stable",
        "com.mitchellh.ghostty", "net.kovidgoyal.kitty", "org.alacritty",
        "com.microsoft.VSCode", "com.todesktop.230313mzl4w4u92", "dev.zed.Zed",
        "com.apple.dt.Xcode", "com.sublimetext.4", "com.cmuxterm.app",
    ]
    static let codePrefixes = ["com.jetbrains."]

    static let chat: Set<String> = [
        "com.tinyspeck.slackmacgap", "com.hnc.Discord", "com.apple.MobileSMS",
        "ru.keepcoder.Telegram", "org.telegram.desktop", "net.whatsapp.WhatsApp",
    ]

    static let richDocs: Set<String> = [
        "com.apple.iWork.Pages", "com.microsoft.Word", "com.apple.mail",
        "com.apple.Notes", "notion.id", "com.apple.TextEdit", "md.obsidian",
    ]

    static let browsers: Set<String> = [
        "com.apple.Safari", "com.google.Chrome", "org.mozilla.firefox",
        "com.microsoft.edgemac", "company.thebrowser.Browser", "com.brave.Browser",
        "com.vivaldi.Vivaldi", "com.operasoftware.Opera", "org.chromium.Chromium",
    ]

    static let passwordManagers: Set<String> = [
        "com.1password.1password", "com.1password.1password7", "com.agilebits.onepassword7",
        "com.bitwarden.desktop", "com.apple.keychainaccess", "com.apple.Passwords",
        "org.keepassxc.keepassxc", "me.proton.pass.electron", "com.lastpass.lastpassmacdesktop",
    ]

    static func isCodeApp(_ bundleID: String?) -> Bool {
        guard let bundleID else { return false }
        return code.contains(bundleID) || codePrefixes.contains { bundleID.hasPrefix($0) }
    }
}

// MARK: - Secret classification (§2.5A)

nonisolated enum SecretDetection: String {
    case off, normal, aggressive
}

nonisolated struct SecretClassification {
    let label: String
    /// Entropy-only browser matches get a short fixed TTL (soft secret).
    let isSoft: Bool
}

nonisolated enum SecretClassifier {
    /// Returns nil when the text does not look secret. Priority: token shapes,
    /// PEM, JWT, card numbers, Bearer headers; entropy only in aggressive mode
    /// or as a soft secret for browser sources.
    static func classify(text: String, sourceBundleID: String?, level: SecretDetection) -> SecretClassification? {
        guard level != .off else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.utf8.count <= 16_384 else { return nil }

        if trimmed.contains("-----BEGIN"), trimmed.contains("PRIVATE KEY-----") {
            return .init(label: "Private key", isSoft: false)
        }
        if let label = tokenShapeLabel(trimmed) {
            return .init(label: label, isSoft: false)
        }
        if isJWT(trimmed) {
            return .init(label: "JWT token", isSoft: false)
        }
        if isCardNumber(trimmed) {
            return .init(label: "Card number", isSoft: false)
        }
        if trimmed.hasPrefix("Bearer "), trimmed.count > 27, !trimmed.dropFirst(7).contains(" ") {
            return .init(label: "Bearer token", isSoft: false)
        }

        // High-entropy single-token heuristic: soft for browser copies (the
        // Bitwarden-extension gap), full secret only in aggressive mode.
        let fromBrowser = sourceBundleID.map { AppSets.browsers.contains($0) } ?? false
        if level == .aggressive || fromBrowser {
            if isHighEntropyToken(trimmed) {
                return .init(label: "Possible password", isSoft: fromBrowser && level != .aggressive)
            }
        }
        return nil
    }

    private static func tokenShapeLabel(_ s: String) -> String? {
        let shapes: [(String, String)] = [
            (#"^sk-[A-Za-z0-9_-]{16,}$"#, "API key"),
            (#"^(ghp|gho|ghu|ghs|ghr)_[A-Za-z0-9]{20,}$"#, "GitHub token"),
            (#"^github_pat_[A-Za-z0-9_]{20,}$"#, "GitHub token"),
            (#"^AKIA[0-9A-Z]{16}$"#, "AWS access key"),
            (#"^xox[baprs]-[A-Za-z0-9-]{10,}$"#, "Slack token"),
            (#"^AIza[0-9A-Za-z_-]{30,}$"#, "Google API key"),
        ]
        for (pattern, label) in shapes where s.range(of: pattern, options: .regularExpression) != nil {
            return label
        }
        return nil
    }

    private static func isJWT(_ s: String) -> Bool {
        s.range(of: #"^eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}$"#, options: .regularExpression) != nil
    }

    private static func isCardNumber(_ s: String) -> Bool {
        let digits = s.filter(\.isNumber)
        guard digits.count >= 13, digits.count <= 19,
              s.allSatisfy({ $0.isNumber || $0 == " " || $0 == "-" }) else { return false }
        var sum = 0
        for (index, char) in digits.reversed().enumerated() {
            var d = char.wholeNumberValue ?? 0
            if index % 2 == 1 {
                d *= 2
                if d > 9 { d -= 9 }
            }
            sum += d
        }
        return sum % 10 == 0
    }

    private static func isHighEntropyToken(_ s: String) -> Bool {
        guard s.count >= 16, s.count <= 128, !s.contains(where: \.isWhitespace) else { return false }
        let hasUpper = s.contains(where: \.isUppercase)
        let hasLower = s.contains(where: \.isLowercase)
        let hasDigit = s.contains(where: \.isNumber)
        let hasSymbol = s.contains { !$0.isLetter && !$0.isNumber }
        let classes = [hasUpper, hasLower, hasDigit, hasSymbol].filter { $0 }.count
        guard classes >= 3 else { return false }
        // Looks-like-a-word guard: URLs and paths are not passwords.
        if s.contains("://") || s.hasPrefix("/") || s.hasPrefix("~") { return false }
        return shannonEntropy(s) > 3.4
    }

    static func shannonEntropy(_ s: String) -> Double {
        var counts: [Character: Int] = [:]
        for c in s { counts[c, default: 0] += 1 }
        let n = Double(s.count)
        return counts.values.reduce(0) { acc, c in
            let p = Double(c) / n
            return acc - p * log2(p)
        }
    }
}

// MARK: - Content flags (§3.5A)

nonisolated enum ContentFlags {
    static func isSingleLine(_ s: String) -> Bool {
        !s.trimmingCharacters(in: .whitespacesAndNewlines).contains("\n")
    }

    static func looksLikeCode(_ s: String, sourceBundleID: String?) -> Bool {
        if AppSets.isCodeApp(sourceBundleID) { return true }
        let lines = s.split(separator: "\n", omittingEmptySubsequences: false)
        guard lines.count >= 2 else { return false }
        let indented = lines.filter { $0.hasPrefix("    ") || $0.hasPrefix("\t") }.count
        let symbolic = s.contains("{") || s.contains("};") || s.contains("=>") || s.contains("()")
        return symbolic && (indented * 100 / max(lines.count, 1) >= 25 || lines.count >= 4)
    }

    /// "Structure" means links / lists / headings / tables — not fonts (§3.5B).
    static func hasStructure(rtf: Data?, html: Data?) -> Bool {
        if let html, let s = String(data: html.prefix(200_000), encoding: .utf8) {
            let lower = s.lowercased()
            if lower.contains("<a "), lower.contains("href") { return true }
            if lower.contains("<li") || lower.contains("<table") { return true }
            if lower.contains("<h1") || lower.contains("<h2") || lower.contains("<h3") { return true }
        }
        if let rtf, let s = String(data: rtf.prefix(200_000), encoding: .ascii) {
            if s.contains("HYPERLINK") || s.contains("\\listtext") || s.contains("\\trowd") { return true }
        }
        return false
    }
}
