import Foundation
import Security
import Observation

/// Keeps the signing identity in the Keychain (this device only). Two ways in:
/// 1. a Pass Type ID .p12 + password, or
/// 2. a key + request made here, then the .cer Apple gives back for that request.
@MainActor
@Observable
final class Vault {
    private(set) var signer: PassSigner?
    private(set) var problem: String?
    private(set) var hasPendingRequest = false

    private let service = "com.jm2kool.stubs.signing"

    init() { reload() }

    var isReady: Bool { signer != nil }

    func reload() {
        hasPendingRequest = read("csrKey") != nil && read("cert") == nil
        do {
            if let p12 = read("p12") {
                let password = read("password").map { String(decoding: $0, as: UTF8.self) } ?? ""
                signer = try PassSigner.load(p12: p12, password: password, extraIntermediates: intermediates())
            } else if let cert = read("cert"), let keyData = read("csrKey"), let key = CSR.key(from: keyData) {
                signer = try PassSigner.make(certificate: cert, key: key, extraIntermediates: intermediates())
            } else {
                signer = nil
            }
            problem = nil
        } catch {
            signer = nil
            problem = error.localizedDescription
        }
    }

    /// Checks the file first, and only saves it if it can sign passes.
    func install(p12: Data, password: String) throws {
        let s = try PassSigner.load(p12: p12, password: password, extraIntermediates: intermediates())
        delete("cert")
        write("p12", p12)
        write("password", Data(password.utf8))
        signer = s
        problem = nil
    }

    /// Makes a new key and returns a .certSigningRequest file to upload to Apple.
    func makeRequest(email: String) throws -> URL {
        let key = try CSR.makeKey()
        let pem = try CSR.request(for: key, commonName: "Stubs Pass Signing", email: email)
        guard let keyData = CSR.keyData(key) else { throw SigningError.unsupportedKey }
        write("csrKey", keyData)
        delete("cert")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Stubs.certSigningRequest")
        try pem.write(to: url, atomically: true, encoding: .utf8)
        hasPendingRequest = signer == nil
        return url
    }

    /// Takes the pass.cer Apple issued for the request made above.
    func installCertificate(_ data: Data) throws {
        let der = try Vault.derFromCertificateFile(data)
        guard let keyData = read("csrKey"), let key = CSR.key(from: keyData) else {
            throw SigningError.signFailed("Make the request in Stubs first, then upload it to Apple to get this certificate.")
        }
        guard CSR.matches(certificate: der, key: key) else {
            throw SigningError.signFailed("This certificate wasn't made from the request created in Stubs. Upload Stubs.certSigningRequest to Apple and use the certificate it gives you.")
        }
        let s = try PassSigner.make(certificate: der, key: key, extraIntermediates: intermediates())
        delete("p12"); delete("password")
        write("cert", der)
        signer = s
        problem = nil
        hasPendingRequest = false
    }

    func addIntermediate(_ data: Data) throws {
        let der = try Vault.derFromCertificateFile(data)
        _ = try CertificateInfo(der: [UInt8](der))
        var list = intermediates()
        list.append(der)
        write("intermediates", try JSONEncoder().encode(list))
        reload()
    }

    func remove() {
        for key in ["p12", "password", "cert", "csrKey"] { delete(key) }
        signer = nil
        problem = nil
        hasPendingRequest = false
    }

    static func derFromCertificateFile(_ data: Data) throws -> Data {
        if let text = String(data: data, encoding: .utf8), text.contains("BEGIN CERTIFICATE") {
            let body = text.components(separatedBy: .newlines).filter { !$0.hasPrefix("-----") }.joined()
            guard let decoded = Data(base64Encoded: body) else { throw SigningError.badFile }
            return decoded
        }
        return data
    }

    private func intermediates() -> [Data] {
        guard let data = read("intermediates") else { return [] }
        return (try? JSONDecoder().decode([Data].self, from: data)) ?? []
    }

    // MARK: Keychain

    private func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key]
    }

    private func read(_ key: String) -> Data? {
        var q = query(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        if SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data { return data }
        return try? Data(contentsOf: fallbackURL(key))
    }

    private func write(_ key: String, _ data: Data) {
        delete(key)
        var q = query(key)
        q[kSecValueData as String] = data
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        if SecItemAdd(q as CFDictionary, nil) != errSecSuccess {
            // Some sideloading setups have no usable keychain; keep a file protected by the device passcode instead.
            try? data.write(to: fallbackURL(key), options: [.atomic, .completeFileProtection])
        }
    }

    private func delete(_ key: String) {
        SecItemDelete(query(key) as CFDictionary)
        try? FileManager.default.removeItem(at: fallbackURL(key))
    }

    private func fallbackURL(_ key: String) -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Signing", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(key)
    }
}
