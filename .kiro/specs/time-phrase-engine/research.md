# Research & Design Decisions

## Summary

- **Feature**: `time-phrase-engine`
- **Discovery Scope**: New Feature (greenfield Swift package, no existing code in the repository)
- **Key Findings**:
    - All 7 German variant files share one algorithm (`fuzzyTime` + `clock`). The variants differ only in data, the hour-rollover threshold, an hour-dependent minute table (`de5`) and a rule-based template choice (`de7`). A data model with ordered template rules and minute-table overrides covers every variant without per-variant code.
    - The original renders through HTML, so whitespace runs (an empty preposition, a tab in a `de7` template) collapse to one space on screen. Whitespace normalization in the engine is therefore faithful, not a deviation.
    - The original's phrase output can be captured mechanically with the JavaScriptCore `jsc` helper shipped with macOS by stubbing `document`, `setInterval`, `Date` and `Math.random`. A probe confirmed this works for `de` and `de7`. This gives exhaustive golden fixtures without re-implementing the logic a second time in the tests.

## Research Log

### Original phrase algorithm (shared by all variants)

- **Context**: Requirements 1, 3 and 4 must match the original for every minute.
- **Sources Consulted**: `original/App/TICKE-TACK.app/Contents/Resources/html/js/main_de1.js` … `main_de7.js`, modules `fuzzyTime`, `clock` (`toHtmlString`, `getPreposition`, `pickOne`) and `timeInWords`. Diffed every file against `main_de2.js` with the `ADD_TEXT` arrays removed.
- **Findings**:
    - `getMinutes`: `Math.round(m / 5) * 5`, 60 → 0. `m / 5` never lands on `.5`, so rounding mode questions do not arise.
    - `getFuzzyFactor`: `m % 5` 1–2 → +1, 3–4 → −1, 0 → 0.
    - `getHours`: `r = h`; if `m > threshold`, `r = (h == 23) ? 0 : h + 1`; if `r > 11`, `r -= 12`. Threshold 12 in `de` (`main_de1.js`) and `de3`; 22 in `de2`, `de4`, `de5`, `de6`, `de7`.
    - `toHtmlString`: user-defined cases (out of scope) → `SPECIAL_CASES[HH:mm]` of the *real* wall-clock time → template. The template is `onTheHourTemplate` when the displayed minute is 0, otherwise `template` (except `de7`).
    - Placeholders `{{ p }}`, `{{ m }}`, `{{ h }}`; `getPreposition` is evaluated only when the template contains `{{ p }}`.
    - `getPreposition`: `p = pickOne(PREPOSITIONS[ff])`; if `ff == 0` the result is `pickOne(['', p])`, otherwise `p`. `pickOne` is `floor(Math.random() * n)`, uniform over list positions, so duplicate entries (`de3`: `['etz', 'etz', 'etz', '']`) weight the choice.
    - `draw()` calls `pickOne(ADD_TEXT)` after the phrase (out of scope; matters only for the capture tool's random sequence).
- **Implications**: One engine algorithm; variants are pure data plus two declarative rule hooks.

### Variant differences

- **Context**: The data model must cover all 7 variants.
- **Findings**:

    | Variant | Threshold | Minute table | Templates | Preposition lists (−1 / 0 / +1) | Special cases | Quirks |
    | --- | --- | --- | --- | --- | --- | --- |
    | `de` | 12 | single (viertel, dreiviertel, zehn vor halb) | standard pair | 2 / 4 / 2 | midnight, 00:58–01:02, 12:00, 12:58–13:02 | — |
    | `de2` | 22 | single (viertel nach/vor, zwanzig nach/vor) | standard pair | 2 / 4 / 2 | as `de` | — |
    | `de3` | 12 | single | standard pair, on-the-hour has no "Uhr" | 2 / 4 (3× "etz") / 1 | as `de` | duplicate entries |
    | `de4` | 22 | single | standard pair | 3 / 3 / 1 | midnight, 08:58–09:02, 09:13–09:17, 15:58–16:02 | no 12:00/ein-Uhr cases; "Z'Vierizyt" has no period |
    | `de5` | 22 | consonant table; vowel table for displayed hour 1, 8, 11 | standard pair, on-the-hour "Klock" | 3 / 1 (`''`) / 1 | as `de` | "Dat is genau Middernacht" has no period; typos "Glieks ia dat" kept |
    | `de6` | 22 | single | standard pair | 5 / 5 / 4 | midnight, 08:58–09:02, 09:13–09:17, 11:58–12:02, 15:58–16:02 | "Zyt für Zvieri" has no period |
    | `de7` | 22 | single | six templates chosen by rule | 1 / 3 (`grad`, `''`, `''`) / 1 (`''`) | as `de` but different texts | exact template contains a tab and "schlach" |

    - `de7` template rule order: minute 0 and ff 0 → `onTheHourTemplateExact`; minute 0 → `onTheHourTemplate`; ff +1 → `templateErum`; ff −1 → `templateGlaasch`; minute 20 or 50 → `templateAlleweil`; else `templateJezz`. Only `onTheHourTemplate` and `templateJezz` contain `{{ p }}`.
- **Implications**: Template choice is modeled as an ordered first-match rule list; minute words as a base table plus hour-index overrides; preposition lists keep order, duplicates and empty strings.

### Display names and sample phrases

- **Sources Consulted**: `plutil -p original/App/TICKE-TACK.app/Contents/Resources/TicketackLanguages.plist`.
- **Findings**: Entries 9–15 are the German variants in the order `de`, `de2`, `de7`, `de5`, `de3`, `de4`, `de6` (sorted by display name). `de` and `de2` share the display name "Deutsch (German)"; the sample phrase distinguishes them. Sample phrases are hand-written and do not always equal engine output (`de3` sample "'S isch etz dreifirdl zwelfe." vs. engine "'s isch etz dreifirdl zwelfe.").
- **Implications**: The catalog stores display names and sample phrases as static data, verbatim from the plist (requirement 6.3), instead of generating samples.

### Capturing reference behavior

- **Context**: Requirement 7 needs the set of phrases the original can produce for each of 1440 minutes × 7 variants, without the original present at test time.
- **Sources Consulted**: `/System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc` (present on macOS); probe script in the session scratchpad.
- **Findings**: Evaluating a variant file with stubbed `document` (elements record `innerHTML`), `setInterval` (captures the redraw callback), `Date` (returns a controlled time) and `Math.random` (returns scripted values) reproduces the phrase. Calling the captured callback after switching to a different minute forces `isStale()` to redraw. Probe output: `de` 11:45 → "Es ist jetzt dreiviertel zwölf."; `de7` 14:58 → "S´iss glaasch drai Uhr.".
- **Implications**: A dev-time capture script enumerates the random draws on a grid (first draw `(k + 0.5) / 60`, k = 0…59, covers list lengths 1–6; second draw 0.25 / 0.75) and writes per-variant JSON fixtures with whitespace collapsed. Fixtures are committed; tests never need `original/`. The fixtures are observed behavior, not copied files.

## Architecture Pattern Evaluation

| Option | Description | Strengths | Risks / Limitations | Notes |
| --- | --- | --- | --- | --- |
| Data-driven definitions + one composer | Each variant is a `VariantDefinition` value; one composer applies the shared algorithm | Matches the original's structure; new languages are data; easy exhaustive tests | Rule hooks must stay declarative | Selected |
| Protocol per variant (`VariantPhrasing`) | Each variant implements phrase building in code | Maximal flexibility | 7 near-identical implementations, drift risk, contradicts steering "variants are data" | Rejected |
| JSON resources loaded at runtime | Tables in bundled JSON files | Editable without recompiling | `Bundle.module` loading, decoding errors at runtime, failure paths for the app | Rejected for engine data; JSON kept for test fixtures only |
| Execute original JS via JavaScriptCore at runtime | Run the original code | Exact parity | Ships original code, JSC dependency, against steering | Rejected; JSC used only as a dev-time oracle |

## Design Decisions

### Decision: Variant data authored as Swift literals

- **Context**: Steering allows Swift or JSON; engine must be pure, `Sendable` and not fail at runtime.
- **Alternatives Considered**:
    1. Bundled JSON per variant, decoded on first use.
    2. Swift `static let` definitions per variant.
- **Selected Approach**: One Swift file per variant returning a `VariantDefinition`.
- **Rationale**: Compile-time checking, no resource loading or decode-error path, trivially `Sendable`.
- **Trade-offs**: Adding a language needs a rebuild (acceptable; languages ship with app releases).
- **Follow-up**: A validation test asserts structural completeness of every definition.

### Decision: Generalized template selection and minute-word overrides

- **Context**: `de7` chooses among six templates, `de5` switches minute tables by hour; the future `additional-languages` spec expects "multiple templates" and per-language rules.
- **Selected Approach**: `TemplateRule` (optional displayed-minute set, optional fuzzy-factor set, template), evaluated first match; the last rule must be unconditional. `MinuteWordOverride` (hour-index set, minute table) evaluated before the base table.
- **Rationale**: Generalizes the interface, keeps implementation small, avoids per-variant code.
- **Trade-offs**: Slightly more data for the standard variants (two rules instead of two named fields).

### Decision: Two-stage choice for fuzzy factor 0 is part of the shared algorithm

- **Context**: The original's `getPreposition` adds `pickOne(['', p])` for exact times in every variant.
- **Selected Approach**: The composer always applies the two-stage choice for the exact factor; variants only provide lists.
- **Rationale**: Faithful and uniform; no variant flag needed.

### Decision: Injectable generic random source plus seeded generator

- **Context**: Tests need determinism; the app needs a stable phrase within a minute and identical phrases on all screens.
- **Alternatives Considered**:
    1. Engine-internal random with a "stable per minute" cache — hidden state, violates 2.5.
    2. Caller passes `inout some RandomNumberGenerator`; engine offers `SeededRandomNumberGenerator` (SplitMix64) and `minuteSeed(for:)`.
- **Selected Approach**: Option 2. `minuteSeed(for:)` returns the number of whole minutes since 1970 (time-zone independent).
- **Rationale**: Stateless, testable, the app gets stable phrases by seeding per minute.
- **Trade-offs**: The exact phrase for a given seed depends on stdlib's `Int.random(in:using:)`; tests therefore assert set membership and coverage, never a specific seed → phrase mapping.

### Decision: Golden fixtures captured from the original with `jsc`

- **Context**: Requirement 7; avoid tautological tests that re-derive expectations from the engine's own tables.
- **Selected Approach**: `Tools/capture-reference.js` (dev-time, run manually with `jsc`) writes `Tests/TimePhraseEngineTests/Fixtures/<id>.json`.
- **Rationale**: Independent oracle; exhaustive; offline at test time.
- **Trade-offs**: Fixtures must be regenerated only if the reference changes (it does not). The script is not Swift and is not part of the package build.

### Decision: Reuse the existing `.swift-format` and extend CI

- **Context**: The repository already has a root `.swift-format` (4 spaces, 120 columns, `AllPublicDeclarationsHaveDocumentation: false`) and a CI workflow whose test step only runs for a root `Package.swift` or an Xcode project.
- **Selected Approach**: Reuse `.swift-format` unchanged; doc comments on public API are verified by review. Add a separate CI step running `swift test --package-path Packages/TimePhraseEngine`, so engine tests run in CI regardless of the app project.
- **Source**: Task-graph sanity review (independent reviewer) found both points.

## Synthesis Outcomes

- **Generalization**: template choice and minute tables generalized into ordered rules and overrides; special cases generalized to any `HH:mm`.
- **Build vs. adopt**: Foundation `Calendar` for wall-clock extraction; Swift stdlib `RandomNumberGenerator` protocol; SplitMix64 written in-house (about 10 lines; Foundation has no seedable generator). No third-party packages.
- **Simplification**: no runtime JSON, no per-variant protocol, `possiblePhrases` kept internal (test support only), catalog and definition registry merged into one `VariantCatalog`.

## Risks & Mitigations

- Transcription errors in re-authored tables — exhaustive fixture comparison over 1440 minutes × 7 variants.
- Capture tool misses a random outcome — grid covers all list lengths up to 6 (max actual length 5); the Swift test also checks the engine produces nothing outside the fixture set.
- Calendar edge cases (DST gaps, non-Gregorian calendars) — hour and minute are taken from `Calendar.dateComponents(in:from:)` wall-clock values; tests cover a non-UTC time zone and a DST transition day.
- Identical display names for `de` and `de2` — kept verbatim for fidelity; sample phrases distinguish them. The downstream settings UI shows both.

## References

- Original behavior reference (gitignored): `original/App/TICKE-TACK.app/Contents/Resources/html/js/main_de1.js` … `main_de7.js`
- Original language list: `original/App/TICKE-TACK.app/Contents/Resources/TicketackLanguages.plist`
- Swift `RandomNumberGenerator`: https://developer.apple.com/documentation/swift/randomnumbergenerator
- SplitMix64 (Steele, Lea, Flood 2014): https://doi.org/10.1145/2714064.2660195
- Swift Testing: https://developer.apple.com/documentation/testing
