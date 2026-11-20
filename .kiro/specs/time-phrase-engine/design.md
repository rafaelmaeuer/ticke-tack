# Design Document: time-phrase-engine

## Overview

**Purpose**: The Time Phrase Engine turns a point in time into the fuzzy German sentence the original TICKE-TACK word clock showed ("Es ist circa halb vier."), in all 7 German variants of the original, and offers a catalog of those variants.

**Users**: The `desktop-overlay-app` (menu-bar app) asks the engine for the phrase at each minute boundary and lists the catalog in its settings. Maintainers use the exhaustive tests to prove fidelity to the original.

**Impact**: Adds the first Swift code to the repository: a local Swift package at `Packages/TimePhraseEngine/`, linted with the existing root `.swift-format`, and a CI step that runs its tests.

### Goals

- Byte-exact phrases (after whitespace collapsing) for every minute of the day in `de`, `de2` … `de7`, compared with the original's possible outputs.
- A small, stable public API: variant catalog plus `date + calendar + variant + random source → phrase`.
- Deterministic, injectable randomness so the app can keep one phrase per minute and tests are reproducible.
- Variants expressed as data, so future languages mostly add data.

### Non-Goals

- Rendering, fonts, windows, timers, minute scheduling, reading the system clock.
- Persisting or defaulting the selected variant.
- Non-German languages, alarms, user-defined phrases, the "additional text" line, day/night themes.
- A stable mapping from seed to phrase across Swift toolchain versions (only stability within one build is guaranteed).

## Boundary Commitments

### This Spec Owns

- The fuzzy time model: five-minute rounding, fuzzy factor, variant-specific hour rollover, 12-hour index.
- The phrase vocabulary, special cases, sentence templates and rule hooks of the 7 German variants.
- Template filling, softening-word (preposition) choice and whitespace normalization.
- The public variant catalog: stable identifiers (`de`, `de2` … `de7`), display names, sample phrases, list order.
- The public seeded random generator and the per-minute seed helper.
- Golden reference fixtures, the capture script that produced them, and the engine test suite.
- The CI step that runs the engine's tests (`swift test --package-path Packages/TimePhraseEngine`) in `.github/workflows/build-main.yml`.

### Out of Boundary

- When phrases are requested, redraw cadence, wake/clock-change handling (owned by `desktop-overlay-app`).
- Supplying the current `Date`, `Calendar` and `TimeZone` (owned by `desktop-overlay-app`).
- Storing the selected variant and choosing a default (owned by `desktop-overlay-app`).
- Display of display names and sample phrases (owned by `desktop-overlay-app`).
- The root `.swift-format` configuration and the existing lint step (already in the repository; reused unchanged).
- Additional languages (future `additional-languages` spec, which adds `VariantDefinition` data and catalog entries).

### Allowed Dependencies

- Swift standard library and Foundation only (`Date`, `Calendar`, `TimeZone`, `DateComponents`).
- Test target: Swift Testing (`import Testing`) and Foundation; fixtures as bundled test resources.
- Dev-time only, outside the build: the macOS JavaScriptCore `jsc` helper and the gitignored `original/` folder, used by `Tools/capture-reference.js`.
- Forbidden: AppKit, SwiftUI, Combine, any third-party package, `Date()` / `Calendar.current` / `TimeZone.current` inside engine sources, any dependency from the engine to the app.

### Revalidation Triggers

- Any change to the public API signatures (`PhraseEngine`, `VariantID`, `VariantInfo`, `VariantCatalog`, `PhraseError`, `SeededRandomNumberGenerator`).
- Renaming or removing a variant identifier, or changing catalog order, display names or sample phrases.
- Changing how `minuteSeed(for:)` maps dates to seeds (affects per-minute stability in the app).
- Changing platform minimum (macOS 14) or Swift tools version (6.0).
- Adding a variant (downstream settings list grows; no code change needed if the app iterates the catalog).

## Architecture

### Architecture Pattern & Boundary Map

Selected pattern: **data-driven definitions with a single composer**. All variants share the original's algorithm; a variant is a `VariantDefinition` value. A stateless facade (`PhraseEngine`) is the only entry point for phrases; `VariantCatalog` is the only entry point for variant metadata.

```mermaid
graph TB
    App[desktop-overlay-app] --> Facade[PhraseEngine]
    App --> Catalog[VariantCatalog]
    App --> Seeded[SeededRandomNumberGenerator]
    Facade --> Catalog
    Facade --> Clock[WallClockTime]
    Facade --> Composer[PhraseComposer]
    Composer --> Fuzzy[FuzzyTime]
    Composer --> Definition[VariantDefinition]
    Definition --> Template[PhraseTemplate]
    Definition --> Rule[TemplateRule]
    Definition --> Preps[PrepositionTable]
    Catalog --> Definition
    Catalog --> Variants[Variant data files]
```

**Architecture Integration**:

- Domain boundaries: time math (`WallClockTime`, `FuzzyTime`), variant data (`VariantDefinition` and its parts, variant files), composition (`PhraseComposer`), public surface (`PhraseEngine`, `VariantCatalog`, `VariantID`, `VariantInfo`, `PhraseError`, `SeededRandomNumberGenerator`).
- Steering compliance: engine imports only Foundation; value types, `Sendable`; time, calendar and randomness injected; no hidden globals; one primary type per file.
- Dependency direction (enforced): `Value types (VariantID, FuzzyFactor, WallClockTime, FuzzyTime, PhraseTemplate, TemplateRule, PrepositionTable, MinuteWordOverride)` → `VariantDefinition, VariantInfo` → `Variant data files` → `VariantCatalog` → `PhraseComposer` → `PhraseEngine`. A file may import only types to its left. `SeededRandomNumberGenerator` and `PhraseError` are leaf types usable anywhere.

### Technology Stack

| Layer | Choice / Version | Role in Feature | Notes |
| --- | --- | --- | --- |
| Language | Swift 6, `swift-tools-version: 6.0`, Swift 6 language mode | Engine and tests | Strict concurrency on by default in Swift 6 mode |
| Platform | macOS 14+ (`platforms: [.macOS(.v14)]`) | Package platform | Matches app minimum |
| Framework | Foundation | `Date`, `Calendar`, `TimeZone` | Only import in `Sources/` |
| Tests | Swift Testing (Xcode 16+) | `@Test`, parameterized tests, `#expect` | XCTest not needed |
| Lint | `swift-format` (bundled with Xcode) | Existing `.swift-format` at repo root | 4 spaces, 120 columns; `AllPublicDeclarationsHaveDocumentation` is off, so `///` doc comments on all non-private types and functions (tech steering) are checked by review |
| Dev tool | JavaScriptCore `jsc` helper at `/System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc` (not on `PATH`) | Fixture capture from the original | Not part of the build or CI; script formatted with the repo's Prettier config |

## File Structure Plan

### Directory Structure

```text
Packages/TimePhraseEngine/
├── Package.swift                           # Library product TimePhraseEngine, test target with Fixtures resources, macOS 14
├── Sources/TimePhraseEngine/
│   ├── PhraseEngine.swift                  # Public facade: phrase(for:calendar:variant:using:), seed variant, minuteSeed(for:)
│   ├── PhraseError.swift                   # Public error: unknownVariant
│   ├── VariantID.swift                     # Public stable identifier (raw string = original code)
│   ├── VariantInfo.swift                   # Public catalog entry: id, displayName, samplePhrase
│   ├── VariantCatalog.swift                # Public ordered catalog + lookup; internal definition registry
│   ├── SeededRandomNumberGenerator.swift   # Public SplitMix64 generator
│   ├── WallClockTime.swift                 # Hour/minute extraction from Date + Calendar, "HH:mm" key
│   ├── FuzzyFactor.swift                   # before / exact / after
│   ├── FuzzyTime.swift                     # Rounding, fuzzy factor, rollover, 12-hour index
│   ├── PhraseTemplate.swift                # Parsed {{ p }} {{ m }} {{ h }} template and rendering
│   ├── TemplateRule.swift                  # Condition + template, first-match selection
│   ├── PrepositionTable.swift              # Softening-word lists per fuzzy factor
│   ├── MinuteWordOverride.swift            # Hour-index-dependent minute table (de5)
│   ├── VariantDefinition.swift             # Complete data of one variant
│   ├── PhraseComposer.swift                # Shared algorithm: resolve → choose → render → normalize; possiblePhrases
│   └── Variants/
│       ├── GermanRegional.swift            # de  (Deutsch, regional)
│       ├── GermanStandard.swift            # de2 (Deutsch, standard)
│       ├── Schwaebisch.swift               # de3
│       ├── Schwizzerduetsch.swift          # de4
│       ├── Platt.swift                     # de5
│       ├── BernerSchwizzerduetsch.swift    # de6
│       └── Hessisch.swift                  # de7
├── Tests/TimePhraseEngineTests/
│   ├── WallClockTimeTests.swift
│   ├── FuzzyTimeTests.swift
│   ├── PhraseTemplateTests.swift
│   ├── TemplateRuleTests.swift
│   ├── PrepositionTableTests.swift
│   ├── SeededRandomNumberGeneratorTests.swift
│   ├── PhraseComposerTests.swift           # Choice semantics, draw counts, normalization, de5/de7 rules
│   ├── VariantDefinitionValidationTests.swift # Structural completeness of all 7 definitions
│   ├── VariantCatalogTests.swift           # Order, ids, names, samples, lookup
│   ├── PhraseEngineTests.swift             # Public API: time zones, seconds, unknown variant, determinism, concurrency
│   ├── ReferenceFidelityTests.swift        # 1440 minutes × 7 variants vs. fixtures, through the catalog and public API
│   ├── Variants/
│   │   └── <VariantName>Tests.swift        # One per variant file: quirk spot checks + fidelity of that definition alone
│   ├── Support/
│   │   ├── ReferenceFixture.swift          # Fixture model, loader from Bundle.module, shared definition-vs-fixture check
│   │   └── CountingRandomNumberGenerator.swift # Wraps a generator and counts next() calls
│   └── Fixtures/
│       └── de.json, de2.json … de7.json    # Captured original output per minute
└── Tools/
    └── capture-reference.js                # Dev-time jsc script producing Fixtures/*.json from original/
```

### Modified Files

- `.github/workflows/build-main.yml` — add a separate step that runs `swift test --package-path Packages/TimePhraseEngine` when that package exists. The existing root `Package.swift` / Xcode branch only covers the app and would skip the engine.
- `.swift-format` — unchanged; reused for linting. `README.md` is left to the app spec.

## System Flows

```mermaid
flowchart TD
    Start[phrase request] --> Lookup{variant known}
    Lookup -- no --> Err[throw unknownVariant]
    Lookup -- yes --> Wall[WallClockTime from date and calendar]
    Wall --> Special{special case for HH mm}
    Special -- yes --> Fixed[return fixed phrase]
    Special -- no --> Fuzzy[FuzzyTime with variant threshold]
    Fuzzy --> Select[first matching TemplateRule]
    Select --> HasP{template has p}
    HasP -- no --> Render[render m and h]
    HasP -- yes --> Factor{fuzzy factor}
    Factor -- before or after --> Pick1[pick one from list]
    Factor -- exact --> Pick2[pick one from list then pick between empty and it]
    Pick1 --> Render
    Pick2 --> Render
    Render --> Normalize[collapse whitespace and trim]
    Normalize --> Done[return phrase]
```

Key decisions:

- The special-case lookup uses the real wall-clock `HH:mm`, not the rounded time, exactly as the original.
- The random source is consumed only on the `template has p` branch: one draw for `before`/`after`, two draws for `exact` (first the list, then `['', choice]`).

## Requirements Traceability

| Requirement | Summary | Components | Interfaces | Flows |
| --- | --- | --- | --- | --- |
| 1.1 | Five-minute rounding, 60 → 0 | FuzzyTime | `FuzzyTime.init(wallClock:rolloverThreshold:)`, `displayedMinute` | Fuzzy |
| 1.2 | Remainder 1–2 → after | FuzzyTime, FuzzyFactor | `fuzzyFactor` | Fuzzy |
| 1.3 | Remainder 3–4 → before | FuzzyTime, FuzzyFactor | `fuzzyFactor` | Fuzzy |
| 1.4 | Remainder 0 → exact | FuzzyTime, FuzzyFactor | `fuzzyFactor` | Fuzzy |
| 1.5 | Hour rollover past threshold, 23 → 0 | FuzzyTime | `hourIndex` | Fuzzy |
| 1.6 | Thresholds 12 (de, de3) / 22 (others) | VariantDefinition, variant files | `rolloverThreshold` | Fuzzy |
| 1.7 | 12-hour index, 0 = twelve | FuzzyTime, VariantDefinition | `hourIndex`, `hourWords[0]` | Render |
| 1.8 | Seconds ignored | WallClockTime | `WallClockTime.init(date:calendar:)` | Wall |
| 2.1 | Wall clock in supplied calendar/time zone | WallClockTime, PhraseEngine | `Calendar.dateComponents(in:from:)` | Wall |
| 2.2 | No ambient clock/time zone | PhraseEngine, all sources | Allowed Dependencies rule | — |
| 2.3 | Same inputs + same seed → same phrase | PhraseEngine, SeededRandomNumberGenerator | `phrase(…, seed:)` | — |
| 2.4 | Caller random source + seeded source | PhraseEngine, SeededRandomNumberGenerator | `using: inout some RandomNumberGenerator`, `init(seed:)` | Pick1, Pick2 |
| 2.5 | Concurrency-safe, no shared mutable state | All types | `Sendable` value types, `static let` data | — |
| 3.1 | Special case by real `HH:mm` | PhraseComposer, VariantDefinition | `specialCases: [WallClockTime: String]` | Special |
| 3.2 | On-the-hour pattern for minute 0 | TemplateRule, variant files | `TemplateRule(displayedMinutes: [0])` | Select |
| 3.3 | Regular pattern otherwise | TemplateRule, PhraseTemplate | catch-all rule | Select, Render |
| 3.4 | Verbatim words and punctuation | Variant files, ReferenceFidelityTests | fixtures | — |
| 3.5 | Collapse whitespace runs, trim | PhraseComposer | `normalizeWhitespace` | Normalize |
| 3.6 | Non-empty phrase every minute | PhraseComposer, VariantDefinitionValidationTests | — | — |
| 4.1 | Uniform pick for before/after | PhraseComposer, PrepositionTable | `words(for:)` | Pick1 |
| 4.2 | Two-step pick for exact | PhraseComposer | `PrepositionChoice.twoStage` | Pick2 |
| 4.3 | Keep duplicates and empty entries | PrepositionTable, variant files | ordered `[String]` | — |
| 4.4 | No draw without `{{ p }}` | PhraseComposer, PhraseTemplate | `containsPreposition` | HasP |
| 4.5 | Only original-possible phrases | PhraseComposer, ReferenceFidelityTests | `possiblePhrases` | — |
| 5.1 | Full tables for 7 variants | Variant files, VariantDefinition | `VariantDefinition` fields | — |
| 5.2 | Special cases at any minute | VariantDefinition | `specialCases` keyed by `WallClockTime` | Special |
| 5.3 | de5 vowel/consonant minute table | MinuteWordOverride, Platt | `minuteWordOverrides` | Render |
| 5.4 | de7 rule-ordered templates | TemplateRule, Hessisch | `templateRules` | Select |
| 5.5 | Unknown variant reported | PhraseEngine, PhraseError | `throws(PhraseError)` | Lookup |
| 6.1 | Catalog in original order | VariantCatalog | `VariantCatalog.all` | — |
| 6.2 | Stable ids = original codes | VariantID, VariantCatalog | `VariantID.rawValue` | — |
| 6.3 | Display names and samples verbatim | VariantInfo, variant files | `displayName`, `samplePhrase` | — |
| 6.4 | Lookup by id, nil for unknown | VariantCatalog | `info(for:)` | — |
| 6.5 | Every catalog id usable for phrases | VariantCatalog, PhraseEngine | registry | Lookup |
| 7.1 | 1440 × 7 checked against original set | ReferenceFidelityTests, fixtures | `ReferenceFixture` | — |
| 7.2 | Every original phrase producible | ReferenceFidelityTests | `possiblePhrases`, seeded sampling | — |
| 7.3 | Tests offline, no `original/` | Fixtures as test resources | `Bundle.module` | — |
| 7.4 | Deterministic test runs | All tests | fixed seeds | — |

## Components and Interfaces

| Component | Domain/Layer | Intent | Req Coverage | Key Dependencies | Contracts |
| --- | --- | --- | --- | --- | --- |
| PhraseEngine | Public facade | Phrase for date + calendar + variant + random source | 2.1–2.5, 5.5, 6.5 | VariantCatalog (P0), PhraseComposer (P0), WallClockTime (P0) | Service |
| VariantCatalog | Public catalog | Ordered variant metadata and internal definition registry | 6.1–6.5, 5.1 | Variant files (P0) | Service, State |
| VariantID, VariantInfo, PhraseError | Public values | Identifier, catalog entry, error | 5.5, 6.2–6.4 | — | State |
| SeededRandomNumberGenerator | Public utility | Reproducible random source | 2.3, 2.4, 7.4 | — | Service |
| WallClockTime | Time model | Hour/minute in the supplied calendar | 1.8, 2.1, 3.1 | Foundation (P0) | State |
| FuzzyTime, FuzzyFactor | Time model | Rounding, factor, rollover | 1.1–1.7 | WallClockTime (P0) | State |
| VariantDefinition (+ PhraseTemplate, TemplateRule, PrepositionTable, MinuteWordOverride) | Variant data model | Declarative description of a variant | 1.6, 3.2, 3.3, 4.3, 5.1–5.4 | — | State |
| Variant files | Variant data | The 7 re-authored definitions | 3.4, 5.1–5.4, 6.3 | VariantDefinition (P0) | State |
| PhraseComposer | Composition | Shared algorithm and outcome enumeration | 3.1–3.6, 4.1–4.5 | FuzzyTime (P0), VariantDefinition (P0) | Service |
| Reference fixtures + capture script | Verification | Golden data from the original | 7.1–7.4, 3.4, 4.5 | `jsc`, `original/` (dev-time only) | Batch |

### Public Surface

#### PhraseEngine

| Field | Detail |
| --- | --- |
| Intent | The only API for producing phrases |
| Requirements | 2.1, 2.2, 2.3, 2.4, 2.5, 5.5, 6.5 |

**Responsibilities & Constraints**

- Resolves the `VariantDefinition` via `VariantCatalog`; throws `PhraseError.unknownVariant` if absent.
- Builds `WallClockTime` from the supplied `date` and `calendar` (using `calendar.timeZone`), then delegates to `PhraseComposer`.
- Stateless: a caseless `enum` namespace; no stored or static mutable state.

**Dependencies**

- Inbound: `desktop-overlay-app` — phrase per minute (P0)
- Outbound: VariantCatalog — definition lookup (P0); PhraseComposer — composition (P0); WallClockTime — time extraction (P0)
- External: Foundation `Calendar` (P0)

**Contracts**: Service [x] / API [ ] / Event [ ] / Batch [ ] / State [ ]

##### Service Interface

```swift
public enum PhraseEngine {
    /// Phrase for the wall-clock minute of `date` in `calendar.timeZone`.
    public static func phrase(
        for date: Date,
        calendar: Calendar,
        variant: VariantID,
        using generator: inout some RandomNumberGenerator
    ) throws(PhraseError) -> String

    /// Convenience: creates a `SeededRandomNumberGenerator(seed:)` and calls the generic overload.
    public static func phrase(
        for date: Date,
        calendar: Calendar,
        variant: VariantID,
        seed: UInt64
    ) throws(PhraseError) -> String

    /// Seed that is equal for all dates within the same absolute minute
    /// (whole minutes since 1970-01-01T00:00:00Z, floor for negative values, as UInt64 bit pattern).
    /// Time-zone independent, so all screens and redraws within one minute get the same phrase.
    public static func minuteSeed(for date: Date) -> UInt64
}
```

- Preconditions: none; any `Date` and any `Calendar` are accepted.
- Postconditions: returns a non-empty, whitespace-normalized phrase that the original can produce for the variant and wall-clock minute; consumes 0, 1 or 2 values from `generator` (see PhraseComposer).
- Invariants: never reads `Date()`, `Calendar.current`, `TimeZone.current` or `Locale.current`.

**Downstream usage (desktop-overlay-app)**: at each minute boundary call `PhraseEngine.phrase(for: now, calendar: calendar, variant: selectedID, seed: PhraseEngine.minuteSeed(for: now))`. Redraws within the same minute and every screen get the same phrase; a new minute gets a new random choice.

#### VariantCatalog, VariantID, VariantInfo, PhraseError

| Field | Detail |
| --- | --- |
| Intent | Stable variant identity and metadata for the settings list |
| Requirements | 5.1, 5.5, 6.1, 6.2, 6.3, 6.4, 6.5 |

**Responsibilities & Constraints**

- `VariantCatalog.all` lists exactly the 7 variants in the order `de`, `de2`, `de7`, `de5`, `de3`, `de4`, `de6`.
- The internal registry maps every catalog `VariantID` to its `VariantDefinition`; catalog entries are derived from definitions (`definition.info`), so catalog and phrase support cannot diverge (6.5).
- Identifiers are raw strings equal to the original codes and never change (6.2); `VariantID` is `Codable` so the app can persist it.

**Contracts**: Service [x] / API [ ] / Event [ ] / Batch [ ] / State [x]

##### Service Interface

```swift
public struct VariantID: RawRepresentable, Hashable, Codable, Sendable, CustomStringConvertible {
    public let rawValue: String
    public init(rawValue: String)              // non-failable; unknown ids are reported at use
    public static let de: VariantID            // "de"  regional
    public static let de2: VariantID           // "de2" standard
    public static let de3: VariantID           // "de3" Schwäbisch
    public static let de4: VariantID           // "de4" Schwizzerdüütsch
    public static let de5: VariantID           // "de5" Platt
    public static let de6: VariantID           // "de6" Berner Schwizzerdüütsch
    public static let de7: VariantID           // "de7" Hessisch
}

public struct VariantInfo: Hashable, Sendable, Identifiable {
    public let id: VariantID
    public let displayName: String             // verbatim from the original language list
    public let samplePhrase: String            // verbatim from the original language list
}

public enum VariantCatalog {
    /// All variants in the original's list order.
    public static let all: [VariantInfo]
    /// Entry for `id`, or nil if the engine does not know it.
    public static func info(for id: VariantID) -> VariantInfo?
    /// Internal: definition registry used by PhraseEngine.
    static func definition(for id: VariantID) -> VariantDefinition?
}

public enum PhraseError: Error, Equatable, Sendable {
    case unknownVariant(VariantID)
}
```

Catalog data (requirement 6.3):

| Order | `id` | `displayName` | `samplePhrase` |
| --- | --- | --- | --- |
| 1 | `de` | Deutsch (German) | Es ist dreiviertel zwölf. |
| 2 | `de2` | Deutsch (German) | Es ist viertel vor zwölf. |
| 3 | `de7` | Deutsch (German) - Hessisch | Jezz isses väddel vor zwelf. |
| 4 | `de5` | Deutsch (German) - Platt | Dat is viertel vör twölf. |
| 5 | `de3` | Deutsch (German) - Schwäbisch | 'S isch etz dreifirdl zwelfe. |
| 6 | `de4` | Deutsch (German) - Schwizzerdüütsch | S'isch viertel vor zwölfi. |
| 7 | `de6` | Deutsch (German) - Berner Schwizzerdüütsch | 'S isch viertu vor zwöufi. |

**Implementation Notes**

- Validation: `VariantCatalogTests` assert order, ids, names, samples, `info(for:)` for known and unknown ids, and that every catalog id resolves to a definition.
- Risks: `de` and `de2` share a display name (faithful to the original); the app distinguishes them by sample phrase.

#### SeededRandomNumberGenerator

| Field | Detail |
| --- | --- |
| Intent | Reproducible random source for tests and per-minute stability |
| Requirements | 2.3, 2.4, 7.4 |

**Contracts**: Service [x]

```swift
public struct SeededRandomNumberGenerator: RandomNumberGenerator, Sendable {
    public init(seed: UInt64)
    public mutating func next() -> UInt64      // SplitMix64
}
```

- Postconditions: two generators with equal seeds yield identical sequences.
- Implementation note: SplitMix64 (state += 0x9E3779B97F4A7C15; standard mix). Tests pin the first outputs for seed 0 against published SplitMix64 reference values.

### Time Model

#### WallClockTime

| Field | Detail |
| --- | --- |
| Intent | Wall-clock hour (0–23) and minute (0–59) of a date in a calendar's time zone |
| Requirements | 1.8, 2.1, 3.1, 5.2 |

**Contracts**: State [x]

```swift
struct WallClockTime: Hashable, Sendable {
    let hour: Int      // 0...23
    let minute: Int    // 0...59
    init(hour: Int, minute: Int)                 // used for special-case keys; precondition ranges in debug
    init(date: Date, calendar: Calendar)         // calendar.dateComponents(in: calendar.timeZone, from: date)
}
```

- Seconds and nanoseconds are discarded (1.8). If `dateComponents` ever returns nil hour or minute, the value 0 is used (no force unwrap; unreachable for Gregorian and other Foundation calendars).

#### FuzzyFactor and FuzzyTime

| Field | Detail |
| --- | --- |
| Intent | The original's `fuzzyTime` module |
| Requirements | 1.1, 1.2, 1.3, 1.4, 1.5, 1.7 |

**Contracts**: State [x]

```swift
enum FuzzyFactor: Int, Hashable, Sendable, CaseIterable {
    case before = -1, exact = 0, after = 1
}

struct FuzzyTime: Hashable, Sendable {
    let displayedMinute: Int     // 0, 5, ..., 55
    let fuzzyFactor: FuzzyFactor
    let hourIndex: Int           // 0...11; 0 means twelve
    init(wallClock: WallClockTime, rolloverThreshold: Int)
}
```

- `displayedMinute = (Int((Double(minute) / 5).rounded()) * 5) % 60` (equivalently integer arithmetic `((minute + 2) / 5 * 5) % 60`).
- `fuzzyFactor`: `minute % 5` → 1, 2 → `.after`; 3, 4 → `.before`; 0 → `.exact`.
- `hourIndex`: `h = minute > rolloverThreshold ? (hour + 1) % 24 : hour`; `hourIndex = h % 12`.

### Variant Data Model

#### VariantDefinition and parts

| Field | Detail |
| --- | --- |
| Intent | Complete declarative description of one variant |
| Requirements | 1.6, 3.2, 3.3, 4.3, 5.1, 5.2, 5.3, 5.4, 6.3 |

**Contracts**: State [x]

```swift
struct VariantDefinition: Sendable {
    let info: VariantInfo
    let rolloverThreshold: Int                       // 12 or 22
    let hourWords: [String]                          // exactly 12, index 0 = twelve
    let minuteWords: [Int: String]                   // keys 5, 10, ..., 55
    let minuteWordOverrides: [MinuteWordOverride]    // first match by hourIndex wins; empty for most variants
    let prepositions: PrepositionTable
    let specialCases: [WallClockTime: String]        // real wall-clock HH:mm → fixed phrase
    let templateRules: [TemplateRule]                // first match wins; last rule unconditional
}

struct MinuteWordOverride: Sendable {
    let hourIndices: Set<Int>                        // de5: [1, 8, 11]
    let minuteWords: [Int: String]
}

struct PrepositionTable: Sendable {
    let before: [String]                             // order, duplicates and "" preserved
    let exact: [String]
    let after: [String]
    func words(for factor: FuzzyFactor) -> [String]
}

struct TemplateRule: Sendable {
    let displayedMinutes: Set<Int>?                  // nil = any
    let fuzzyFactors: Set<FuzzyFactor>?              // nil = any
    let template: PhraseTemplate
    func matches(_ time: FuzzyTime) -> Bool          // all non-nil constraints hold
}

struct PhraseTemplate: Sendable, Equatable {
    enum Segment: Sendable, Equatable { case text(String), preposition, minutes, hour }
    let segments: [Segment]
    var containsPreposition: Bool { get }
    init(_ pattern: String)                          // parses "{{ p }}", "{{ m }}", "{{ h }}" with optional inner spaces
}
```

- `PhraseTemplate.init` is total: any `{{ x }}` with an unknown token stays literal text; `VariantDefinitionValidationTests` assert no variant template contains leftover `{{`.
- Standard template rules (all variants except `de7`): `[TemplateRule(displayedMinutes: [0], fuzzyFactors: nil, onTheHour), TemplateRule(nil, nil, regular)]`.
- `de7` rules, in order: `([0], [.exact]) → exact on-the-hour`, `([0], nil) → on-the-hour`, `(nil, [.after]) → erum`, `(nil, [.before]) → glaasch`, `([20, 50], nil) → alleweil`, `(nil, nil) → jezz`.
- `de5` overrides: `[MinuteWordOverride(hourIndices: [1, 8, 11], minuteWords: vowel table)]`; base `minuteWords` is the consonant table.

#### Variant files

| Field | Detail |
| --- | --- |
| Intent | Re-authored data for `de` … `de7` |
| Requirements | 1.6, 3.4, 5.1, 5.2, 5.3, 5.4, 6.3 |

- Each file declares `extension VariantDefinition { static let <name>: VariantDefinition }` (e.g. `.germanStandard`).
- Text is re-typed from the behavior reference, verbatim including quirks (see Supporting References); assets are never copied.
- Each variant file has a matching `Tests/TimePhraseEngineTests/Variants/<VariantName>Tests.swift` that compares `PhraseComposer.possiblePhrases` of that definition with its fixture for all 1440 minutes (via the shared check in `Support/ReferenceFixture.swift`) and spot-checks its quirks. Variant files and their tests can therefore be written independently before the catalog registers them.
- `VariantDefinitionValidationTests` check per definition: 12 hour words; minute keys exactly 5…55 step 5 in base and every override; all preposition lists non-empty; last template rule unconditional; templates contain no leftover `{{`; special-case keys within range; non-empty special-case texts; special-case texts equal `PhraseComposer.normalizeWhitespace(text)`; info id matches registry key.

### Composition

#### PhraseComposer

| Field | Detail |
| --- | --- |
| Intent | Apply the original's `clock.toHtmlString` algorithm to a definition and a wall-clock time |
| Requirements | 3.1, 3.2, 3.3, 3.5, 3.6, 4.1, 4.2, 4.4, 4.5 |

**Contracts**: Service [x]

```swift
enum PrepositionChoice: Sendable, Equatable {
    case none                    // template has no {{ p }}: no draw
    case single([String])        // before / after: one uniform draw
    case twoStage([String])      // exact: uniform draw from list, then uniform draw from ["", choice]
}

enum ResolvedPhrase: Sendable, Equatable {
    case fixed(String)
    case composed(template: PhraseTemplate, minuteWords: String, hourWord: String, choice: PrepositionChoice)
}

enum PhraseComposer {
    static func resolve(_ definition: VariantDefinition, at time: WallClockTime) -> ResolvedPhrase
    static func phrase(
        _ definition: VariantDefinition, at time: WallClockTime, using generator: inout some RandomNumberGenerator
    ) -> String
    /// All outcomes of `phrase` for this minute, independent of randomness (test support and fidelity proof).
    static func possiblePhrases(_ definition: VariantDefinition, at time: WallClockTime) -> Set<String>
    static func normalizeWhitespace(_ text: String) -> String
}
```

- `resolve`: special case for `time` → `.fixed`; else `FuzzyTime(wallClock:rolloverThreshold:)`, first matching rule, minute words from the first override containing `hourIndex` else base table (empty string when the displayed minute is 0 or missing; a rule never selects a `{{ m }}` template at minute 0 in the shipped data, which the fidelity tests prove), hour word `hourWords[hourIndex]`, choice per `containsPreposition` and factor.
- Draws use `Int.random(in: 0..<count, using: &generator)`: `.single` one draw; `.twoStage` first index into the list, then index into `["", chosen]`.
- Rendering replaces segments in order and applies `normalizeWhitespace` (collapse every run of Unicode whitespace, including tab, to one space; trim both ends). Fixed phrases are returned unchanged.
- `possiblePhrases`: `.fixed` → one element; `.single(list)` → rendered for each distinct entry; `.twoStage(list)` → rendered for each distinct entry plus `""`; `.none` → one element.
- Postcondition: result is non-empty (all templates contain literal text).

### Verification

#### Reference fixtures and capture script

| Field | Detail |
| --- | --- |
| Intent | Independent oracle of the original's output for every minute |
| Requirements | 3.4, 4.5, 7.1, 7.2, 7.3, 7.4 |

**Contracts**: Batch [x]

- Trigger: run manually once by a developer: `/System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc Packages/TimePhraseEngine/Tools/capture-reference.js -- <path to main_deN.js> <variant id>`; output redirected to `Tests/TimePhraseEngineTests/Fixtures/<id>.json`. Variant file mapping: `de` → `main_de1.js`, `de2` → `main_de2.js`, …, `de7` → `main_de7.js` (never the `_V1` copies).
- Input / validation: stubs `document` (elements record `innerHTML`; `cookie` empty), `setInterval` (captures the redraw callback), `Date` (controlled time on 2024-01-01), `Math.random` (scripted values). Evaluates the file, then for each minute 00:00–23:59: switch to a different minute and redraw (forces `isStale`), switch to the target minute and redraw once per scripted pair — first draw `(k + 0.5) / 60` for k = 0…59, second draw 0.25 and 0.75, further draws 0. Takes the text of the `whiteImpactBackground` span, strips tags, collapses whitespace, trims.
- Output: JSON `{ "variant": "<id>", "phrases": { "HH:mm": ["sorted", "unique", "phrases"] } }` with exactly 1440 keys. UTF-8, sorted keys.
- Idempotency & recovery: deterministic; rerunning yields identical files. Fixtures are committed; the script and `original/` are never needed by `swift test`.

## Data Models

### Domain Model

- Aggregate: `VariantDefinition` (immutable value, registered once in `VariantCatalog`).
- Value objects: `VariantID`, `VariantInfo`, `WallClockTime`, `FuzzyTime`, `FuzzyFactor`, `PhraseTemplate`, `TemplateRule`, `PrepositionTable`, `MinuteWordOverride`.
- Invariants: 12 hour words; minute keys 5…55 in every minute table; non-empty preposition lists; last template rule unconditional; catalog ids unique and equal to registry keys.

### Data Contracts & Integration

- Persistence contract for the app: `VariantID` encodes as a single JSON/plist string equal to `rawValue` (single-value container), so `UserDefaults` values written by the app stay readable.
- Fixture format: see Reference fixtures above; decoded in tests by `ReferenceFixture: Decodable`.

## Error Handling

### Error Strategy

- The only runtime error is `PhraseError.unknownVariant(VariantID)` from `PhraseEngine.phrase` (typed throws). `VariantCatalog.info(for:)` returns nil for unknown ids. The app decides the fallback (e.g. reset to a default).
- Data defects (missing words, malformed templates) are prevented by validation and fidelity tests, not by runtime errors; the composer degrades to empty words rather than trapping. No force unwraps, `try!` or `fatalError` in sources.

### Monitoring

- None; the engine is a pure library without logging.

## Testing Strategy

All tests use Swift Testing, run with `swift test --package-path Packages/TimePhraseEngine`, and are deterministic (fixed seeds, fixed dates, fixed time zones).

### Unit Tests

- `FuzzyTimeTests`: parameterized over all 60 minutes for displayed minute and factor (1.1–1.4); rollover at minute 12/13 and 22/23 for thresholds 12 and 22, hour 23 → index 0, hours 0 and 12 → index 0 (1.5–1.7).
- `WallClockTimeTests`: same `Date` in `UTC`, `Europe/Berlin`, `America/Los_Angeles` yields the respective local hour; seconds 59.999 ignored; a Berlin DST transition day (2024-03-31 and 2024-10-27) maps to the local wall clock (1.8, 2.1).
- `PhraseTemplateTests` / `TemplateRuleTests`: parsing with and without inner spaces, unknown tokens stay literal, `containsPreposition`; rule matching with nil and non-nil constraints; `de7` rule order for minutes 0, 2, 3, 20, 25 (5.4).
- `PhraseComposerTests`: special case wins over template (3.1); empty preposition yields "Es ist halb vier." without double space and `de7` tab is collapsed (3.5); `de5` uses vowel table for displayed hours 1, 8, 11 (5.3); a `CountingRandomNumberGenerator` sees 0 draws for fixed phrases and `de7` "erum"/"glaasch"/"alleweil" minutes, 1 draw for `before`/`after`, 2 draws for `exact` (4.1, 4.2, 4.4); `possiblePhrases` for `de3` exact includes "etz" and empty variant (4.3).
- `SeededRandomNumberGeneratorTests`: equal seeds → equal sequences; SplitMix64 reference values (2.3, 2.4).

### Integration Tests

- `PhraseEngineTests`: unknown id throws `.unknownVariant` (5.5); every `VariantCatalog.all` id produces a phrase (6.5); same inputs and seed → same phrase, `minuteSeed` equal within a minute and different across minutes (2.3); calling `phrase` concurrently from a `TaskGroup` with independent generators produces only fixture-valid phrases (2.5).
- `VariantCatalogTests`: order, ids, display names, sample phrases, lookup (6.1–6.4).
- `VariantDefinitionValidationTests`: structural invariants of all 7 definitions (5.1, 3.6).

### Fidelity Tests (end-to-end against the original)

- `ReferenceFidelityTests`, parameterized over the 7 variants:
    - For each of the 1440 minutes, `PhraseComposer.possiblePhrases` equals the fixture set exactly (3.4, 4.5, 7.1, 7.2).
    - For each minute, `PhraseEngine.phrase` with seeds `0..<64` (via `SeededRandomNumberGenerator`) returns only fixture phrases, and, sampled per minute with seeds `0..<256`, covers every fixture phrase (7.2). Fixed seeds make the outcome identical on every run (7.4).
    - Fixtures load from `Bundle.module`; no file access outside the package (7.3).

### Performance

- One phrase request performs a dictionary lookup, constant arithmetic and at most two random draws; target well under 1 ms. The full fidelity suite should finish in under 30 s on Apple silicon.

## Supporting References

### Variant quirks to preserve verbatim

| Variant | Quirk |
| --- | --- |
| `de` | Threshold 12; minute words "viertel", "zehn vor halb", "zehn nach halb", "dreiviertel" |
| `de3` | Threshold 12; templates start with lowercase `'s isch`; exact list `etz, etz, etz, ""`; on-the-hour without "Uhr" |
| `de4` | Special cases only for midnight, "Z'Nüünizyt." (08:58–09:02), "Viertel ab chueche." (09:13–09:17) and "Z'Vierizyt" (15:58–16:02, no period); no 12:00 or one-o'clock cases; 00:00 "Hippie gschpängschtli zyt."; minute 25 "füüf for halbi" |
| `de5` | Exact list `[""]`; 00:00 "Dat is genau Middernacht" without period; "Glieks ia dat Klock een." and "Dat ist kört na een." as written; on-the-hour "Dat is {{ p }} Klock {{ h }}." |
| `de6` | Special cases for Znüni (08:58–09:02), "Viertu ab Nüüni." (09:13–09:17), Zmittag (11:58–12:02), Zvieri (15:58–16:02, no period); 00:00 "Hippigschpängschtlizyt."; the Znacht entries are commented out in the reference and are not active |
| `de7` | Six templates; acute accent `´` in "S´iss"; exact on-the-hour template contains a tab and the spelling "schlach"; special cases differ per minute (00:58 "S´iss glaach oons.", 12:59 "Glei isses oons.") |
