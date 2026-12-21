import Foundation
import Security

/// The sign-in, the Supabase address and the Shortcut keys live in the iPhone Keychain, with a copy in a file
/// inside the app's own folder.
///
/// Why the copy: inside LiveContainer the Keychain an app sees can depend on how it was opened. Opened from
/// LiveContainer's list it may get one Keychain, opened from a launch URL (the widget's buttons) another, and
/// then the app looks brand new. The app's folder stays the same either way, so reads fall back to the file,
/// and anything found in one place is copied to the other.
enum Keychain {
    private static let service = "com.jm2kool.pocketmoney"

    static func get(_ key: String) -> String? {
        if let v = keychainGet(key) {
            if Vault.get(key) != v { Vault.set(key, v) }
            return v
        }
        if let v = Vault.get(key) {
            keychainSet(key, v)
            return v
        }
        return nil
    }

    static func set(_ key: String, _ value: String?) {
        keychainSet(key, value)
        Vault.set(key, value)
    }

    private static func keychainGet(_ key: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: key, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    private static func keychainSet(_ key: String, _ value: String?) {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key]
        SecItemDelete(base as CFDictionary)
        guard let value, !value.isEmpty else { return }
        var add = base
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
}

/// A small JSON file in Application Support, protected until the phone is first unlocked (like the Keychain items).
enum Vault {
    private static let lock = NSLock()
    private static var url: URL? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("PocketMoney", isDirectory: true) else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true,
                                                 attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        return dir.appendingPathComponent("vault.json")
    }
    private static func read() -> [String: String] {
        guard let url, let d = try? Data(contentsOf: url), let m = try? JSONDecoder().decode([String: String].self, from: d) else { return [:] }
        return m
    }
    static func get(_ key: String) -> String? {
        lock.lock(); defer { lock.unlock() }
        return read()[key]
    }
    static func set(_ key: String, _ value: String?) {
        lock.lock(); defer { lock.unlock() }
        guard let url else { return }
        var m = read()
        if let value, !value.isEmpty { m[key] = value } else { m.removeValue(forKey: key) }
        if let d = try? JSONEncoder().encode(m) {
            try? d.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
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
