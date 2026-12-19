import Foundation

/// Just enough ASN.1 DER to read an X.509 certificate and write a CMS signature.
enum DER {
    // MARK: Writing

    static func length(_ n: Int) -> [UInt8] {
        if n < 0x80 { return [UInt8(n)] }
        var bytes: [UInt8] = []
        var v = n
        while v > 0 { bytes.insert(UInt8(v & 0xFF), at: 0); v >>= 8 }
        return [0x80 | UInt8(bytes.count)] + bytes
    }

    static func tlv(_ tag: UInt8, _ content: [UInt8]) -> [UInt8] {
        [tag] + length(content.count) + content
    }

    static func sequence(_ parts: [[UInt8]]) -> [UInt8] { tlv(0x30, parts.flatMap { $0 }) }

    /// DER requires the members of a SET OF to be sorted by their encodings.
    static func set(_ parts: [[UInt8]]) -> [UInt8] { tlv(0x31, sorted(parts).flatMap { $0 }) }

    static func sorted(_ parts: [[UInt8]]) -> [[UInt8]] {
        parts.sorted { a, b in
            for (x, y) in zip(a, b) where x != y { return x < y }
            return a.count < b.count
        }
    }

    static func integer(_ value: Int) -> [UInt8] {
        var bytes: [UInt8] = []
        var v = value
        repeat { bytes.insert(UInt8(v & 0xFF), at: 0); v >>= 8 } while v > 0
        if bytes[0] & 0x80 != 0 { bytes.insert(0, at: 0) }
        return tlv(0x02, bytes)
    }

    static let null: [UInt8] = [0x05, 0x00]

    static func octetString(_ bytes: [UInt8]) -> [UInt8] { tlv(0x04, bytes) }

    static func oid(_ dotted: String) -> [UInt8] {
        let parts = dotted.split(separator: ".").compactMap { UInt64($0) }
        precondition(parts.count >= 2, "bad OID \(dotted)")
        var out: [UInt8] = [UInt8(parts[0] * 40 + parts[1])]
        for var p in parts.dropFirst(2) {
            var chunk: [UInt8] = [UInt8(p & 0x7F)]
            p >>= 7
            while p > 0 { chunk.insert(UInt8(p & 0x7F) | 0x80, at: 0); p >>= 7 }
            out += chunk
        }
        return tlv(0x06, out)
    }

    static func utcTime(_ date: Date) -> [UInt8] {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyMMddHHmmss'Z'"
        return tlv(0x17, Array(f.string(from: date).utf8))
    }

    /// Constructed, context-specific tag [n].
    static func context(_ n: UInt8, _ content: [UInt8]) -> [UInt8] { tlv(0xA0 | n, content) }

    // MARK: Reading

    struct Node {
        let tag: UInt8
        /// The whole element, header included.
        let raw: ArraySlice<UInt8>
        /// The value bytes only.
        let content: ArraySlice<UInt8>

        var isConstructed: Bool { tag & 0x20 != 0 }

        func children() throws -> [Node] {
            var out: [Node] = []
            var i = content.startIndex
            while i < content.endIndex {
                let (node, next) = try DER.parse(content, at: i)
                out.append(node)
                i = next
            }
            return out
        }
    }

    enum ParseError: Error { case truncated, unsupported }

    static func parse(_ bytes: ArraySlice<UInt8>, at start: Int) throws -> (Node, Int) {
        var i = start
        guard i < bytes.endIndex else { throw ParseError.truncated }
        let tag = bytes[i]; i += 1
        if tag & 0x1F == 0x1F { throw ParseError.unsupported }
        guard i < bytes.endIndex else { throw ParseError.truncated }
        var len = Int(bytes[i]); i += 1
        if len & 0x80 != 0 {
            let n = len & 0x7F
            guard n > 0, n <= 4, i + n <= bytes.endIndex else { throw ParseError.unsupported }
            len = 0
            for _ in 0..<n { len = (len << 8) | Int(bytes[i]); i += 1 }
        }
        guard i + len <= bytes.endIndex else { throw ParseError.truncated }
        let node = Node(tag: tag, raw: bytes[start..<(i + len)], content: bytes[i..<(i + len)])
        return (node, i + len)
    }

    static func parse(_ bytes: [UInt8]) throws -> Node {
        try parse(bytes[...], at: 0).0
    }

    static func oidString(_ content: ArraySlice<UInt8>) -> String {
        guard let first = content.first else { return "" }
        var parts: [UInt64] = [UInt64(first / 40), UInt64(first % 40)]
        var v: UInt64 = 0
        for b in content.dropFirst() {
            v = (v << 7) | UInt64(b & 0x7F)
            if b & 0x80 == 0 { parts.append(v); v = 0 }
        }
        return parts.map(String.init).joined(separator: ".")
    }
}
