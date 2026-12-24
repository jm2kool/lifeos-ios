import Foundation

/// JSON for the sync function, and the rule for offline edits: only the columns you changed are sent, and until
/// they're sent they win over what the server says. Everything else takes the server's version.
enum SyncCodec {
    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        e.dateEncodingStrategy = .custom { d, enc in
            var c = enc.singleValueContainer()
            try c.encode(iso(d))
        }
        return e
    }()

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        d.dateDecodingStrategy = .custom { dec in
            let text = try dec.singleValueContainer().decode(String.self)
            guard let date = date(text) else { throw DecodingError.dataCorrupted(.init(codingPath: dec.codingPath, debugDescription: "Not a date: \(text)")) }
            return date
        }
        return d
    }()

    static func iso(_ d: Date) -> String { d.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)) }

    /// Postgres writes one to six fractional digits; Foundation wants none or three.
    static func date(_ text: String) -> Date? {
        var s = text.replacingOccurrences(of: " ", with: "T")
        var fraction = 0.0
        if let dot = s.firstIndex(of: ".") {
            let end = s[s.index(after: dot)...].firstIndex { !$0.isNumber } ?? s.endIndex
            fraction = Double("0" + s[dot..<end]) ?? 0
            s.removeSubrange(dot..<end)
        }
        if let t = s.firstIndex(of: "T"), !s[t...].contains("Z"), !s[t...].contains("+"), !s[t...].contains("-") { s += "Z" }
        if let sign = s.lastIndex(where: { $0 == "+" || $0 == "-" }), s.distance(from: sign, to: s.endIndex) == 3 { s += ":00" }
        return (try? Date(s, strategy: Date.ISO8601FormatStyle())).map { $0.addingTimeInterval(fraction) }
    }

    static func dictionary<T: Encodable>(_ row: T) throws -> [String: Any] {
        try JSONSerialization.jsonObject(with: encoder.encode(row)) as? [String: Any] ?? [:]
    }

    static func row<T: Decodable>(_ type: T.Type, from dict: [String: Any]) throws -> T {
        try decoder.decode(type, from: JSONSerialization.data(withJSONObject: dict))
    }

    /// Columns that differ between two versions of a row. A value that became empty is sent as null.
    static func changes<T: SyncRow>(from old: T?, to new: T) throws -> [String: Any] {
        let b = try dictionary(new)
        guard let old else { return b }
        let a = try dictionary(old)
        var out: [String: Any] = [:]
        for key in Set(a.keys).union(b.keys) where key != "id" {
            switch (a[key], b[key]) {
            case (_, nil): out[key] = NSNull()
            case (nil, let v?): out[key] = v
            case (let u?, let v?): if !same(u, v) { out[key] = v }
            }
        }
        return out
    }

    static func same(_ a: Any, _ b: Any) -> Bool {
        func text(_ v: Any) -> Data? { try? JSONSerialization.data(withJSONObject: [v], options: [.sortedKeys]) }
        return text(a) == text(b)
    }

    /// The server's row with your unsent changes laid over it.
    static func merged<T: SyncRow>(_ type: T.Type, server: [String: Any], pending: [String: Any]) throws -> T {
        var d = server
        for (k, v) in pending { d[k] = v }
        d = d.filter { !($0.value is NSNull) }
        return try row(type, from: d)
    }
}
