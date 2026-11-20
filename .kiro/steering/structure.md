# Project Structure

## Organization Philosophy

Layered by responsibility, with the pure phrase engine isolated in its own Swift package and the app grouped by feature area. Everything that touches AppKit lives in the app; everything that can be computed from data lives in the engine.

## Directory Patterns

### Phrase Engine Package

**Location**: `Packages/TimePhraseEngine/`
**Purpose**: Fuzzy time model, variant data and phrase rendering. Public API is small: a variant catalog and a function from date + variant to phrase.
**Example**: `Sources/TimePhraseEngine/FuzzyTime.swift`, `Sources/TimePhraseEngine/Variants/GermanStandard.swift`, `Tests/TimePhraseEngineTests/Variants/GermanStandardTests.swift`
**Dev tools**: `Tools/` holds dev-only scripts (e.g. fixture generation from the original JS); never part of the built module.

### App Target

**Location**: `TickeTack/`
**Purpose**: The macOS app, one folder per feature area.
**Example**:

- `App/` — `@main` app type, `MenuBarExtra`, app lifecycle
- `Overlay/` — overlay windows, screen tracking, the phrase view
- `Clock/` — minute-boundary scheduling and system time events
- `Phrase/` — engine-facing models (phrase provider, variant fallback)
- `Settings/` — settings model and persistence; `Settings/Views/` for settings UI
- `LoginItem/` — launch-at-login wrapper
- `Resources/` — String Catalog, assets, Info.plist

### Docs

**Location**: `docs/`
**Purpose**: Human-facing project docs that are not specs, e.g. the manual test checklist for window behavior.

### App Tests

**Location**: `TickeTackTests/`
**Purpose**: Unit tests for app logic, mirroring the feature folders (`Clock/MinuteSchedulerTests.swift`).

### Reference Material

**Location**: `original/` (gitignored)
**Purpose**: The original x86_64 app, screenshots and web link — behavior reference only. Nothing from it is copied into source.

## Naming Conventions

- **Files**: named after their primary type, `PascalCase.swift` (`OverlayWindow.swift`); one primary type per file.
- **Types and protocols**: `PascalCase`; protocols describing capabilities end in `-ing`/`-able` or name the role (`ClockProviding`, `ScreenProvider`).
- **Functions, properties, enum cases**: `camelCase`; booleans start with `is`/`has`/`should`.
- **Variant identifiers**: stable string IDs matching the original codes (`de`, `de2` … `de7`) so stored settings stay compatible.
- **Tests**: `<TypeName>Tests.swift`, test functions describe behavior (`roundsSevenMinutesPastToFivePast`).

## Import Organization

```swift
import Foundation
import SwiftUI

import TimePhraseEngine
```

Apple frameworks first, then project modules, separated by a blank line. The engine imports only `Foundation`.

## Code Organization Principles

- Dependency direction: `App → Engine`, never the reverse.
- Inject time, calendar, random source and screen lists; no hidden globals (`Date()`, `NSScreen.screens`) inside logic types, so they stay testable.
- Views render state from `@Observable` models; AppKit window code is wrapped in small controller types.
- Settings are the single source of user preferences, persisted via `UserDefaults`; the overlay observes them instead of copying them.

---
_Document patterns, not file trees. New files following patterns shouldn't require updates_
