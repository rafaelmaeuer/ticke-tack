import Foundation
import Observation
import TimePhraseEngine
import os

/// The phrase of the current minute, shared by every overlay window (requirements 1.4, 1.10, 2.2, 2.5, 2.7).
///
/// The phrase is recomputed automatically when `clock.currentMinute` or `settings.variant` changes, and on demand
/// through ``recompute()`` when only the time zone or locale changed. Other settings, such as the text style, do not
/// recompute it. The seed is the engine's per-minute seed, so the phrase stays the same within a minute.
@MainActor @Observable
final class PhraseProvider {
    /// The phrase for `clock.currentMinute` in the selected variant.
    private(set) var phrase: String = ""

    @ObservationIgnored private let clock: MinuteClock
    @ObservationIgnored private let settings: SettingsStore
    @ObservationIgnored private let calendar: @MainActor () -> Calendar
    @ObservationIgnored private let logger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "TickeTack",
        category: "PhraseProvider"
    )

    /// Creates a provider, computes the first phrase and starts following the minute and the variant.
    ///
    /// - Parameters:
    ///   - clock: The source of the current minute.
    ///   - settings: The source of the selected variant; reset to the default when the engine rejects the variant.
    ///   - calendar: Supplies the calendar for each computation; production passes `{ .autoupdatingCurrent }`.
    init(clock: MinuteClock, settings: SettingsStore, calendar: @escaping @MainActor () -> Calendar) {
        self.clock = clock
        self.settings = settings
        self.calendar = calendar
        observeInputs()
    }

    /// Recomputes `phrase`; called automatically on changes of `clock.currentMinute` and `settings.variant`.
    func recompute() {
        let newPhrase: String
        do {
            newPhrase = try computePhrase()
        } catch {
            switch error {
            case .unknownVariant(let variant):
                logger.error("Unknown variant \(variant.rawValue, privacy: .public); resetting to the default")
                settings.resetVariant()
            }
            do {
                newPhrase = try computePhrase()
            } catch {
                logger.fault("The default variant is unknown to the engine: \(String(describing: error))")
                return
            }
        }
        // Assigning only on change keeps observers quiet when a recompute yields the same text.
        if newPhrase != phrase {
            phrase = newPhrase
        }
    }

    private func computePhrase() throws(PhraseError) -> String {
        let minute = clock.currentMinute
        return try PhraseEngine.phrase(
            for: minute,
            calendar: calendar(),
            variant: settings.variant,
            seed: PhraseEngine.minuteSeed(for: minute)
        )
    }

    /// Computes the phrase while tracking the inputs it reads, and re-arms after each change.
    ///
    /// Observation reports a change before the new value is stored, so the recompute runs in a later main-actor
    /// task that reads the new value.
    private func observeInputs() {
        withObservationTracking {
            recompute()
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                self?.observeInputs()
            }
        }
    }
}
