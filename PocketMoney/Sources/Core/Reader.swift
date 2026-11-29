import UIKit
import Vision

/// Reads the text off a Google Pay receipt screenshot, on the phone.
enum Reader {
    static func text(from image: UIImage) async -> String? {
        guard let cg = image.cgImage else { return nil }
        return await withCheckedContinuation { (c: CheckedContinuation<String?, Never>) in
            let req = VNRecognizeTextRequest { req, _ in
                let lines = (req.results as? [VNRecognizedTextObservation] ?? [])
                    .sorted { $0.boundingBox.minY > $1.boundingBox.minY }
                    .compactMap { $0.topCandidates(1).first?.string }
                c.resume(returning: lines.isEmpty ? nil : lines.joined(separator: "\n"))
            }
            req.recognitionLevel = .accurate
            req.usesLanguageCorrection = false
            req.recognitionLanguages = ["en-IN", "en-US"]
            DispatchQueue.global(qos: .userInitiated).async {
                do { try VNImageRequestHandler(cgImage: cg, orientation: .up).perform([req]) }
                catch { c.resume(returning: nil) }
            }
        }
    }
}
