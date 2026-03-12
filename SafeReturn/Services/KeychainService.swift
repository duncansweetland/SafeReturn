// KeychainService.swift
// SR-8 — Data & Security (SR-50)
//
// All third-party API credentials stored with kSecAttrAccessibleAfterFirstUnlock.
// Never store credentials in UserDefaults, Info.plist, or source code.

import Security
import Foundation

final class KeychainService {

    static let shared = KeychainService()

    enum Key: String {
        case twilioAccountSID   = "com.safeturn.twilio.accountSID"
        case twilioAuthToken    = "com.safeturn.twilio.authToken"
        case twilioFromNumber   = "com.safeturn.twilio.fromNumber"
        case googleMapsAPIKey   = "com.safeturn.googlemaps.apikey"
        case adminPIN           = "com.safeturn.admin.pin"
    }

    // MARK: - Store

    @discardableResult
    func store(value: String, key: Key) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }
        let query: [CFString: Any] = [
            kSecClass:                kSecClassGenericPassword,
            kSecAttrAccount:          key.rawValue,
            kSecValueData:            data,
            kSecAttrAccessible:       kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemDelete(query as CFDictionary)
        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    // MARK: - Retrieve

    func retrieve(key: Key) -> String? {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: key.rawValue,
            kSecReturnData:  true,
            kSecMatchLimit:  kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8)
        else { return nil }
        return string
    }

    // MARK: - Delete

    @discardableResult
    func delete(key: Key) -> Bool {
        let query: [CFString: Any] = [
            kSecClass:       kSecClassGenericPassword,
            kSecAttrAccount: key.rawValue
        ]
        return SecItemDelete(query as CFDictionary) == errSecSuccess
    }

    // MARK: - Delete All (GDPR data erasure — SR-48)

    func deleteAll() {
        Key.allCases.forEach { delete(key: $0) }
    }
}

extension KeychainService.Key: CaseIterable {}
