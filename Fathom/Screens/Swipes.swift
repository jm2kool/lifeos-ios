import SwiftUI

/// Something a swipe can do to a row.
struct Swipe: Identifiable {
    var title: String
    var symbol: String
    var color: Color
    var act: () -> Void
    var id: String { title }

    static func change(_ act: @escaping () -> Void) -> Swipe { Swipe(title: "Change", symbol: "pencil", color: Color(hex: "#3D6FA8"), act: act) }
    static func delete(_ act: @escaping () -> Void) -> Swipe { Swipe(title: "Delete", symbol: "trash", color: Color(hex: "#C8443B"), act: act) }
    static func done(_ act: @escaping () -> Void) -> Swipe { Swipe(title: "Done", symbol: "checkmark", color: Color(hex: "#2E8B62"), act: act) }
    static func notDone(_ act: @escaping () -> Void) -> Swipe { Swipe(title: "Not done", symbol: "arrow.uturn.backward", color: Color(hex: "#4B5A6B"), act: act) }
}

extension View {
    /// Apple's own swipe actions, which work outside a list from iOS 27. Before that there are none, and everything they do is a tap away anyway.
    /// `full` lets a long swipe right do the first one by itself. The system reads the actions only once for each row (Apple's forums, 848611), so `key` has to
    /// change whenever they do, and what they do has to look things up fresh.
    func swipes(_ key: String, right: [Swipe] = [], full: Bool = true, left: [Swipe] = []) -> some View { modifier(Swipes(key: key, right: right, full: full, left: left)) }

    /// Around the rows: one is open at a time, and scrolling closes it.
    @ViewBuilder func holdsSwipes() -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27, *) { swipeActionsContainer() } else { self }
        #else
        self
        #endif
    }
}

private struct Swipes: ViewModifier {
    var key: String
    var right: [Swipe]
    var full: Bool
    var left: [Swipe]

    func body(content: Content) -> some View {
        #if compiler(>=6.4)
        if #available(iOS 27, *) {
            content
                .swipeActions(edge: .leading, allowsFullSwipe: full) { buttons(right) }
                .swipeActions(edge: .trailing, allowsFullSwipe: false) { buttons(left) }
                .id(key)
        } else {
            content
        }
        #else
        content
        #endif
    }

    private func buttons(_ list: [Swipe]) -> some View {
        ForEach(list) { s in
            Button(action: s.act) { Label(s.title, systemImage: s.symbol) }.tint(s.color)
        }
    }
}
