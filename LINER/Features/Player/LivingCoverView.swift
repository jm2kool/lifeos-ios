import SwiftUI

/// The in-app Living Cover: the full-screen cover breathing (slow zoom and drift), or with the subject lifted
/// off the background in "Lift" style. Drawn live, so it needs no rendering and keeps going in Low Power Mode
/// unless you ask it not to. Given something to put behind the subject (the player's lyric), it sets it between
/// the cover and the cut-out, which then moves with the cover in Drift style.
struct LivingCoverView: View {
    let image: UIImage
    let look: ArtworkLook
    let key: String
    var behind: Behind?
    /// Holds the cover still (Living Covers off), while still setting things behind the subject.
    var still = false
    @State private var cutout: UIImage?
    @AppStorage("livingCoverStyle") private var style = LivingCoverRenderer.Style.drift.rawValue

    /// A layer to set behind the subject, with the subject already cut out and how far down the cover it starts
    /// (the cover is dropped a little from its top so there's room for the layer above the subject's head).
    struct Behind {
        let cutout: UIImage
        let top: CGFloat
        /// Colours for the gap above the cover when it moves down.
        var colours: [Color] = []
        let layer: AnyView
    }

    private var lift: Bool { style == LivingCoverRenderer.Style.lift.rawValue }

    var body: some View {
        if MotionSettings.shouldAnimate && !still {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                let angle = (t.truncatingRemainder(dividingBy: 8) / 8) * 2 * .pi
                let ease = 0.5 - 0.5 * cos(angle)
                GeometryReader { geo in
                    let drop = behind.map { SubjectLayout(imageSize: $0.cutout.size, focus: look.focus, top: $0.top, box: geo.size) }
                        ?? SubjectLayout.none
                    ZStack {
                        if drop.shift > 0 { DropFill(image: image, focus: look.focus, colours: behind?.colours ?? []) }
                        FocusedFillImage(image: image, focus: look.focus)
                            .dropped(drop)
                            .scaleEffect(1.02 + 0.05 * ease)
                            .offset(x: geo.size.width * 0.014 * sin(angle), y: geo.size.height * 0.004 * sin(2 * angle))
                        if let behind { behind.layer }
                        if let top = behind?.cutout ?? (lift ? cutout : nil) {
                            if lift {
                                FocusedFillImage(image: top, focus: look.focus)
                                    .dropped(drop)
                                    .scaleEffect(1.04 + 0.06 * ease)
                                    .offset(x: -geo.size.width * 0.012 * sin(angle), y: -geo.size.height * 0.006 * ease)
                                    .shadow(color: .black.opacity(0.35), radius: 18, y: 8)
                                    .allowsHitTesting(false)
                            } else {
                                FocusedFillImage(image: top, focus: look.focus)
                                    .dropped(drop)
                                    .scaleEffect(1.02 + 0.05 * ease)
                                    .offset(x: geo.size.width * 0.014 * sin(angle), y: geo.size.height * 0.004 * sin(2 * angle))
                                    .allowsHitTesting(false)
                            }
                        }
                    }
                }
            }
            .task(id: key) {
                if lift, behind == nil { cutout = await SubjectMask.cutout(image, key: key) }
            }
        } else {
            ZStack {
                if let behind {
                    DroppedCover(image: image, focus: look.focus, top: behind.top, fill: true, colours: behind.colours)
                    behind.layer
                    DroppedCover(image: behind.cutout, focus: look.focus, top: behind.top).allowsHitTesting(false)
                } else {
                    FocusedFillImage(image: image, focus: look.focus)
                }
            }
        }
    }
}

#Preview {
    LivingCoverView(image: UIImage(systemName: "music.note") ?? UIImage(), look: ArtworkLook.neutral, key: "preview").ignoresSafeArea()
}
