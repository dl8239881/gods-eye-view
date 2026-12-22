import CryptoKit
import Foundation
import Security

enum KeychainStore {
    static let service = "com.dylanlang.southerncross"

    static func set(_ data: Data, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        // Unsigned simulator builds can reject Keychain writes. Keep the PIN usable.
        if status == errSecSuccess {
            UserDefaults.standard.removeObject(forKey: fallbackKey(account))
        } else {
            UserDefaults.standard.set(data, forKey: fallbackKey(account))
        }
    }

    static func get(account: String) -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecSuccess, let data = item as? Data {
            return data
        }
        return UserDefaults.standard.data(forKey: fallbackKey(account))
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
        UserDefaults.standard.removeObject(forKey: fallbackKey(account))
    }

    private static func fallbackKey(_ account: String) -> String {
        "southerncross.keychain.fallback.\(account)"
    }

    static func setString(_ value: String, account: String) {
        set(Data(value.utf8), account: account)
    }

    static func string(account: String) -> String? {
        guard let data = get(account: account) else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

enum PINHasher {
    static func hash(pin: String, salt: Data) -> String {
        var payload = salt
        payload.append(Data(pin.utf8))
        return SHA256.hash(data: payload).compactMap { String(format: "%02x", $0) }.joined()
    }

    static func randomSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes)
    }
}
