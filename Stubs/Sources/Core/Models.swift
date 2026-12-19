import Foundation
import SwiftUI

enum StubKind: String, Codable, CaseIterable, Identifiable {
    case concert, festival, show, match, film, trip, exhibition, moment

    var id: String { rawValue }
    var label: String {
        switch self {
        case .concert: "Concert"
        case .festival: "Festival"
        case .show: "Show"
        case .match: "Match"
        case .film: "Film"
        case .trip: "Trip"
        case .exhibition: "Exhibition"
        case .moment: "Moment"
        }
    }
    var symbol: String {
        switch self {
        case .concert: "music.mic"
        case .festival: "sparkles"
        case .show: "theatermasks"
        case .match: "sportscourt"
        case .film: "film"
        case .trip: "airplane"
        case .exhibition: "photo.artframe"
        case .moment: "heart"
        }
    }
}

enum Finish: String, Codable, CaseIterable, Identifiable {
    case original, film, mono, dream, duotone, faded, neon
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

/// Where the photo sits inside the portrait pass frame.
struct Crop: Codable, Hashable {
    var zoom: Double = 1          // >= 1
    var x: Double = 0             // -1...1, share of the spare width
    var y: Double = 0             // -1...1, share of the spare height
}

struct Stub: Codable, Identifiable, Hashable {
    var id = UUID()
    var title = ""
    var kind: StubKind = .concert
    var venue = ""
    var date = Date()
    var showTime = false
    var footer = ""
    var note = ""
    var finish: Finish = .original
    var tintHex = "#FF5A36"
    var crop = Crop()
    var photoFile = ""
    var created = Date()
    var addedToWallet: Date?

    /// Stable, so adding the same keepsake again replaces the pass in Wallet instead of duplicating it.
    var serial: String { id.uuidString }

    var dateText: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_IN")
        f.dateFormat = showTime ? "d MMM yyyy · h:mm a" : "d MMM yyyy"
        return f.string(from: date)
    }
}

extension Color {
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        let v = UInt32(s, radix: 16) ?? 0xFF5A36
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }

    var hex: String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ v: CGFloat) -> Int { Int((min(max(v, 0), 1) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }
}
