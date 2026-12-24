import SwiftUI

/// Down there. Very little to look at, on purpose.
struct DiveScreen: View {
    @Environment(Ship.self) private var ship
    @Environment(Captain.self) private var captain
    @State private var note: String?

    var body: some View {
        if let d = captain.dive {
            let focused = d.focused(at: captain.now)
            ZStack {
                SeaTouch(canDive: false).ignoresSafeArea()
                VStack(spacing: 6) {
                    Text(d.title).font(.story(20)).foregroundStyle(Color.haze).lineLimit(1)
                    Text(Words.clock(d.remaining(at: captain.now))).font(.dial(62)).foregroundStyle(Color.foam)
                        .contentTransition(.numericText(countsDown: true)).animation(.smooth(duration: 0.35), value: Int(d.remaining(at: captain.now)))
                        .accessibilityLabel("\(Int(d.remaining(at: captain.now) / 60) + 1) minutes left")
                    HStack(spacing: 6) {
                        Text("\(d.depth(at: captain.now)) m").font(.dial(17, .regular)).foregroundStyle(Color.lamp).contentTransition(.numericText())
                        Text("·").foregroundStyle(Color.deep)
                        Text(Zone.at(d.depth(at: captain.now)).name).label()
                    }
                    Spacer()
                    Text(line(d) ?? " ").font(.story(18)).italic().foregroundStyle(Color.haze).multilineTextAlignment(.center)
                        .id(line(d)).transition(.opacity).padding(.bottom, 18)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24).padding(.top, 18)
                .shadow(color: .black.opacity(0.6), radius: 8)
                .allowsHitTesting(false)
            }
            .animation(.smooth(duration: 0.8), value: line(d))
            .onChange(of: focused >= Double(Rules.shakesThemOff)) { _, off in
                guard off else { return }
                ship.updateSea()
                Feel.tug()
                say(d.dip ? "That's your five. Stay as long as you like, or come up. Both count." : d.strayPushes > 0 ? "Everyone's let go of the line." : "Settling in nicely.")
            }
            .onAppear { if let away = captain.welcomeBack { back(away) } }
            .onChange(of: captain.welcomeBack) { _, away in if let away { back(away) } }
        }
    }

    private func line(_ d: Dive) -> String? {
        switch d.phase {
        case .paused: "Clock's stopped. Take your time."
        case .adrift: "Drifting. Tap play to go back down."
        default: note
        }
    }

    private func back(_ away: TimeInterval) {
        captain.welcomeBack = nil
        say("Welcome back. \(Words.away(away).capitalizedFirst) away, nothing lost.")
    }

    private func say(_ text: String) {
        note = text
        Task {
            try? await Task.sleep(for: .seconds(9))
            if note == text { note = nil }
        }
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
