# Brief: time-phrase-engine

## Problem

The TICKE-TACK word clock turns the current time into a casual German sentence. That logic lives in the original app's JavaScript (`Resources/html/js/main_de*.js`), which runs inside a legacy `WebView` in an x86_64-only binary. The native rewrite needs the same phrasing in Swift.

## Current State

There is no code yet. The original's logic, per variant file:

- **Fuzzy time**: minutes rounded to the nearest 5 (`round(m / 5) * 5`, 60 → 0). The remainder `m % 5` gives a fuzzy factor: 1–2 → +1 ("circa", "etwa"), 3–4 → −1 ("gleich", "fast"), 0 → 0 ("exakt", "genau", "jetzt" or no word).
- **Hour rollover**: the displayed hour moves to the next hour once the minutes pass a threshold that depends on the variant (`m > 12` for de/de3, `m > 22` for de2/de4–de7); 12-hour clock, index 0 = "zwölf".
- **Tables**: `HOURS` (12 words), `MINUTES` (keys 5–55), `PREPOSITIONS` (−1/0/+1), `SPECIAL_CASES` keyed by exact `HH:mm` (Mitternacht, Mittag, "ein Uhr" forms), `template` ("Es ist {{ p }} {{ m }} {{ h }}.") and `onTheHourTemplate` ("Es ist {{ p }} {{ h }} Uhr.").
- **Variants**: `de` (regional: "viertel", "dreiviertel", "zehn vor halb"), `de2` (standard: "viertel nach/vor", "zwanzig nach/vor"), `de3` Schwäbisch, `de4` Schwizzerdüütsch, `de5` Platt, `de6` Berner Schwizzerdüütsch, `de7` Hessisch. Some dialect files use several templates or extra keys.

## Desired Outcome

A Swift package that, given a date, a calendar/time zone, a variant and a random source, returns the same phrase the original would produce for every minute of the day in all 7 German variants, backed by exhaustive unit tests.

## Approach

- Pure Swift package (Swift 6, no UI, no system clock access).
- Data-driven variant definitions (tables, templates, threshold, special cases) so new languages later are mostly data, plus small rule hooks for variant quirks.
- Injectable `RandomNumberGenerator` for preposition choice; the app can keep one phrase stable within a minute.
- Golden tests derived from the original JS behavior for each variant (all 1440 minutes, fixed random seed or enumerated preposition sets).

## Scope

- **In**: fuzzy time calculation, 7 German variant tables, template rendering, special cases, variant catalog (id, display name, sample phrase), unit tests.
- **Out**: rendering, fonts, windows, settings persistence, non-German languages, alarms and user-defined phrases, the random "additional text" line.

## Boundary Candidates

- Fuzzy time model (rounding, fuzzy factor, hour rollover).
- Variant data (tables, templates, special cases).
- Phrase renderer (template filling, preposition choice, whitespace cleanup).
- Variant catalog for the settings UI.

## Out of Boundary

- Anything that touches AppKit/SwiftUI, timers or the system clock.
- Persisting the chosen variant.

## Upstream / Downstream

- **Upstream**: Foundation only.
- **Downstream**: `desktop-overlay-app` (renders the phrase); future `additional-languages` spec.

## Existing Spec Touchpoints

- **Extends**: none
- **Adjacent**: `desktop-overlay-app` — owns time injection and redraw cadence.

## Constraints

- Swift 6 strict concurrency; types are `Sendable`.
- Re-author tables in Swift/JSON; use the original JS only as behavior reference.
- Empty-preposition case must not leave double spaces ("Es ist  halb vier.").
