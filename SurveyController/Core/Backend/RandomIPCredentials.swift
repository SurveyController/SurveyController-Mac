import Foundation
import Security

protocol RandomIPCredentials: Sendable {
    func read(_ account: String) throws -> String?
    func write(_ token: String, for account: String) throws
    func remove(_ account: String) throws
}

struct RandomIPKeychain: RandomIPCredentials {
    private func query(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "SurveyController.RandomIP",
            kSecAttrAccount as String: account
        ]
    }

    func read(_ account: String) throws -> String? {
        var request = query(account)
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let token = String(data: data, encoding: .utf8), !token.isEmpty else {
            throw RandomIPAuthError.credentialStorage
        }
        return token
    }

    func write(_ token: String, for account: String) throws {
        var item = query(account)
        item[kSecValueData as String] = Data(token.utf8)
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else {
            throw RandomIPAuthError.credentialStorage
        }
    }

    func remove(_ account: String) throws {
        let status = SecItemDelete(query(account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw RandomIPAuthError.credentialStorage
        }
    }
}
