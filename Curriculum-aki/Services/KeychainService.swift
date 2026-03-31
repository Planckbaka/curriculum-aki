import Foundation
import Security
import OSLog

// MARK: - Keychain Service

/// Thread-safe actor for storing and retrieving secrets in the iOS Keychain.
///
/// Stores API keys and configuration values using `kSecClassGenericPassword`.
actor KeychainService: Sendable {

    private let logger = Logger(subsystem: "linmeiq.Curriculum-aki", category: "Keychain")

    // MARK: - Keys

    /// Keychain entry keys used throughout the app.
    enum Key: String, Sendable {
        case apiKey = "com.curriculum-aki.api-key"
        case baseURL = "com.curriculum-aki.base-url"
        case selectedModel = "com.curriculum-aki.selected-model"
    }

    // MARK: - Read

    /// Retrieve a string value from the Keychain.
    func string(for key: Key) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }

        return string
    }

    // MARK: - Write

    /// Save a string value to the Keychain. Creates or updates the entry.
    func set(_ value: String, for key: Key) {
        guard let data = value.data(using: .utf8) else { return }

        // Try updating first
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue,
        ]

        let updateAttributes: [String: Any] = [
            kSecValueData as String: data,
        ]

        let status = SecItemUpdate(query as CFDictionary, updateAttributes as CFDictionary)

        if status == errSecItemNotFound {
            // Item doesn't exist — create it
            let createAttributes: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: key.rawValue,
                kSecValueData as String: data,
            ]

            let createStatus = SecItemAdd(createAttributes as CFDictionary, nil)
            if createStatus != errSecSuccess {
                logger.error("Keychain create failed for \(key.rawValue): \(createStatus)")
            }
        } else if status != errSecSuccess {
            logger.error("Keychain update failed for \(key.rawValue): \(status)")
        }
    }

    // MARK: - Delete

    /// Remove a value from the Keychain.
    func delete(for key: Key) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key.rawValue,
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            logger.error("Keychain delete failed for \(key.rawValue): \(status)")
        }
    }
}
