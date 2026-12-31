import Foundation
import Compression

/// Opens the export.zip that the Health app makes (or the export.xml from inside it).
enum HealthExport {
    enum Problem: LocalizedError {
        case notAnExport, damaged, nothing(Int)
        var errorDescription: String? {
            switch self {
            case .notAnExport: "That isn't a Health export. Choose the export.zip that the Health app made."
            case .damaged: "That file stops partway through. Export it again from Health and let it finish saving."
            case .nothing(let y): "The export opened, but there's nothing from \(y) in it."
            }
        }
    }

    static func read(_ url: URL, year: Int, progress: @escaping (Double) -> Void) throws -> Recap {
        let f = try FileHandle(forReadingFrom: url)
        defer { try? f.close() }
        let size = Int(try f.seekToEnd())
        try f.seek(toOffset: 0)
        let head = try f.read(upToCount: 4) ?? Data()
        let xml = HealthXML(year: year)
        if head.starts(with: [0x50, 0x4B]) {
            let e = try entry(f, size: size)
            try f.seek(toOffset: UInt64(e.offset))
            try e.stored ? copy(f, length: e.packed, into: xml, progress: progress) : inflate(f, length: e.packed, into: xml, progress: progress)
        } else {
            guard head.first == 0x3C else { throw Problem.notAnExport }
            try f.seek(toOffset: 0)
            try copy(f, length: size, into: xml, progress: progress)
        }
        let r = xml.finish()
        if xml.records == 0 || r.isEmpty { throw Problem.nothing(year) }
        return r
    }

    private struct Entry { var offset: Int; var packed: Int; var full: Int; var stored: Bool }

    /// The biggest .xml in the zip. Its name changes with the phone's language, but nothing else in there is that big
    /// except export_cda.xml, which is a different format.
    private static func entry(_ f: FileHandle, size: Int) throws -> Entry {
        let tail = min(size, 66_000)
        try f.seek(toOffset: UInt64(size - tail))
        let end = [UInt8](try f.read(upToCount: tail) ?? Data())
        func n(_ b: [UInt8], _ i: Int, _ c: Int) -> Int {
            guard i >= 0, i + c <= b.count else { return 0 }
            return (0..<c).reduce(0) { $0 | Int(truncatingIfNeeded: UInt64(b[i + $1]) << UInt64(8 * $1)) }
        }
        guard end.count >= 22, let eocd = (0...(end.count - 22)).reversed().first(where: { n(end, $0, 4) == 0x06054B50 }) else { throw Problem.damaged }
        var dirSize = n(end, eocd + 12, 4), dirAt = n(end, eocd + 16, 4)
        if dirAt == 0xFFFF_FFFF || dirSize == 0xFFFF_FFFF, eocd >= 20, n(end, eocd - 20, 4) == 0x07064B50 {
            try f.seek(toOffset: UInt64(max(0, n(end, eocd - 12, 8))))
            let z = [UInt8](try f.read(upToCount: 56) ?? Data())
            dirSize = n(z, 40, 8); dirAt = n(z, 48, 8)
        }
        guard dirAt >= 0, dirSize > 0, dirSize < 64_000_000, dirAt + dirSize <= size else { throw Problem.damaged }
        try f.seek(toOffset: UInt64(dirAt))
        let d = [UInt8](try f.read(upToCount: dirSize) ?? Data())

        var best: Entry?, i = 0
        while i + 46 <= d.count, n(d, i, 4) == 0x02014B50 {
            let nameLen = n(d, i + 28, 2), extraLen = n(d, i + 30, 2), noteLen = n(d, i + 32, 2)
            guard i + 46 + nameLen + extraLen <= d.count else { break }
            let name = String(decoding: d[(i + 46)..<(i + 46 + nameLen)], as: UTF8.self).lowercased()
            var e = Entry(offset: n(d, i + 42, 4), packed: n(d, i + 20, 4), full: n(d, i + 24, 4), stored: n(d, i + 10, 2) == 0)
            var x = i + 46 + nameLen
            let xEnd = x + extraLen
            while x + 4 <= xEnd {
                let id = n(d, x, 2), len = n(d, x + 2, 2)
                if id == 1 {
                    var p = x + 4
                    if e.full == 0xFFFF_FFFF { e.full = n(d, p, 8); p += 8 }
                    if e.packed == 0xFFFF_FFFF { e.packed = n(d, p, 8); p += 8 }
                    if e.offset == 0xFFFF_FFFF { e.offset = n(d, p, 8) }
                }
                x += 4 + len
            }
            if name.hasSuffix(".xml"), !name.contains("cda"), e.full > best?.full ?? 0 { best = e }
            i += 46 + nameLen + extraLen + noteLen
        }
        guard var e = best else { throw Problem.notAnExport }
        guard e.offset >= 0, e.offset + 30 <= size else { throw Problem.damaged }
        try f.seek(toOffset: UInt64(e.offset))
        let local = [UInt8](try f.read(upToCount: 30) ?? Data())
        guard n(local, 0, 4) == 0x04034B50 else { throw Problem.damaged }
        e.offset += 30 + n(local, 26, 2) + n(local, 28, 2)
        guard e.packed >= 0, e.offset + e.packed <= size else { throw Problem.damaged }
        return e
    }

    private static let piece = 1 << 19

    private static func copy(_ f: FileHandle, length: Int, into xml: HealthXML, progress: (Double) -> Void) throws {
        var done = 0
        while done < length {
            try Task.checkCancellation()
            let n: Int = try autoreleasepool {
                guard let d = try f.read(upToCount: min(piece, length - done)), !d.isEmpty else { throw Problem.damaged }
                d.withUnsafeBytes { xml.feed($0.bindMemory(to: UInt8.self)) }
                return d.count
            }
            done += n
            progress(Double(done) / Double(length))
        }
    }

    private static func inflate(_ f: FileHandle, length: Int, into xml: HealthXML, progress: (Double) -> Void) throws {
        let out = UnsafeMutablePointer<UInt8>.allocate(capacity: piece)
        let s = UnsafeMutablePointer<compression_stream>.allocate(capacity: 1)
        defer { out.deallocate(); s.deallocate() }
        guard compression_stream_init(s, COMPRESSION_STREAM_DECODE, COMPRESSION_ZLIB) == COMPRESSION_STATUS_OK else { throw Problem.damaged }
        defer { compression_stream_destroy(s) }
        var done = 0, finished = false
        while !finished {
            try Task.checkCancellation()
            try autoreleasepool {
                let d = done < length ? (try f.read(upToCount: min(piece, length - done)) ?? Data()) : Data()
                if d.isEmpty, done < length { throw Problem.damaged }
                done += d.count
                let last = done >= length
                try d.withUnsafeBytes { raw in
                    // an empty Data has no address, and the decoder still wants one
                    s.pointee.src_ptr = raw.bindMemory(to: UInt8.self).baseAddress ?? UnsafePointer(out)
                    s.pointee.src_size = raw.count
                    while true {
                        s.pointee.dst_ptr = out
                        s.pointee.dst_size = piece
                        let status = compression_stream_process(s, last ? Int32(COMPRESSION_STREAM_FINALIZE.rawValue) : 0)
                        let made = piece - s.pointee.dst_size
                        if made > 0 { xml.feed(UnsafeBufferPointer(start: out, count: made)) }
                        if status == COMPRESSION_STATUS_END { finished = true; return }
                        if status != COMPRESSION_STATUS_OK { throw Problem.damaged }
                        if made < piece, s.pointee.src_size == 0 {
                            if last, made == 0 { throw Problem.damaged }
                            if !last { return }
                        }
                    }
                }
            }
            progress(min(1, Double(done) / Double(max(1, length))))
        }
    }
}
