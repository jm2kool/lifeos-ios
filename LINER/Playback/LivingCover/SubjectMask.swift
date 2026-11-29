import CoreImage
import UIKit
import Vision

/// Lifts the subject (people, objects) off a cover with Vision's foreground instance mask, for Living Cover mode B
/// and the lyrics set behind the person on the cover.
enum SubjectMask {
    private static let context = CIContext()
    nonisolated(unsafe) private static var cache: [String: UIImage] = [:]
    nonisolated(unsafe) private static var tops: [String: CGFloat] = [:]
    nonisolated(unsafe) private static var coverages: [String: Double] = [:]
    private static let lock = NSLock()

    /// The cover with everything but the subject made transparent, same size as the input; nil if no subject.
    @concurrent
    static func cutout(_ image: UIImage, key: String) async -> UIImage? {
        if let hit = lock.withLock({ cache[key] }) { return hit }
        guard let cg = image.cgImage ?? drawn(image) else { return nil }
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cg)
        guard (try? handler.perform([request])) != nil, let obs = request.results?.first,
              let buffer = try? obs.generateMaskedImage(ofInstances: obs.allInstances, from: handler, croppedToInstancesExtent: false)
        else { return nil }
        let ci = CIImage(cvPixelBuffer: buffer)
        guard let out = context.createCGImage(ci, from: ci.extent) else { return nil }
        let result = UIImage(cgImage: out)
        let (top, covered) = measure(out)
        lock.withLock { cache[key] = result; tops[key] = top; coverages[key] = covered }
        return result
    }

    /// A cover held some other way (Core Image, say) drawn into a bitmap Vision can read.
    private static func drawn(_ image: UIImage) -> CGImage? {
        guard image.size.width > 0, image.size.height > 0 else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = image.scale
        return UIGraphicsImageRenderer(size: image.size, format: format).image { _ in image.draw(at: .zero) }.cgImage
    }

    /// How far down the cover the subject starts (0 is the top, 1 the bottom), once its cut-out has been made.
    static func top(for key: String) -> CGFloat? { lock.withLock { tops[key] } }

    /// How much of the cover the subject fills (0 … 1), once its cut-out has been made.
    static func coverage(for key: String) -> Double? { lock.withLock { coverages[key] } }

    /// The first row of a small copy of the cut-out with a real run of solid pixels, so stray specks don't count.
    /// When the "subject" is most of the cover (a tight crop of a face, say), it counts as starting at the very top,
    /// so the cover is moved right down and the words go above it rather than vanishing behind it.
    /// Also how much of the cover the subject fills.
    private static func measure(_ image: CGImage) -> (top: CGFloat, coverage: Double) {
        let w = 48, h = max(1, Int((48 * Double(image.height) / Double(max(image.width, 1))).rounded()))
        var pixels = [UInt8](repeating: 0, count: w * h * 4)
        let drawn = pixels.withUnsafeMutableBytes { buf -> Bool in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return false }
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard drawn else { return (0.3, 0) }
        let needed = max(2, w / 24)
        var solidTotal = 0
        for i in 0..<(w * h) where pixels[i * 4 + 3] > 128 { solidTotal += 1 }
        let coverage = Double(solidTotal) / Double(w * h)
        if coverage >= 0.7 { return (0, coverage) }
        for row in 0..<h {
            var solid = 0
            for col in 0..<w where pixels[(row * w + col) * 4 + 3] > 128 { solid += 1 }
            if solid >= needed { return (CGFloat(row) / CGFloat(h), coverage) }
        }
        return (0.3, coverage)
    }
}
