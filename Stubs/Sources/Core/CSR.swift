import Foundation
import Security

/// Makes the private key and Certificate Signing Request that Apple's developer site asks for
/// when you create a Pass Type ID certificate, so no Mac or Keychain Access is needed.
enum CSR {
    static func makeKey() throws -> SecKey {
        let attrs: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeRSA, kSecAttrKeySizeInBits as String: 2048]
        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateRandomKey(attrs as CFDictionary, &error) else {
            throw SigningError.signFailed(error?.takeRetainedValue().localizedDescription ?? "couldn't make a key")
        }
        return key
    }

    static func keyData(_ key: SecKey) -> Data? {
        SecKeyCopyExternalRepresentation(key, nil) as Data?
    }

    static func key(from data: Data) -> SecKey? {
        let attrs: [String: Any] = [kSecAttrKeyType as String: kSecAttrKeyTypeRSA, kSecAttrKeyClass as String: kSecAttrKeyClassPrivate]
        return SecKeyCreateWithData(data as CFData, attrs as CFDictionary, nil)
    }

    /// A PKCS #10 request in PEM, ready to upload as a .certSigningRequest file.
    static func request(for key: SecKey, commonName: String, email: String) throws -> String {
        guard let pub = SecKeyCopyPublicKey(key), let pubData = SecKeyCopyExternalRepresentation(pub, nil) as Data? else {
            throw SigningError.unsupportedKey
        }
        func utf8(_ s: String) -> [UInt8] { DER.tlv(0x0C, Array(s.utf8)) }
        func ia5(_ s: String) -> [UInt8] { DER.tlv(0x16, Array(s.utf8)) }

        var rdns: [[UInt8]] = []
        if !email.isEmpty { rdns.append(DER.set([DER.sequence([DER.oid("1.2.840.113549.1.9.1"), ia5(email)])])) }
        rdns.append(DER.set([DER.sequence([DER.oid("2.5.4.3"), utf8(commonName)])]))
        rdns.append(DER.set([DER.sequence([DER.oid("2.5.4.6"), DER.tlv(0x13, Array("IN".utf8))])]))

        let spki = DER.sequence([
            DER.sequence([DER.oid("1.2.840.113549.1.1.1"), DER.null]),
            DER.tlv(0x03, [0x00] + [UInt8](pubData)),
        ])
        let info = DER.sequence([DER.integer(0), DER.sequence(rdns), spki, DER.context(0, [])])

        var error: Unmanaged<CFError>?
        guard let sig = SecKeyCreateSignature(key, .rsaSignatureMessagePKCS1v15SHA256, Data(info) as CFData, &error) as Data? else {
            throw SigningError.signFailed(error?.takeRetainedValue().localizedDescription ?? "unknown")
        }
        let csr = DER.sequence([
            info,
            DER.sequence([DER.oid("1.2.840.113549.1.1.11"), DER.null]),
            DER.tlv(0x03, [0x00] + [UInt8](sig)),
        ])
        let b64 = Data(csr).base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return "-----BEGIN CERTIFICATE REQUEST-----\n\(b64)\n-----END CERTIFICATE REQUEST-----\n"
    }

    /// True if the certificate was issued for this key.
    static func matches(certificate der: Data, key: SecKey) -> Bool {
        guard let cert = SecCertificateCreateWithData(nil, der as CFData),
              let certKey = SecCertificateCopyKey(cert),
              let a = SecKeyCopyExternalRepresentation(certKey, nil) as Data?,
              let pub = SecKeyCopyPublicKey(key),
              let b = SecKeyCopyExternalRepresentation(pub, nil) as Data? else { return false }
        return a == b
    }
}
