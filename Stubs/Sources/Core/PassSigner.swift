import Foundation
import Security
import CryptoKit

/// What we can read off an X.509 certificate.
struct CertificateInfo {
    let der: [UInt8]
    let subject: [String: String]   // short name -> value (CN, OU, O, UID, C)
    let issuerCommonName: String
    let issuerRaw: [UInt8]
    let serialRaw: [UInt8]
    let notAfter: Date?

    var commonName: String { subject["CN"] ?? "" }
    var isPassTypeCertificate: Bool { commonName.hasPrefix("Pass Type ID") }
    /// Pass Type ID certificates carry the pass type identifier as the UID.
    var passTypeIdentifier: String? {
        if let uid = subject["UID"], uid.hasPrefix("pass.") { return uid }
        if let r = commonName.range(of: "pass.") { return String(commonName[r.lowerBound...]) }
        return nil
    }
    var teamIdentifier: String? { subject["OU"] }

    init(der: [UInt8]) throws {
        self.der = der
        let cert = try DER.parse(der)
        let tbs = try cert.children()[0].children()
        var i = 0
        if tbs[0].tag == 0xA0 { i = 1 }               // explicit version
        serialRaw = Array(tbs[i].raw)
        let issuer = tbs[i + 2]
        issuerRaw = Array(issuer.raw)
        let validity = try tbs[i + 3].children()
        notAfter = CertificateInfo.date(validity.last)
        let subjectNode = tbs[i + 4]
        subject = try CertificateInfo.names(subjectNode)
        issuerCommonName = try CertificateInfo.names(issuer)["CN"] ?? ""
    }

    private static let shortNames: [String: String] = [
        "2.5.4.3": "CN", "2.5.4.10": "O", "2.5.4.11": "OU", "2.5.4.6": "C",
        "0.9.2342.19200300.100.1.1": "UID",
    ]

    private static func names(_ name: DER.Node) throws -> [String: String] {
        var out: [String: String] = [:]
        for rdn in try name.children() {
            for atv in try rdn.children() {
                let pair = try atv.children()
                guard pair.count == 2, pair[0].tag == 0x06 else { continue }
                let oid = DER.oidString(pair[0].content)
                if let key = shortNames[oid] {
                    out[key] = String(decoding: pair[1].content, as: UTF8.self)
                }
            }
        }
        return out
    }

    private static func date(_ node: DER.Node?) -> Date? {
        guard let node else { return nil }
        let s = String(decoding: node.content, as: UTF8.self)
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = node.tag == 0x17 ? "yyMMddHHmmss'Z'" : "yyyyMMddHHmmss'Z'"
        return f.date(from: s)
    }
}

enum SigningError: LocalizedError {
    case wrongPassword
    case badFile
    case noIdentity
    case notPassCertificate(String)
    case noIntermediate(String)
    case unsupportedKey
    case signFailed(String)

    var errorDescription: String? {
        switch self {
        case .wrongPassword: return "That password doesn't open this .p12 file."
        case .badFile: return "This isn't a .p12 file Stubs can read."
        case .noIdentity: return "The .p12 file has no certificate with a private key in it."
        case .notPassCertificate(let name):
            return "This is \"\(name)\", which signs apps, not passes. You need a Pass Type ID certificate (its name starts with \"Pass Type ID: pass.\")."
        case .noIntermediate(let name):
            return "Couldn't find Apple's intermediate certificate \"\(name)\". Import it in Settings (download it from apple.com/certificateauthority)."
        case .unsupportedKey: return "The certificate's key type isn't supported."
        case .signFailed(let why): return "Signing failed: \(why)"
        }
    }
}

/// A Pass Type ID identity, ready to sign pass manifests.
struct PassSigner {
    let certificate: CertificateInfo
    let intermediate: CertificateInfo
    let key: SecKey

    /// Opens a .p12 and finds the matching Apple intermediate.
    static func load(p12: Data, password: String, extraIntermediates: [Data] = []) throws -> PassSigner {
        var items: CFArray?
        let status = SecPKCS12Import(p12 as CFData, [kSecImportExportPassphrase as String: password] as CFDictionary, &items)
        switch status {
        case errSecSuccess: break
        case errSecAuthFailed, -25264 /* errSecPkcs12VerifyFailure */: throw SigningError.wrongPassword
        default: throw SigningError.badFile
        }
        guard let list = items as? [[String: Any]], let first = list.first,
              let identityRef = first[kSecImportItemIdentity as String] else { throw SigningError.noIdentity }
        let identity = identityRef as! SecIdentity

        var certRef: SecCertificate?
        var keyRef: SecKey?
        guard SecIdentityCopyCertificate(identity, &certRef) == errSecSuccess, let certRef,
              SecIdentityCopyPrivateKey(identity, &keyRef) == errSecSuccess, let keyRef else { throw SigningError.noIdentity }

        var chain: [Data] = []
        if let list = first[kSecImportItemCertChain as String] as? [SecCertificate] {
            chain = list.map { SecCertificateCopyData($0) as Data }
        }
        return try make(certificate: SecCertificateCopyData(certRef) as Data, key: keyRef, extraIntermediates: chain + extraIntermediates)
    }

    /// Pairs a Pass Type ID certificate with its private key and Apple's intermediate.
    static func make(certificate der: Data, key: SecKey, extraIntermediates: [Data] = []) throws -> PassSigner {
        let cert = try CertificateInfo(der: [UInt8](der))
        guard cert.isPassTypeCertificate else { throw SigningError.notPassCertificate(cert.commonName) }

        // Candidates: certificates the person gave us, then ones bundled with the app.
        let candidates = extraIntermediates + PassSigner.bundledIntermediates()
        for data in candidates {
            guard let info = try? CertificateInfo(der: [UInt8](data)) else { continue }
            if info.subject["CN"] == cert.issuerCommonName && info.der != cert.der {
                // Several Apple CAs share a CN across generations; match the whole issuer name.
                if let subjectRaw = try? CertificateInfo.subjectRaw(info.der), subjectRaw == cert.issuerRaw {
                    return PassSigner(certificate: cert, intermediate: info, key: key)
                }
            }
        }
        throw SigningError.noIntermediate(cert.issuerCommonName)
    }

    static func bundledIntermediates() -> [Data] {
        let urls = (Bundle.main.urls(forResourcesWithExtension: "cer", subdirectory: nil) ?? [])
            + (Bundle.main.urls(forResourcesWithExtension: "cer", subdirectory: "Certificates") ?? [])
        return urls.compactMap { try? Data(contentsOf: $0) }
    }

    /// A detached CMS (PKCS #7) signature over `content`, the format Wallet expects for `signature`.
    func sign(_ content: Data, at date: Date = Date()) throws -> Data {
        let attrs = try keyAttributes()
        let digest = [UInt8](SHA256.hash(data: content))

        let sha256 = DER.sequence([DER.oid("2.16.840.1.101.3.4.2.1"), DER.null])
        let attributes: [[UInt8]] = [
            DER.sequence([DER.oid("1.2.840.113549.1.9.3"), DER.set([DER.oid("1.2.840.113549.1.7.1")])]), // contentType = data
            DER.sequence([DER.oid("1.2.840.113549.1.9.5"), DER.set([DER.utcTime(date)])]),               // signingTime
            DER.sequence([DER.oid("1.2.840.113549.1.9.4"), DER.set([DER.octetString(digest)])]),         // messageDigest
        ]
        // The signature covers the attributes encoded as a SET; inside SignerInfo they're [0] IMPLICIT.
        let signedSet = DER.set(attributes)
        let signedImplicit = DER.context(0, DER.sorted(attributes).flatMap { $0 })

        var error: Unmanaged<CFError>?
        guard let sig = SecKeyCreateSignature(key, attrs.algorithm, Data(signedSet) as CFData, &error) as Data? else {
            throw SigningError.signFailed(error?.takeRetainedValue().localizedDescription ?? "unknown")
        }

        let signerInfo = DER.sequence([
            DER.integer(1),
            DER.sequence([certificate.issuerRaw, certificate.serialRaw]),
            sha256,
            signedImplicit,
            attrs.signatureAlgorithm,
            DER.octetString([UInt8](sig)),
        ])
        let signedData = DER.sequence([
            DER.integer(1),
            DER.set([sha256]),
            DER.sequence([DER.oid("1.2.840.113549.1.7.1")]),
            DER.context(0, certificate.der + intermediate.der),
            DER.set([signerInfo]),
        ])
        let contentInfo = DER.sequence([DER.oid("1.2.840.113549.1.7.2"), DER.context(0, signedData)])
        return Data(contentInfo)
    }

    private func keyAttributes() throws -> (algorithm: SecKeyAlgorithm, signatureAlgorithm: [UInt8]) {
        let info = SecKeyCopyAttributes(key) as? [String: Any] ?? [:]
        let type = info[kSecAttrKeyType as String] as? String
        if type == (kSecAttrKeyTypeRSA as String) {
            return (.rsaSignatureMessagePKCS1v15SHA256, DER.sequence([DER.oid("1.2.840.113549.1.1.1"), DER.null]))
        }
        if type == (kSecAttrKeyTypeECSECPrimeRandom as String) {
            return (.ecdsaSignatureMessageX962SHA256, DER.sequence([DER.oid("1.2.840.10045.4.3.2")]))
        }
        throw SigningError.unsupportedKey
    }
}

extension CertificateInfo {
    static func subjectRaw(_ der: [UInt8]) throws -> [UInt8] {
        let tbs = try DER.parse(der).children()[0].children()
        let i = tbs[0].tag == 0xA0 ? 1 : 0
        return Array(tbs[i + 4].raw)
    }
}
