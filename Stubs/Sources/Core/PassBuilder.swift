import UIKit
import CryptoKit

/// Builds a signed .pkpass: a poster pass on iOS 27, with a classic generic pass for older iPhones. No barcode.
enum PassBuilder {
    static func build(_ stub: Stub, photo: UIImage, signer: PassSigner) throws -> Data {
        var files: [String: Data] = [:]

        // Artwork at 1x/2x/3x, plus a square thumbnail for the classic layout.
        for (suffix, scale) in [("", 1.0), ("@2x", 2.0), ("@3x", 3.0)] {
            guard let art = Artwork.render(photo, stub: stub, width: 358 * scale),
                  let png = art.pngData() else { throw SigningError.signFailed("couldn't draw the artwork") }
            files["artwork\(suffix).png"] = png
            files["icon\(suffix).png"] = icon(stub, side: 38 * scale)
            files["primaryLogo\(suffix).png"] = glyph(stub, height: 30 * scale)
            files["logo\(suffix).png"] = glyph(stub, height: 50 * scale)
            if let thumb = thumbnail(art, side: 90 * scale) { files["thumbnail\(suffix).png"] = thumb }
        }

        let average = Artwork.averageColor(UIImage(data: files["artwork.png"]!) ?? photo)
        let background = average.mixed(with: .black, 0.35)
        let foreground: UIColor = background.luminance > 0.55 ? .black : .white
        let label = foreground.withAlphaComponent(0.7)

        files["pass.json"] = try passJSON(stub, signer: signer, background: background, foreground: foreground, label: label)

        // manifest.json: SHA-1 of every file; signature: CMS over the manifest.
        var manifest: [String: String] = [:]
        for (name, data) in files {
            manifest[name] = Insecure.SHA1.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        let manifestData = try JSONSerialization.data(withJSONObject: manifest, options: [.sortedKeys])
        files["manifest.json"] = manifestData
        files["signature"] = try signer.sign(manifestData)

        var zip = ZipWriter()
        for name in files.keys.sorted() { zip.add(name, files[name]!) }
        return zip.finish()
    }

    private static func passJSON(_ stub: Stub, signer: PassSigner, background: UIColor, foreground: UIColor, label: UIColor) throws -> Data {
        let title = stub.title.isEmpty ? stub.kind.label : stub.title
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]
        let dateStyle = stub.showTime ? "PKDateStyleMedium" : "PKDateStyleNone"

        let dateField: [String: Any] = [
            "key": "date", "label": "", "value": iso.string(from: stub.date),
            "dateStyle": "PKDateStyleMedium", "timeStyle": dateStyle, "ignoresTimeZone": true,
        ]
        var primary: [[String: Any]] = [["key": "title", "label": stub.kind.label.uppercased(), "value": title]]
        if !stub.venue.isEmpty { primary.append(["key": "venue", "label": "WHERE", "value": stub.venue]) }

        var back: [[String: Any]] = []
        if !stub.note.isEmpty { back.append(["key": "note", "label": "Memory", "value": stub.note]) }
        back.append(["key": "made", "label": "Keepsake", "value": "Made with Stubs. Not a ticket, there's nothing to scan."])

        var poster: [String: Any] = ["headerFields": [dateField], "primaryFields": primary, "backFields": back]
        if !stub.footer.isEmpty { poster["footerFields"] = [["key": "footer", "label": "", "value": stub.footer]] }

        var generic: [String: Any] = [
            "headerFields": [dateField],
            "primaryFields": [["key": "title", "label": stub.kind.label.uppercased(), "value": title]],
            "backFields": back,
        ]
        var secondary: [[String: Any]] = []
        if !stub.venue.isEmpty { secondary.append(["key": "venue", "label": "WHERE", "value": stub.venue]) }
        if !stub.footer.isEmpty { secondary.append(["key": "footer", "label": "", "value": stub.footer]) }
        if !secondary.isEmpty { generic["secondaryFields"] = secondary }

        guard let passType = signer.certificate.passTypeIdentifier, let team = signer.certificate.teamIdentifier else {
            throw SigningError.notPassCertificate(signer.certificate.commonName)
        }
        let pass: [String: Any] = [
            "formatVersion": 1,
            "passTypeIdentifier": passType,
            "teamIdentifier": team,
            "serialNumber": stub.serial,
            "organizationName": "Stubs",
            "description": "\(stub.kind.label) keepsake: \(title)",
            "logoText": stub.kind.label,
            "backgroundColor": background.rgbString,
            "foregroundColor": foreground.rgbString,
            "labelColor": label.rgbString,
            "sharingProhibited": false,
            "posterGeneric": poster,
            "generic": generic,
        ]
        return try JSONSerialization.data(withJSONObject: pass, options: [.prettyPrinted, .sortedKeys])
    }

    private static func icon(_ stub: Stub, side: CGFloat) -> Data {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let size = CGSize(width: side, height: side)
        let img = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor(hex: stub.tintHex).setFill()
            UIBezierPath(roundedRect: CGRect(origin: .zero, size: size), cornerRadius: side * 0.22).fill()
            let cfg = UIImage.SymbolConfiguration(pointSize: side * 0.5, weight: .semibold)
            if let sym = UIImage(systemName: "ticket.fill", withConfiguration: cfg)?.withTintColor(.white, renderingMode: .alwaysOriginal) {
                sym.draw(in: CGRect(x: (side - sym.size.width) / 2, y: (side - sym.size.height) / 2, width: sym.size.width, height: sym.size.height))
            }
        }
        return img.pngData() ?? Data()
    }

    /// A white symbol for the kind of memory, shown top-left on the pass.
    private static func glyph(_ stub: Stub, height: CGFloat) -> Data {
        let cfg = UIImage.SymbolConfiguration(pointSize: height * 0.78, weight: .semibold)
        let sym = UIImage(systemName: stub.kind.symbol, withConfiguration: cfg)?.withTintColor(.white, renderingMode: .alwaysOriginal)
        let w = max(height, sym?.size.width ?? height)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let img = UIGraphicsImageRenderer(size: CGSize(width: w, height: height), format: format).image { _ in
            if let sym {
                sym.draw(in: CGRect(x: (w - sym.size.width) / 2, y: (height - sym.size.height) / 2, width: sym.size.width, height: sym.size.height))
            }
        }
        return img.pngData() ?? Data()
    }

    private static func thumbnail(_ art: UIImage, side: CGFloat) -> Data? {
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let size = CGSize(width: side, height: side)
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            let s = art.size
            let k = max(side / s.width, side / s.height)
            let w = s.width * k, h = s.height * k
            art.draw(in: CGRect(x: (side - w) / 2, y: (side - h) / 2, width: w, height: h))
        }.pngData()
    }
}
