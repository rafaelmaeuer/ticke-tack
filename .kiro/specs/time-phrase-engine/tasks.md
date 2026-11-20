# Implementation Plan

- [x] 1. Foundation: package, CI, reference fixtures and test support
- [x] 1.1 Set up the engine package and run its tests in CI
    - Create the local engine package for macOS 14 in Swift 6 language mode with one library product and one test target (no resource declaration yet)
    - Add a minimal placeholder source and one Swift Testing smoke test so the package builds and tests run
    - Reuse the existing root swift-format configuration unchanged
    - Add a separate CI step that runs the engine tests with the package path whenever the engine package exists, independent of the app build step
    - Done when the engine test command runs green locally, strict swift-format lint reports no findings for the package, and the CI workflow contains the engine test step
    - _Requirements: 7.3_

- [x] 1.2 Capture the original's phrases as golden fixtures
    - Write the dev-time capture script that evaluates one original variant file under the JavaScriptCore helper (full path from the design, it is not on the shell path) with stubbed document, timer, date and random source, as specified in the design
    - Enumerate the random draws on the grid from the design so every softening-word outcome is recorded; collapse whitespace and strip markup from each captured phrase
    - Requires the gitignored original app folder locally; it is read only by this script, and only the files `main_de1.js` to `main_de7.js` (never the `_V1` copies) are used
    - Run it for all 7 variants (`de` from `main_de1.js` through `de7` from `main_de7.js`), store one fixture per variant in the test fixtures folder, and declare that folder as a bundled test resource
    - Done when 7 fixture files exist with exactly 1440 minute keys and non-empty sorted phrase sets each, rerunning the script produces byte-identical files, the script passes the repository Prettier check, and the package still builds
    - _Requirements: 3.4, 7.1, 7.3, 7.4_

- [x] 1.3 Build the fixture loader and the counting random source
    - Add the fixture model and a loader that reads a variant's fixture from the test bundle
    - Add a counting random source that wraps another random source and reports how many values were drawn
    - Done when a test loads every fixture through the loader (1440 entries each) and a test shows the counting source reports the exact number of draws
    - _Requirements: 4.4, 7.1, 7.3_

- [x] 2. Core value types
- [x] 2.1 (P) Implement the wall-clock and fuzzy time model
    - Test first: the same instant in UTC, Berlin and Los Angeles gives the local hour; seconds are ignored; Berlin DST change days map to local wall-clock time
    - Test first: all 60 minutes give the expected displayed minute and fuzzy factor; rollover past thresholds 12 and 22; hour 23 rolls to the twelve index; hours 0 and 12 map to the twelve index
    - Extract hour and minute from the supplied date in the supplied calendar's time zone without reading ambient clock or time zone; covers the fuzzy factor type as well
    - Done when the wall-clock and fuzzy time tests pass for every listed case
    - _Boundary: WallClockTime, FuzzyTime, FuzzyFactor_
    - _Requirements: 1.1, 1.2, 1.3, 1.4, 1.5, 1.7, 1.8, 2.1, 2.2_

- [x] 2.2 (P) Implement the seeded random generator
    - Test first: equal seeds give equal sequences; the first outputs for seed 0 equal published SplitMix64 reference values
    - Implement the public seeded generator conforming to the standard random-number-generator protocol, with doc comments on its public API
    - Done when the generator tests pass and the generator is usable with standard library random APIs
    - _Boundary: SeededRandomNumberGenerator_
    - _Requirements: 2.3, 2.4, 7.4_

- [x] 2.3 (P) Implement phrase templates
    - Test first: parsing of preposition, minute and hour placeholders with and without inner spaces; unknown placeholders stay literal; detection of whether a template contains the preposition placeholder
    - Implement parsing into literal and placeholder segments and rendering with supplied words
    - Done when the template tests pass, including a template containing a tab character
    - _Boundary: PhraseTemplate_
    - _Requirements: 3.2, 3.3, 4.4_

- [x] 2.4 (P) Implement the public identity types
    - Test first: variant identifiers keep their raw code, encode and decode as a single string, and offer constants for the 7 original codes; the unknown-variant error carries the identifier
    - Implement the variant identifier, the catalog entry with display name and sample phrase, and the phrase error, with doc comments on all public API
    - Done when the identity tests pass and all three types are public and concurrency-safe
    - _Boundary: VariantID, VariantInfo, PhraseError_
    - _Requirements: 5.5, 6.2, 6.3_

- [x] 3. Variant data model and composition
- [x] 3.1 Implement the variant definition model
    - Test first (template rule, softening-word table and definition tests): template rules match by displayed minute and fuzzy factor with absent constraints meaning any; the first matching rule wins; minute-word overrides apply only to their hour indices; softening-word lists keep order, duplicates and empty entries
    - Implement the variant definition with hour words, minute words, minute-word overrides, softening-word table, special cases by wall-clock time, rollover threshold and ordered template rules
    - Done when the rule, override and table tests pass using small hand-written definitions
    - _Depends: 2.1, 2.3, 2.4_
    - _Requirements: 1.6, 4.3, 5.2, 5.3, 5.4_

- [x] 3.2 Implement the phrase composer
    - Test first with small hand-written definitions: a special case wins over templates; minute 0 selects the on-the-hour rule; an empty softening word leaves no double space and a tab collapses to one space; before and after draw once, exact draws twice, templates without the softening word draw nothing (counting random source)
    - Test first: possible phrases list every distinct list entry, plus the empty choice for exact times
    - Implement resolution, the one-step and two-step softening-word choice, rendering, whitespace normalization and possible-phrase enumeration
    - Done when the composer tests pass and every composed phrase in them is non-empty
    - _Depends: 1.3, 2.2_
    - _Requirements: 3.1, 3.2, 3.3, 3.5, 3.6, 4.1, 4.2, 4.4, 4.5_

- [x] 3.3 Add the shared definition-versus-fixture check
    - Add a test helper that compares, for all 1440 minutes, the composer's possible phrases of one variant definition with that variant's fixture and reports every differing minute with expected and actual sets
    - Done when a test shows the helper reports a deliberately wrong hand-written definition with the differing minutes listed, and reports nothing when expected and actual agree
    - _Requirements: 4.5, 7.1, 7.2_

- [x] 4. Re-authored variant data
- [x] 4.1 (P) Author the regional and standard German variants
    - Re-type hour words, minute expressions, softening words, special cases and templates of `de` (threshold 12) and `de2` (threshold 22) from the behavior reference, with display names and sample phrases from the original language list
    - Test first: spot checks such as `de` 11:45 "dreiviertel zwölf", `de2` 11:45 "viertel vor zwölf" and 12:00 "Es ist Mittag."; fidelity of each definition against its fixture through the shared check
    - Done when both variant test files pass with no differing minute against the fixtures
    - _Boundary: Variant files de and de2_
    - _Depends: 3.3_
    - _Requirements: 1.6, 3.4, 5.1, 6.3_

- [x] 4.2 (P) Author the Schwäbisch variant
    - Re-type `de3` data verbatim, including threshold 12, the lowercase sentence start, repeated "etz" entries and the on-the-hour template without "Uhr"
    - Test first: possible phrases at an exact time include "etz" and the empty choice; fidelity against its fixture
    - Done when the Schwäbisch test file passes with no differing minute
    - _Boundary: Variant file de3_
    - _Depends: 3.3_
    - _Requirements: 1.6, 3.4, 4.3, 5.1, 6.3_

- [x] 4.3 (P) Author the Schwizzerdüütsch and Berner Schwizzerdüütsch variants
    - Re-type `de4` verbatim with its special cases: midnight, "Z'Nüünizyt." 08:58 to 09:02, "Viertel ab chueche." 09:13 to 09:17 and "Z'Vierizyt" 15:58 to 16:02 without final period; no noon or one-o'clock cases
    - Re-type `de6` verbatim with its special cases: midnight, Znüni 08:58 to 09:02, "Viertu ab Nüüni." 09:13 to 09:17, Zmittag 11:58 to 12:02 and Zvieri 15:58 to 16:02 without final period; the commented-out Znacht entries stay inactive
    - Test first: spot checks for 09:15 and 16:00 in both variants and 12:00 in `de6`; fidelity of each definition against its fixture
    - Done when both variant test files pass with no differing minute
    - _Boundary: Variant files de4 and de6_
    - _Depends: 3.3_
    - _Requirements: 3.4, 5.1, 5.2, 6.3_

- [x] 4.4 (P) Author the Platt variant
    - Re-type `de5` data verbatim with the consonant minute table as base and the vowel minute table as override for displayed hours one, eight and eleven
    - Test first: minute 25 uses "half" before "een", "acht" and "ölben" and "halwi" otherwise; the exact softening list contains only the empty word; fidelity against its fixture
    - Done when the Platt test file passes with no differing minute
    - _Boundary: Variant file de5_
    - _Depends: 3.3_
    - _Requirements: 3.4, 5.1, 5.3, 6.3_

- [x] 4.5 (P) Author the Hessisch variant
    - Re-type `de7` data verbatim with its six templates as ordered rules (exact on-the-hour, on-the-hour, erum, glaasch, alleweil, jezz), keeping the tab and "schlach" in the exact on-the-hour template
    - Test first: template choice at wall-clock minutes :00, :01, :03, :06, :20 and :25 follows the rule order; no random draw for erum, glaasch and alleweil minutes; fidelity against its fixture
    - Done when the Hessisch test file passes with no differing minute
    - _Boundary: Variant file de7_
    - _Depends: 3.3_
    - _Requirements: 3.4, 4.4, 5.1, 5.4, 6.3_

- [x] 5. Integration: catalog and public facade
- [x] 5.1 Register all variants in the catalog
    - Test first: the catalog lists exactly 7 entries in the order `de`, `de2`, `de7`, `de5`, `de3`, `de4`, `de6` with the display names and sample phrases from the requirements; lookup returns the entry for known and nothing for unknown identifiers
    - Test first: structural validation of every registered definition (12 hour words, minute keys 5 to 55 in every table, non-empty softening lists, last template rule unconditional, no leftover placeholders, valid special-case times, special-case texts equal their whitespace-normalized form, catalog identifier equals definition identifier)
    - Implement the ordered catalog derived from the 7 definitions and the internal definition lookup, with doc comments on its public API
    - Done when the catalog and definition validation tests pass
    - _Depends: 4.1, 4.2, 4.3, 4.4, 4.5_
    - _Requirements: 3.6, 5.1, 6.1, 6.2, 6.3, 6.4, 6.5_

- [x] 5.2 Implement the public phrase facade
    - Test first: unknown identifier reports the unknown-variant error; every catalog identifier yields a phrase; same date, calendar, variant and seed give the same phrase; the minute seed is equal within one minute and differs between minutes; a non-UTC calendar yields the local-time phrase
    - Test first: calling the facade concurrently from a task group with independent seeded generators returns only fixture phrases
    - Implement the generic random-source entry point, the seed convenience and the minute seed helper, with doc comments on all public API
    - Done when the facade tests pass and a search of the engine sources' code lines (excluding comments) for `Date()`, `.current` and `Locale` returns no matches
    - _Depends: 5.1_
    - _Requirements: 2.1, 2.2, 2.3, 2.4, 2.5, 5.5, 6.5_

- [ ] 6. Validation: fidelity and quality gates
- [x] 6.1 Run the full fidelity suite through the public API
    - In the fidelity test file, for every catalog variant and all 1440 minutes, assert the possible phrases equal the fixture set
    - For every minute, assert phrases from a fixed range of seeds through the public facade are always in the fixture set and together cover every fixture phrase
    - Done when the complete engine test suite passes twice in a row with identical results and without the original app folder or network access
    - _Requirements: 3.4, 4.5, 7.1, 7.2, 7.3, 7.4_

- [ ] 6.2 Check the quality gates
    - Check-only gate: run strict swift-format lint, a warnings-free build in Swift 6 language mode, and a review that every non-private type and function has a `///` doc comment, as the tech steering requires (the lint configuration does not enforce this rule)
    - Done when lint and build report no findings and the review lists no undocumented non-private type or function; any finding goes back to the task that owns the file
    - _Requirements: 2.5, 6.2_

## Implementation Notes

- 1.1: placeholder `EnginePackage` (EnginePackage.swift + PackageSmokeTests.swift) exists only for the smoke test; remove both once the real public API lands (5.2).
- 1.2: fixtures are bundled with `.copy("Fixtures")` → load via `Bundle.module.url(forResource: id, withExtension: "json", subdirectory: "Fixtures")`; JSON is Prettier-formatted (pre-commit runs Prettier on JSON).
- 1.3: `ReferenceFixture.load(_:)` takes a String id; switch to `VariantID` once 2.4 lands. `CountingRandomNumberGenerator` is test-only (Tests/…/Support).
- 2.3: `PhraseTemplate.render(preposition:minutes:hour:)` keeps whitespace as-is; composer (3.2) must call render then `normalizeWhitespace`. Shipped templates only use p/m/h tokens.
- 3.1: lookups live on `VariantDefinition` (`specialCase(at:)`, `templateRule(for:)`, `minuteWord(forDisplayedMinute:hourIndex:)`, `hourWord(forHourIndex:)`); composer (3.2) must call them and map nil → "". de5 override = hourIndices [1, 8, 11] on displayed index.
- 3.2: composer draws once per phrase (JS draws per `{{ p }}` occurrence; identical since no shipped template repeats `{{ p }}`). `PhraseComposer.possiblePhrases` mirrors fixture phrase sets; missing rule/word degrades to ""/literal spacing — 5.1 validation must prevent it.
- 3.3: per-variant tests call `ReferenceFixture.load(.deX).expectMatches(definition)` (Support/ReferenceFixture.swift); report lists missing/unexpected phrases per minute.
- 4.1: variant files are `extension VariantDefinition { static let <name> }` in Sources/…/Variants/, tests in Tests/…/Variants/<Name>Tests.swift; data duplicated per file on purpose (independent variants).
- 5.1: `VariantCatalog.definition(for:)` (internal) is the facade lookup; `all` derives from the same definitions array.
- 5.2: placeholder EnginePackage + smoke test removed; PhraseEngineTests is the public-API smoke test. `minuteSeed` returns 0 for NaN/out-of-range dates (no trap).
- 6.1: ReferenceFidelityTests (seeds 0..<256 × 1440 × 7) takes ~17–19 s in debug; full suite ~20 s (design target 30 s).
