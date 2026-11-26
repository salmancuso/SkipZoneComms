//
//  Keychain.swift
//  SkipZone Comms: store user-entered passwords in the iOS Keychain (feature D7b).
//  Created 2026-11-25 by Claude for Sal Mancuso (W6SAL).
//
//  Project rule: credentials the user types into the app (like the HamQTH password) live in
//  the Keychain, never in UserDefaults, files or code. Free functions over Apple's Security
//  framework. Python analogy: the `keyring` package (keyring.set_password / get_password).
//

import Foundation
import Security

let keychainService = "com.salvatorepuccimancuso.SkipZoneComms"

/// Save (or replace) a password for an account name, e.g. ("hamqth", "secret").
@discardableResult
func keychainSavePassword(_ password: String, account: String) -> Bool {
    keychainDeletePassword(account: account)
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: account,
        kSecValueData as String: Data(password.utf8),
        kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
    ]
    return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
}

/// The saved password, or nil if there isn't one.
func keychainReadPassword(account: String) -> String? {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: account,
        kSecReturnData as String: true,
        kSecMatchLimit as String: kSecMatchLimitOne,
    ]
    var item: CFTypeRef?
    guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
          let data = item as? Data else { return nil }
    return String(data: data, encoding: .utf8)
}

@discardableResult
func keychainDeletePassword(account: String) -> Bool {
    let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: keychainService,
        kSecAttrAccount as String: account,
    ]
    let status = SecItemDelete(query as CFDictionary)
    return status == errSecSuccess || status == errSecItemNotFound
}
