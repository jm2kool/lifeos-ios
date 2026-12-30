import SwiftUI

extension Ship {
    /// Every time the app is opened. No signal, no news.
    func lookForUpdate() {
        #if DEBUG
        if Demo.on {
            if ProcessInfo.processInfo.environment["FATHOM_UPDATE"] != nil { update = Update(build: 99, news: ["The bottom of the sub isn't empty any more.", "Gear that takes you deeper."]) }
            return
        }
        #endif
        guard let mine = Int(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "") else { return }
        Task {
            var r = URLRequest(url: Update.page, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
            r.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
            guard let (data, _) = try? await URLSession.shared.data(for: r) else { return }
            let found = Update.find(in: data, running: mine)
            withAnimation(.snappy) { update = found }
        }
    }
}

/// There's a newer one: what's new, and its link to copy for LiveContainer.
struct UpdateCard: View {
    @Environment(Ship.self) private var ship
    var update: Update
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Build \(update.build)").label(.lamp)
                    Text("A new Fathom is ready").font(.story(21, .medium)).foregroundStyle(Color.foam)
                }
                Spacer()
                Button { Feel.tick(); withAnimation(.snappy) { ship.update = nil } } label: {
                    Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(Color.haze).frame(width: 44, height: 44).contentShape(Circle())
                }
                .buttonStyle(.plain).padding(.top, -8).padding(.trailing, -10)
                .accessibilityLabel("Not now").accessibilityIdentifier("update-close")
            }
            if !update.news.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(update.news, id: \.self) { Text($0).font(.subheadline).foregroundStyle(Color.foam.opacity(0.85)).fixedSize(horizontal: false, vertical: true) }
                }
            }
            Button {
                UIPasteboard.general.string = Update.link
                Feel.tap()
                withAnimation(.snappy) { copied = true }
            } label: {
                Label(copied ? "Copied. Paste it in LiveContainer" : "Copy link", systemImage: copied ? "checkmark" : "link")
                    .font(.system(size: 16, weight: .bold)).foregroundStyle(Color.black.opacity(0.85)).lineLimit(1).minimumScaleFactor(0.8)
                    .frame(maxWidth: .infinity, minHeight: 46).contentShape(Capsule())
            }
            .buttonStyle(.plain).lampGlass().accessibilityIdentifier("update-copy")
        }
        .padding(18)
        .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 26))
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 26))
        .padding(.horizontal, 14).padding(.top, 6)
        .transition(.move(edge: .top).combined(with: .opacity))
        .accessibilityElement(children: .contain).accessibilityIdentifier("update")
    }
}
