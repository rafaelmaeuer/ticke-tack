import Foundation

/// Produces the word-clock phrase for a point in time, a calendar and a variant.
///
/// The engine never reads the system clock, time zone or locale: the caller supplies the date, the calendar whose
/// time zone defines the wall clock, and the randomness. It keeps no mutable state and is safe to call from any
/// thread or task.
///
/// ```swift
/// let now = Date()
/// let phrase = try PhraseEngine.phrase(
///     for: now,
///     calendar: .autoupdatingCurrent,
///     variant: .de2,
///     seed: PhraseEngine.minuteSeed(for: now)
/// )
/// ```
public enum PhraseEngine {
    /// The phrase for the wall-clock minute of `date` in `calendar.timeZone`.
    ///
    /// Seconds are ignored. The generator supplies the softening word where the variant offers a choice; it is
    /// advanced by 0, 1 or 2 values.
    ///
    /// - Parameters:
    ///   - date: The point in time to describe.
    ///   - calendar: The calendar whose `timeZone` defines the wall-clock hour and minute.
    ///   - variant: The identifier of the phrase variant, for example ``VariantID/de2``.
    ///   - generator: The random source for the softening word.
    /// - Returns: A non-empty phrase that the original app can show for this variant and minute.
    /// - Throws: ``PhraseError/unknownVariant(_:)`` when the engine does not know `variant`.
    public static func phrase(
        for date: Date,
        calendar: Calendar,
        variant: VariantID,
        using generator: inout some RandomNumberGenerator
    ) throws(PhraseError) -> String {
        guard let definition = VariantCatalog.definition(for: variant) else {
            throw PhraseError.unknownVariant(variant)
        }
        let time = WallClockTime(date: date, calendar: calendar)
        return PhraseComposer.phrase(definition, at: time, using: &generator)
    }

    /// The phrase for the wall-clock minute of `date`, drawn from a ``SeededRandomNumberGenerator`` with `seed`.
    ///
    /// Equal inputs always give the equal phrase. Pass ``minuteSeed(for:)`` to keep the phrase stable within a
    /// minute and across screens.
    ///
    /// - Parameters:
    ///   - date: The point in time to describe.
    ///   - calendar: The calendar whose `timeZone` defines the wall-clock hour and minute.
    ///   - variant: The identifier of the phrase variant, for example ``VariantID/de2``.
    ///   - seed: The seed of the random source for the softening word.
    /// - Returns: A non-empty phrase that the original app can show for this variant and minute.
    /// - Throws: ``PhraseError/unknownVariant(_:)`` when the engine does not know `variant`.
    public static func phrase(
        for date: Date,
        calendar: Calendar,
        variant: VariantID,
        seed: UInt64
    ) throws(PhraseError) -> String {
        var generator = SeededRandomNumberGenerator(seed: seed)
        return try phrase(for: date, calendar: calendar, variant: variant, using: &generator)
    }

    /// A seed that is equal for all dates within the same absolute minute.
    ///
    /// The seed is the number of whole minutes since 1970-01-01T00:00:00Z, rounded down for dates before 1970, as
    /// a `UInt64` bit pattern. It does not depend on any time zone, so every screen and redraw within one minute
    /// gets the same phrase. Dates too far from 1970 to count in 64 bits yield 0.
    ///
    /// - Parameter date: The point in time.
    /// - Returns: The seed for the minute containing `date`.
    public static func minuteSeed(for date: Date) -> UInt64 {
        let minutes = (date.timeIntervalSince1970 / 60).rounded(.down)
        guard let wholeMinutes = Int64(exactly: minutes) else {
            return 0
        }
        return UInt64(bitPattern: wholeMinutes)
    }
}
