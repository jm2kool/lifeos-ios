import Foundation

/// Writes an uncompressed ("stored") ZIP archive, which is all a .pkpass needs.
struct ZipWriter {
    private struct Entry { let name: [UInt8]; let crc: UInt32; let size: UInt32; let offset: UInt32 }
    private var data = Data()
    private var entries: [Entry] = []

    mutating func add(_ name: String, _ content: Data) {
        let nameBytes = Array(name.utf8)
        let crc = ZipWriter.crc32(content)
        let size = UInt32(content.count)
        entries.append(Entry(name: nameBytes, crc: crc, size: size, offset: UInt32(data.count)))
        append32(0x04034b50)
        append16(20); append16(0x0800); append16(0)        // version, flags (UTF-8 names), stored
        append16(0); append16(0x21)                         // time, date (1980-01-01)
        append32(crc); append32(size); append32(size)
        append16(UInt16(nameBytes.count)); append16(0)
        data.append(contentsOf: nameBytes)
        data.append(content)
    }

    mutating func finish() -> Data {
        let start = UInt32(data.count)
        for e in entries {
            append32(0x02014b50)
            append16(20); append16(20); append16(0x0800); append16(0)
            append16(0); append16(0x21)
            append32(e.crc); append32(e.size); append32(e.size)
            append16(UInt16(e.name.count)); append16(0); append16(0)
            append16(0); append16(0); append32(0)
            append32(e.offset)
            data.append(contentsOf: e.name)
        }
        let size = UInt32(data.count) - start
        append32(0x06054b50)
        append16(0); append16(0)
        append16(UInt16(entries.count)); append16(UInt16(entries.count))
        append32(size); append32(start)
        append16(0)
        return data
    }

    private mutating func append16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    private mutating func append32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }

    private static let table: [UInt32] = (0..<256).map { i -> UInt32 in
        var c = UInt32(i)
        for _ in 0..<8 { c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }

    static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for b in data { c = table[Int((c ^ UInt32(b)) & 0xFF)] ^ (c >> 8) }
        return c ^ 0xFFFFFFFF
    }
}
