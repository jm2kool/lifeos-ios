import Foundation

/// Breaks saved for later, and taken when there's time for one.
extension Store {
    /// Minutes of saved break.
    var air: Int { Air.left(book.air) }

    /// Puts a dive's break in the tank, or says how much a break took out. The same id again corrects it.
    func air(_ id: UUID, minutes: Int) {
        var b = book.air.first { $0.id == id } ?? Breath(id: id, at: Date())
        b.minutes = minutes
        put(b)
    }
}
