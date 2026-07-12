//
//  KeychainStore.swift
//  iCopy
//

import Foundation
import LocalAuthentication
import os.log
import Security

/// Secret payloads live here, never in the history index (§2.5B). Items carry a
/// `SecAccessControl` requiring user presence, so `SecItemCopyMatching` itself
/// triggers Touch ID / password — the auth is enforced by the keychain, not by
/// theater in our UI.
nonisolated final class KeychainStore: @unchecked Sendable {
    static let service = "com.pratham.iCopy.secrets"
    private static let saltAccount = "icopy.dedupe-salt"
    private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "iCopy", category: "keychain")

    /// A vaulted secret must be *hardware-gated by the keychain itself*: the ACL
    /// makes `SecItemCopyMatching` demand Touch ID / password. Storing the payload
    /// somewhere our own process can read freely and then showing a Touch ID sheet
    /// would be auth theater, so if the ACL can't be created (the entitlement is
    /// missing — see README "Secret vault"), we refuse to store secrets at all
    /// rather than pretend they're protected.
    private let probeLock = NSLock()
    private var probedAvailability: Bool?

    var isVaultAvailable: Bool {
        probeLock.lock()
        defer { probeLock.unlock() }
        if let probedAvailability { return probedAvailability }

        let account = "icopy.vault-probe"
        var available = false
        if let access = userPresenceAccess() {
            var query = baseQuery(account: account)
            query[kSecValueData as String] = Data("probe".utf8)
            query[kSecAttrAccessControl as String] = access
            SecItemDelete(baseQuery(account: account) as CFDictionary)
            let status = SecItemAdd(query as CFDictionary, nil)
            available = status == errSecSuccess
            if !available {
                log.error("secret vault unavailable: SecItemAdd status \(status)")
            }
            SecItemDelete(baseQuery(account: account) as CFDictionary)
        }
        probedAvailability = available
        return available
    }

    private func userPresenceAccess() -> SecAccessControl? {
        var error: Unmanaged<CFError>?
        return SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
            .userPresence,
            &error
        )
    }

    private func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecUseDataProtectionKeychain as String: true,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: account,
        ]
    }

    // MARK: - Secrets

    @discardableResult
    func store(_ payload: Data, account: String) -> Bool {
        guard let access = userPresenceAccess() else {
            log.error("SecAccessControl creation failed")
            return false
        }

        delete(account: account)
        var query = baseQuery(account: account)
        query[kSecValueData as String] = payload
        query[kSecAttrAccessControl as String] = access

        let status = SecItemAdd(query as CFDictionary, nil)
        if status != errSecSuccess {
            log.error("keychain store failed: \(status)")
            return false
        }
        return true
    }

    /// Blocks while the system runs biometry/password UI — call off the main thread.
    func read(account: String, reason: String) -> Data? {
        let context = LAContext()
        context.localizedReason = reason
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecUseAuthenticationContext as String] = context

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status != errSecSuccess {
            log.error("keychain read failed: \(status)")
        }
        return status == errSecSuccess ? result as? Data : nil
    }

    /// ACL probe: true only when the item exists and the keychain refuses to
    /// return it without user interaction. Used by the e2e checks to prove the
    /// payload is hardware-gated rather than merely hidden.
    func requiresUserPresence(account: String) -> Bool {
        let context = LAContext()
        context.interactionNotAllowed = true
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecUseAuthenticationContext as String] = context

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        return status == errSecInteractionNotAllowed
    }

    /// Reports the raw OSStatus of each keychain flavor so failures are diagnosable
    /// rather than guessed at.
    func selfTest() -> String {
        var accessError: Unmanaged<CFError>?
        let access = SecAccessControlCreateWithFlags(
            nil, kSecAttrAccessibleWhenUnlockedThisDeviceOnly, .userPresence, &accessError
        )

        func probe(_ label: String, dataProtection: Bool, useACL: Bool) -> String {
            let account = "icopy.selftest.\(UUID().uuidString)"
            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: Self.service,
                kSecAttrAccount as String: account,
                kSecValueData as String: Data("probe".utf8),
            ]
            if dataProtection { query[kSecUseDataProtectionKeychain as String] = true }
            if useACL, let access {
                query[kSecAttrAccessControl as String] = access
            } else {
                query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            }
            let status = SecItemAdd(query as CFDictionary, nil)
            var delQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: Self.service,
                kSecAttrAccount as String: account,
            ]
            if dataProtection { delQuery[kSecUseDataProtectionKeychain as String] = true }
            SecItemDelete(delQuery as CFDictionary)
            return "\(label)=\(status)"
        }

        return [
            probe("dpk+acl", dataProtection: true, useACL: true),
            probe("dpk-plain", dataProtection: true, useACL: false),
            probe("file+acl", dataProtection: false, useACL: true),
            probe("file-plain", dataProtection: false, useACL: false),
        ].joined(separator: " ")
    }

    func delete(account: String) {
        SecItemDelete(baseQuery(account: account) as CFDictionary)
    }

    // MARK: - Keyed dedupe hash

    /// Plain SHA-256 of a password would be crackable offline from the index, so
    /// secret hashes are salted with a random per-install key that itself lives
    /// in the keychain (no auth ACL — it protects nothing by itself).
    private let saltLock = NSLock()
    private var cachedSalt: Data?

    func keyedHash(_ payload: Data) -> String {
        sha256Hex(dedupeSalt() + payload)
    }

    /// The salt needs no ACL — it protects nothing on its own — so it uses the
    /// plain file keychain, which works without the vault entitlement.
    private func saltQuery() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.saltAccount,
        ]
    }

    private func dedupeSalt() -> Data {
        saltLock.lock()
        defer { saltLock.unlock() }
        if let cachedSalt { return cachedSalt }

        var query = saltQuery()
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let salt = result as? Data {
            cachedSalt = salt
            return salt
        }

        var salt = Data(count: 32)
        _ = salt.withUnsafeMutableBytes { SecRandomCopyBytes(kSecRandomDefault, 32, $0.baseAddress!) }
        var add = saltQuery()
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        add[kSecValueData as String] = salt
        let status = SecItemAdd(add as CFDictionary, nil)
        if status != errSecSuccess {
            log.error("dedupe salt store failed: \(status)")
        }
        cachedSalt = salt
        return salt
    }
}
