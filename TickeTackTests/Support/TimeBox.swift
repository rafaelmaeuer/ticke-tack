import Foundation

/// A mutable "now" shared between a test and the clock's time provider.
@MainActor
final class TimeBox {
    /// The time the clock reads.
    var date: Date

    /// Creates a box holding `date`.
    init(_ date: Date) {
        self.date = date
    }
}
