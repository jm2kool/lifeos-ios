import SwiftUI
import UIKit

/// Hold something, then drag it. UIKit's own long press, because it gives way to scrolling by itself: a finger that moves first is
/// scrolling, wherever it landed. SwiftUI's hold-then-drag keeps the finger to itself, and the list under it sticks.
struct Lift: UIGestureRecognizerRepresentable {
    var on: Bool
    /// Where the finger's place is measured.
    var space: String
    var picked: () -> Void
    var moved: (CGPoint, CGSize) -> Void
    /// False when the system took the touch away.
    var dropped: (Bool) -> Void

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var start = CGPoint.zero
        /// A second finger may still turn it into a pinch. Scrolling is one or the other.
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { !(other is UIPanGestureRecognizer) }
    }

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
        let g = UILongPressGestureRecognizer()
        g.minimumPressDuration = 0.35
        g.delegate = context.coordinator
        g.isEnabled = on
        return g
    }

    func updateUIGestureRecognizer(_ g: UILongPressGestureRecognizer, context: Context) { if g.isEnabled != on { g.isEnabled = on } }

    func handleUIGestureRecognizerAction(_ g: UILongPressGestureRecognizer, context: Context) {
        let p = context.converter.location(in: .named(space)), c = context.coordinator
        switch g.state {
        case .began:
            c.start = p
            picked()
        case .changed: moved(p, CGSize(width: p.x - c.start.x, height: p.y - c.start.y))
        case .ended: dropped(true)
        case .cancelled, .failed: dropped(false)
        default: break
        }
    }
}
