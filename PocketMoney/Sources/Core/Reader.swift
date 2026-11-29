import UIKit
import Vision

/// Reads the text off a Google Pay receipt screenshot, on the phone.
enum Reader {
    static func text(from image: UIImage) async -> String? {
        guard let cg = image.cgImage else { return nil }
        return await withCheckedContinuation { (c: CheckedContinuation<String?, Never>) in
            DispatchQueue.global(qos: .userInitiated).async {
                let req = VNRecognizeTextRequest()
                req.recognitionLevel = .accurate
                req.usesLanguageCorrection = false
                req.recognitionLanguages = ["en-IN", "en-US"]
                do { try VNImageRequestHandler(cgImage: cg, orientation: .up).perform([req]) }
                catch { c.resume(returning: nil); return }
                let lines = (req.results ?? [])
                    .sorted { $0.boundingBox.minY > $1.boundingBox.minY }
                    .compactMap { $0.topCandidates(1).first?.string }
                c.resume(returning: lines.isEmpty ? nil : lines.joined(separator: "\n"))
            }
        }
    }
}
