import Foundation
import Security

/// The sign-in, the Supabase address and the Shortcut keys live in the iPhone Keychain.
enum Keychain {
    private static let service = "com.jm2kool.pocketmoney"
    static func get(_ key: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: key, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    static func set(_ key: String, _ value: String?) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key]
        SecItemDelete(base as CFDictionary)
        guard let value, !value.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
}

/// Where the database is. The build puts it in Info.plist; if it's missing, the app asks once and keeps it in the Keychain.
struct Backend: Equatable {
    var url: URL
    var key: String

    static func current() -> Backend? {
        let info = Bundle.main.infoDictionary ?? [:]
        let u = (info["PMSupabaseURL"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        let k = (info["PMSupabaseKey"] as? String)?.trimmingCharacters(in: .whitespaces) ?? ""
        if !u.isEmpty, !k.isEmpty, !u.hasPrefix("$("), let url = URL(string: u) { return Backend(url: url, key: k) }
        if let u = Keychain.get("backend.url"), let k = Keychain.get("backend.key"), let url = URL(string: u) { return Backend(url: url, key: k) }
        return nil
    }

    func save() {
        Keychain.set("backend.url", url.absoluteString)
        Keychain.set("backend.key", key)
    }
}
