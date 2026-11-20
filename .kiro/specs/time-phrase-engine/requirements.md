# Requirements Document

## Introduction

The TICKE-TACK word clock shows the current time as a casual, fuzzy German sentence ("Es ist circa halb vier."). In the original app this phrasing lives in JavaScript inside a legacy web view of an x86_64-only binary that stops running when Rosetta 2 is removed. The Time Phrase Engine re-creates that phrasing as a self-contained, UI-free library for the native rewrite.

Given a point in time, a calendar with time zone, a variant and a random source, the Time Phrase Engine returns the same phrase the original would produce for that minute, in all seven German variants of the original: `de` (regional), `de2` (standard), `de3` (Schwäbisch), `de4` (Schwizzerdüütsch), `de5` (Platt), `de6` (Berner Schwizzerdüütsch) and `de7` (Hessisch). It also offers a catalog of the variants for a settings list. The downstream `desktop-overlay-app` consumes both.

"The original" below always means the behavior of the original app's phrase logic for the given variant, ignoring user-defined phrases, alarms and the additional text line.

## Boundary Context

- **In scope**: fuzzy time calculation (five-minute rounding, fuzzy factor, hour rollover), the phrase vocabulary and sentence patterns of the 7 German variants, fixed phrases for specific clock times, random choice of the softening word through a caller-supplied random source, whitespace cleanup, the variant catalog (identifier, display name, sample phrase), and exhaustive automated verification against the original.
- **Out of scope**: drawing text, fonts, windows, timers, reading the system clock, persisting the chosen variant, choosing a default variant, non-German languages, alarms and user-defined phrases, the random "additional text" line, day/night themes.
- **Adjacent expectations**: the `desktop-overlay-app` supplies the current date, calendar and time zone, decides when to ask for a phrase, and keeps the random source stable for one minute if it wants a stable phrase. A future `additional-languages` spec adds languages as new variants without changing how existing variants behave.

## Requirements

### Requirement 1: Fuzzy time model

**Objective:** As a word-clock user, I want the time rounded and softened like in the original, so that I get a calm sense of time instead of an exact readout.

#### Acceptance Criteria

1. When a phrase is requested for a time with minute `m`, the Time Phrase Engine shall use the displayed minute `round(m / 5) × 5`, where a result of 60 becomes 0.
2. When the minute `m` leaves a remainder of 1 or 2 when divided by 5, the Time Phrase Engine shall treat the time as slightly after the displayed minute (fuzzy factor +1).
3. When the minute `m` leaves a remainder of 3 or 4 when divided by 5, the Time Phrase Engine shall treat the time as slightly before the displayed minute (fuzzy factor −1).
4. When the minute `m` is divisible by 5, the Time Phrase Engine shall treat the time as exact (fuzzy factor 0).
5. When the minute `m` is greater than the variant's hour-rollover threshold, the Time Phrase Engine shall display the next hour, where the hour after 23 is 0.
6. The Time Phrase Engine shall use an hour-rollover threshold of 12 minutes for variants `de` and `de3`, and of 22 minutes for variants `de2`, `de4`, `de5`, `de6` and `de7`.
7. The Time Phrase Engine shall name the displayed hour on a 12-hour scale, where hours 0 and 12 use the variant's word for twelve.
8. The Time Phrase Engine shall ignore seconds and smaller units of the supplied time.

### Requirement 2: Time input and determinism

**Objective:** As the developer of the desktop app, I want to supply time, calendar and randomness myself, so that phrases are correct in every time zone and fully testable.

#### Acceptance Criteria

1. When a phrase is requested, the Time Phrase Engine shall determine hour and minute from the supplied point in time as wall-clock time in the supplied calendar and its time zone.
2. The Time Phrase Engine shall never read the system clock, the system time zone or any other ambient state to produce a phrase.
3. When the same point in time, calendar, variant and an identically seeded random source are supplied, the Time Phrase Engine shall return the identical phrase.
4. The Time Phrase Engine shall accept a caller-supplied random source and shall offer a way to create a reproducible random source from a numeric seed.
5. The Time Phrase Engine shall be safe to call concurrently from multiple threads without shared mutable state.

### Requirement 3: Phrase composition

**Objective:** As a word-clock user, I want the sentence built exactly as in the original, so that the clock reads the way I am used to.

#### Acceptance Criteria

1. When the wall-clock time `HH:mm` matches a fixed phrase defined for the variant, the Time Phrase Engine shall return that fixed phrase instead of a composed sentence.
2. When no fixed phrase matches and the displayed minute is 0, the Time Phrase Engine shall compose the sentence from the variant's on-the-hour pattern with the softening word and the hour word.
3. When no fixed phrase matches and the displayed minute is not 0, the Time Phrase Engine shall compose the sentence from the variant's regular pattern with the softening word, the minute expression for the displayed minute and the hour word.
4. The Time Phrase Engine shall reproduce the original's words, capitalization, apostrophes, special characters and final punctuation exactly, including fixed phrases that have no final period.
5. When a composed sentence contains an empty softening word or any run of whitespace characters, the Time Phrase Engine shall collapse each run to a single space and remove leading and trailing whitespace (for example "Es ist halb vier.", never "Es ist  halb vier.").
6. The Time Phrase Engine shall return a non-empty phrase for every minute of the day in every variant.

### Requirement 4: Softening word choice

**Objective:** As a word-clock user, I want the softening word to vary like in the original, so that the clock keeps its playful character.

#### Acceptance Criteria

1. When the fuzzy factor is +1 or −1, the Time Phrase Engine shall pick one entry from the variant's list of softening words for that fuzzy factor, each list position being equally likely.
2. When the fuzzy factor is 0, the Time Phrase Engine shall first pick one entry from the variant's list for fuzzy factor 0 and then pick with equal likelihood between that entry and no word, matching the original's two-step choice.
3. The Time Phrase Engine shall keep repeated entries and empty entries in softening-word lists, so that the likelihood of each word matches the original.
4. When the sentence pattern used for a minute contains no softening word, the Time Phrase Engine shall not consume any value from the random source.
5. The Time Phrase Engine shall only ever produce phrases that the original could produce for the same variant and wall-clock minute.

### Requirement 5: Variant vocabulary and rules

**Objective:** As a dialect speaker, I want each variant to use its own words, fixed phrases and sentence patterns, so that the clock speaks my dialect like the original did.

#### Acceptance Criteria

1. The Time Phrase Engine shall provide, for each of the 7 variants, the original's hour words, minute expressions for minutes 5 to 55, softening-word lists, fixed phrases by `HH:mm` and sentence patterns.
2. The Time Phrase Engine shall support fixed phrases at any wall-clock minute of the day, including dialect-specific times such as 09:13 to 09:17 or 15:58 to 16:02.
3. Where the variant is `de5` (Platt), the Time Phrase Engine shall use the minute expressions for vowel-initial hours when the displayed hour is one, eight or eleven, and the minute expressions for consonant-initial hours otherwise.
4. Where the variant is `de7` (Hessisch), the Time Phrase Engine shall choose the sentence pattern in this order: displayed minute 0 and exact time → exact on-the-hour pattern; displayed minute 0 → on-the-hour pattern; slightly after → "erum" pattern; slightly before → "glaasch" pattern; displayed minute 20 or 50 → "alleweil" pattern; otherwise → "jezz" pattern.
5. If a phrase is requested for a variant identifier the engine does not know, the Time Phrase Engine shall report that the variant is unknown instead of returning a phrase.

### Requirement 6: Variant catalog

**Objective:** As the developer of the settings UI, I want a list of all variants with stable identifiers, names and sample phrases, so that users can pick their dialect and the choice stays valid across versions.

#### Acceptance Criteria

1. The Time Phrase Engine shall offer a catalog of all 7 German variants in the original's list order: `de`, `de2`, `de7`, `de5`, `de3`, `de4`, `de6`.
2. The Time Phrase Engine shall identify each variant by its original code (`de`, `de2`, `de3`, `de4`, `de5`, `de6`, `de7`), and these identifiers shall stay unchanged in future versions.
3. The Time Phrase Engine shall provide for each catalog entry the original's display name and sample phrase:

    | Identifier | Display name | Sample phrase |
    | --- | --- | --- |
    | `de` | Deutsch (German) | Es ist dreiviertel zwölf. |
    | `de2` | Deutsch (German) | Es ist viertel vor zwölf. |
    | `de7` | Deutsch (German) - Hessisch | Jezz isses väddel vor zwelf. |
    | `de5` | Deutsch (German) - Platt | Dat is viertel vör twölf. |
    | `de3` | Deutsch (German) - Schwäbisch | 'S isch etz dreifirdl zwelfe. |
    | `de4` | Deutsch (German) - Schwizzerdüütsch | S'isch viertel vor zwölfi. |
    | `de6` | Deutsch (German) - Berner Schwizzerdüütsch | 'S isch viertu vor zwöufi. |

4. When a catalog entry is looked up by identifier, the Time Phrase Engine shall return the matching entry, or report that none exists for an unknown identifier.
5. The Time Phrase Engine shall accept any catalog entry's identifier for phrase requests.

### Requirement 7: Verified fidelity

**Objective:** As a maintainer, I want automated proof that every minute matches the original, so that refactoring or adding languages never silently changes existing phrases.

#### Acceptance Criteria

1. The Time Phrase Engine shall be covered by automated tests that check every one of the 1440 minutes of the day for each of the 7 variants against the set of phrases the original can produce for that minute.
2. The Time Phrase Engine's tests shall check that every possible phrase of the original for a minute can be produced by the engine for some random outcome.
3. The Time Phrase Engine's tests shall run without the original app being present and without network access.
4. The Time Phrase Engine's tests shall produce the same result on every run.
