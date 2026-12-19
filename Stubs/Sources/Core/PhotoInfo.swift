import Foundation
import ImageIO
import CoreLocation

/// Reads when and where a photo was taken from its EXIF, so the pass can fill itself in.
struct PhotoInfo {
    var date: Date?
    var location: CLLocation?

    init(data: Data) {
        guard let src = CGImageSourceCreateWithData(data as CFData, nil),
              let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any] else { return }

        if let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let s = exif[kCGImagePropertyExifDateTimeOriginal] as? String {
            let f = DateFormatter()
            f.locale = Locale(identifier: "en_US_POSIX")
            f.dateFormat = "yyyy:MM:dd HH:mm:ss"
            date = f.date(from: s)
        }
        if let gps = props[kCGImagePropertyGPSDictionary] as? [CFString: Any],
           var lat = gps[kCGImagePropertyGPSLatitude] as? Double,
           var lon = gps[kCGImagePropertyGPSLongitude] as? Double {
            if (gps[kCGImagePropertyGPSLatitudeRef] as? String) == "S" { lat = -lat }
            if (gps[kCGImagePropertyGPSLongitudeRef] as? String) == "W" { lon = -lon }
            location = CLLocation(latitude: lat, longitude: lon)
        }
    }

    /// A short place name, like "Jio World Garden, Mumbai".
    static func placeName(for location: CLLocation) async -> String? {
        guard let p = try? await CLGeocoder().reverseGeocodeLocation(location).first else { return nil }
        let parts = [p.areasOfInterest?.first ?? p.name, p.locality].compactMap { $0 }
        var seen = Set<String>()
        return parts.filter { seen.insert($0).inserted }.joined(separator: ", ")
    }
}
