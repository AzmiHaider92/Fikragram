import Foundation
import Security

enum KeyStore {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "Fikragram.YouTube", kSecAttrAccount as String: "api-key"]
    }
    static func read() -> String {
        var lookup = query
        lookup[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }
    static func save(_ value: String) throws {
        let data = Data(value.utf8)
        let result = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if result == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw KeyError.failed }
        } else if result != errSecSuccess { throw KeyError.failed }
    }
    static func remove() { SecItemDelete(query as CFDictionary) }
    private enum KeyError: LocalizedError {
        case failed
        var errorDescription: String? { "The API key couldn’t be saved securely on this device." }
    }
}
