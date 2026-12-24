import CoreHaptics
import UIKit

/// How things feel in the hand. Phones without the haptic engine get the simple taps.
@MainActor
enum Feel {
    private static var engine: CHHapticEngine?
    private static let able = CHHapticEngine.capabilitiesForHardware().supportsHaptics
    private static let select = UISelectionFeedbackGenerator()

    static func tick() { select.selectionChanged() }
    static func tap(_ strength: CGFloat = 0.7) { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: strength) }

    /// A small tug on the line.
    static func tug() { play([hit(0, 0.45, 0.3), hit(0.07, 0.75, 0.15)]) { tap() } }
    /// Letting go: a rush, a thud, then water.
    static func dive() {
        play([swell(0, 0.42, 0.55, 0.25), hit(0.42, 1, 0.45), swell(0.45, 1.1, 0.5, 0.05), hit(0.62, 0.4, 0.1), hit(0.85, 0.25, 0.1)], fade: (0.45, 1.1)) { tap(1) }
    }
    /// The drop for a block you'd put off. Longer the more it had grown.
    static func plunge(_ stage: Int) {
        let n = 4 + stage * 3
        play((0..<n).map { hit(Double($0) * 0.085, Float(1 - Double($0) / Double(n) * 0.75), Float(0.6 - Double($0) / Double(n) * 0.5)) }) { tap(1) }
    }
    /// Over the brim: a swell that lets go, and small lights coming on.
    static func unbound() {
        play([swell(0, 0.34, 0.6, 0.2), hit(0.34, 1, 0.35)] + (0..<7).map { hit(0.44 + Double($0) * 0.07, 0.65 - Float($0) * 0.07, 0.95) }) { tap(1) }
    }
    /// A clamp banging open. Each one is heavier.
    static func clamp(_ n: Int) { play([hit(0, 0.75 + Float(n) * 0.1, 0.8), hit(0.05, 1, 0.25), swell(0.06, 0.28, 0.35 + Float(n) * 0.12, 0.05)], fade: (0.06, 0.28)) { tap(1) } }
    /// Nothing holding you: a long fall, and small lights waking up all the way down.
    static func letGo() {
        play([hit(0, 1, 0.2), swell(0, 2.2, 0.9, 0.05)] + (0..<12).map { hit(0.35 + Double($0) * 0.15, 0.75 - Float($0) * 0.045, 0.95) }, fade: (0.1, 2.1)) { tap(1) }
    }
    /// The light grew.
    static func bloom() { play([swell(0, 0.5, 0.35, 0.3)] + (0..<5).map { hit(0.45 + Double($0) * 0.09, 0.35 + Float($0) * 0.1, 0.9) }) { tap() } }
    static func ping() { play([hit(0, 0.6, 0.95), swell(0.03, 0.8, 0.25, 0.6)], fade: (0.03, 0.8)) { tap(0.5) } }
    /// The hatch: a turn of the wheel, and it gives.
    static func latch() { play([hit(0, 0.35, 0.7), hit(0.09, 0.4, 0.7), hit(0.2, 0.8, 0.25)]) { tap() } }
    static func purr() { play([swell(0, 0.5, 0.35, 0.1), swell(0.65, 0.7, 0.28, 0.08)]) { tap(0.4) } }
    static func step() { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.16) }
    /// Rises for as long as a breath in takes. Breathing out is silent.
    static func breatheIn(_ long: Double) {
        play((0..<20).map { i in
            let q = Double(i) / 20
            return hit(long * pow(q, 0.8), Float(0.12 + 0.45 * q), 0.12)
        }) { tap(0.3) }
    }
    static func arrive() { play([hit(0, 0.8, 0.2), hit(0.18, 0.5, 0.1), hit(0.5, 0.35, 0.5), hit(0.62, 0.55, 0.7)]) { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
    static func drift() { play([swell(0, 0.7, 0.3, 0.1), hit(0.75, 0.6, 0.2)]) { UINotificationFeedbackGenerator().notificationOccurred(.warning) } }

    private static func hit(_ at: Double, _ strength: Float, _ sharp: Float) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticTransient, parameters: [.init(parameterID: .hapticIntensity, value: strength), .init(parameterID: .hapticSharpness, value: sharp)], relativeTime: at)
    }

    private static func swell(_ at: Double, _ long: Double, _ strength: Float, _ sharp: Float) -> CHHapticEvent {
        CHHapticEvent(eventType: .hapticContinuous, parameters: [.init(parameterID: .hapticIntensity, value: strength), .init(parameterID: .hapticSharpness, value: sharp)], relativeTime: at, duration: long)
    }

    private static func play(_ events: [CHHapticEvent], fade: (at: Double, long: Double)? = nil, otherwise: () -> Void) {
        guard able else { return otherwise() }
        do {
            if engine == nil {
                engine = try CHHapticEngine()
                engine?.isAutoShutdownEnabled = true
                engine?.resetHandler = { Task { @MainActor in engine = nil } }
            }
            try engine?.start()
            let curves = fade.map { f in
                [CHHapticParameterCurve(parameterID: .hapticIntensityControl, controlPoints: [.init(relativeTime: 0, value: 1), .init(relativeTime: f.long, value: 0)], relativeTime: f.at)]
            } ?? []
            try engine?.makePlayer(with: CHHapticPattern(events: events, parameterCurves: curves)).start(atTime: CHHapticTimeImmediate)
        } catch {
            engine = nil
            otherwise()
        }
    }
}
