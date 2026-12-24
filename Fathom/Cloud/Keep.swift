import Foundation
import Security

/// Keeps the sign-in in the Keychain, with a copy in the app's own folder. LiveContainer can hand an app a
/// different Keychain depending on how it was opened (from its list, or from a link), and without the copy a link
/// from the widget would open a signed-out app.
enum Keep {
    private static let service = "com.jm2kool.fathom"
    private static var file: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("keep.json")
    }

    static func read(_ key: String) -> Data? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key,
                                kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        if SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data {
            // The copy is newer whenever the two differ: it's written last, every time.
            return copies()[key] ?? d
        }
        return copies()[key]
    }

    static func write(_ key: String, _ value: Data?) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key]
        SecItemDelete(q as CFDictionary)
        if let value {
            var add = q
            add[kSecValueData as String] = value
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(add as CFDictionary, nil)
        }
        var all = copies()
        all[key] = value
        guard let file, let data = try? JSONEncoder().encode(all) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    private static func copies() -> [String: Data] {
        guard let file, let d = try? Data(contentsOf: file) else { return [:] }
        return (try? JSONDecoder().decode([String: Data].self, from: d)) ?? [:]
    }
}
