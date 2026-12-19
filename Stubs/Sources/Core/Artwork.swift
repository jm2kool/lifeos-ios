import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

/// Turns a photo into the portrait artwork Wallet shows full-bleed on poster passes (358 × 448 pt).
enum Artwork {
    static let aspect: CGFloat = 358.0 / 448.0
    static let context = CIContext(options: [.cacheIntermediates: false])

    static func render(_ photo: UIImage, stub: Stub, width: CGFloat) -> UIImage? {
        guard let cg = photo.normalized().cgImage else { return nil }
        let input = CIImage(cgImage: cg)
        let W = input.extent.width, H = input.extent.height

        // Crop to the pass shape (CoreImage counts y from the bottom).
        let top = cropRect(imageSize: CGSize(width: W, height: H), crop: stub.crop)
        let rect = CGRect(x: top.minX, y: H - top.maxY, width: top.width, height: top.height)

        let height = (width / aspect).rounded()
        let scale = width / rect.width
        var img = input.cropped(to: rect)
            .transformed(by: CGAffineTransform(translationX: -rect.minX, y: -rect.minY))
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        let extent = CGRect(x: 0, y: 0, width: width, height: height)

        img = apply(stub.finish, to: img.clampedToExtent(), tint: UIColor(hex: stub.tintHex), extent: extent).cropped(to: extent)
        guard let out = context.createCGImage(img, from: extent) else { return nil }
        return UIImage(cgImage: out)
    }

    /// The part of the photo that fills the pass, measured from the top-left.
    static func cropRect(imageSize: CGSize, crop: Crop) -> CGRect {
        let W = imageSize.width, H = imageSize.height
        var cw: CGFloat, ch: CGFloat
        if W / H > aspect { ch = H; cw = H * aspect } else { cw = W; ch = W / aspect }
        let zoom = max(1, crop.zoom)
        cw /= zoom; ch /= zoom
        let ox = (W - cw) / 2 * (1 + CGFloat(crop.x).clamped(-1, 1))
        let oy = (H - ch) / 2 * (1 + CGFloat(crop.y).clamped(-1, 1))
        return CGRect(x: ox, y: oy, width: cw, height: ch)
    }

    private static func apply(_ finish: Finish, to image: CIImage, tint: UIColor, extent: CGRect) -> CIImage {
        switch finish {
        case .original:
            return image
        case .film:
            let warm = CIFilter.temperatureAndTint()
            warm.inputImage = image
            warm.neutral = CIVector(x: 6500, y: 0)
            warm.targetNeutral = CIVector(x: 5400, y: 8)
            let cc = CIFilter.colorControls()
            cc.inputImage = warm.outputImage
            cc.saturation = 0.88; cc.contrast = 1.06
            return vignette(grain(cc.outputImage ?? image, amount: 0.10, extent: extent), intensity: 0.9)
        case .mono:
            let noir = CIFilter.photoEffectTonal()
            noir.inputImage = image
            let cc = CIFilter.colorControls()
            cc.inputImage = noir.outputImage
            cc.contrast = 1.12
            return vignette(grain(cc.outputImage ?? image, amount: 0.08, extent: extent), intensity: 0.7)
        case .dream:
            let bloom = CIFilter.bloom()
            bloom.inputImage = image
            bloom.radius = Float(extent.width / 30); bloom.intensity = 0.9
            let cc = CIFilter.colorControls()
            cc.inputImage = bloom.outputImage
            cc.brightness = 0.03; cc.saturation = 1.1; cc.contrast = 0.95
            return cc.outputImage ?? image
        case .duotone:
            let fc = CIFilter.falseColor()
            fc.inputImage = image
            fc.color0 = CIColor(color: tint.mixed(with: .black, 0.78))
            fc.color1 = CIColor(color: tint.mixed(with: .white, 0.72))
            return grain(fc.outputImage ?? image, amount: 0.05, extent: extent)
        case .faded:
            let fade = CIFilter.photoEffectFade()
            fade.inputImage = image
            let cc = CIFilter.colorControls()
            cc.inputImage = fade.outputImage
            cc.contrast = 0.9; cc.brightness = 0.04
            return grain(cc.outputImage ?? image, amount: 0.06, extent: extent)
        case .neon:
            let cc = CIFilter.colorControls()
            cc.inputImage = image
            cc.saturation = 1.55; cc.contrast = 1.18
            let mono = CIFilter.colorMonochrome()
            mono.inputImage = cc.outputImage
            mono.color = CIColor(color: tint)
            mono.intensity = 0.28
            let bloom = CIFilter.bloom()
            bloom.inputImage = mono.outputImage
            bloom.radius = Float(extent.width / 24); bloom.intensity = 1.1
            return vignette(bloom.outputImage ?? image, intensity: 1.1)
        }
    }

    private static func grain(_ image: CIImage, amount: CGFloat, extent: CGRect) -> CIImage {
        guard let noise = CIFilter.randomGenerator().outputImage else { return image }
        let gray = CIFilter.colorMatrix()
        gray.inputImage = noise
        gray.rVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        gray.gVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        gray.bVector = CIVector(x: 0, y: 1, z: 0, w: 0)
        gray.aVector = CIVector(x: 0, y: 0, z: 0, w: amount)
        gray.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        guard let g = gray.outputImage?.cropped(to: extent) else { return image }
        let blend = CIFilter.softLightBlendMode()
        blend.inputImage = g
        blend.backgroundImage = image
        return blend.outputImage ?? image
    }

    private static func vignette(_ image: CIImage, intensity: Float) -> CIImage {
        let v = CIFilter.vignette()
        v.inputImage = image
        v.intensity = intensity
        v.radius = 1.6
        return v.outputImage ?? image
    }

    /// The average colour, used for the pass's background colour (shown while the artwork loads and on older iPhones).
    static func averageColor(_ image: UIImage) -> UIColor {
        guard let cg = image.cgImage else { return .black }
        let ci = CIImage(cgImage: cg)
        let f = CIFilter.areaAverage()
        f.inputImage = ci
        f.extent = ci.extent
        guard let out = f.outputImage else { return .black }
        var px = [UInt8](repeating: 0, count: 4)
        context.render(out, toBitmap: &px, rowBytes: 4, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
                       format: .RGBA8, colorSpace: CGColorSpaceCreateDeviceRGB())
        return UIColor(red: CGFloat(px[0]) / 255, green: CGFloat(px[1]) / 255, blue: CGFloat(px[2]) / 255, alpha: 1)
    }
}

extension CGFloat {
    func clamped(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { Swift.min(Swift.max(self, lo), hi) }
}

extension UIColor {
    convenience init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "# "))
        let v = UInt32(s, radix: 16) ?? 0xFF5A36
        self.init(red: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    func mixed(with other: UIColor, _ t: CGFloat) -> UIColor {
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: 1)
    }

    var luminance: CGFloat {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return 0.2126 * r + 0.7152 * g + 0.0722 * b
    }

    var rgbString: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return "rgb(\(Int(r * 255)), \(Int(g * 255)), \(Int(b * 255)))"
    }
}
