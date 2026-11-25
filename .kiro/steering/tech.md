# Technology Stack

## Architecture

Two layers with a one-way dependency:

1. **Phrase engine** — a pure Swift package. Input: a date, a calendar/time zone, a variant and a random source. Output: a phrase `String`. No UI, no system clock, no persistence. Languages and variants are data (tables, templates, thresholds, special cases) plus small rule hooks for quirks.
2. **App** — a menu-bar macOS app that owns time, screens and settings. It asks the engine for the phrase at each minute boundary and draws it in one transparent, click-through overlay window per screen at desktop level.

The app depends on the engine; the engine never depends on the app or on AppKit/SwiftUI.

## Core Technologies

- **Language**: Swift 6 with strict concurrency
- **UI**: SwiftUI; AppKit for window management (`NSWindow`, `NSScreen`, `NSHostingView`)
- **Platform**: macOS 14 Sonoma or later, Apple silicon (arm64)
- **Packaging**: Xcode project for the app, local Swift package for the engine

## Key Libraries

Apple frameworks only — Foundation, SwiftUI, AppKit, ServiceManagement (`SMAppService` for launch at login). A third-party package needs a written justification in the PR.

## Development Standards

### Type Safety and Concurrency

- Strict concurrency on; engine types are value types and `Sendable`.
- All window, screen and view work on `@MainActor`; notification and timer callbacks hop to the main actor before touching UI.
- No force unwraps, `try!` or implicitly unwrapped optionals outside tests.

### Code Quality

- `swift-format` (bundled with Xcode), config in `.swift-format`: 4 spaces, 120 columns, lint runs strict before every merge.
- `///` doc comments on non-private types and functions (`@Test` case functions excepted — their names and the suite doc describe them); comments explain why, not what.
- Views stay thin: state and logic live in `@Observable` models.

### Testing

- Swift Testing (`@Test`) preferred; XCTest acceptable where needed.
- TDD: tests before implementation (CC-SDD rule).
- Engine: exhaustive, deterministic tests — every minute of the day per variant, with an injected seeded random source.
- App: logic (scheduling, screen selection, settings) tested through injected clocks and screen descriptions; window behavior verified manually (Spaces, Stage Manager, multiple displays, sleep/wake).

## Development Environment

### Required Tools

- Xcode 16 or later (Swift 6, `swift-format`)
- macOS 14+ on Apple silicon

### Common Commands

```bash
# Lint
git ls-files -z '*.swift' | xargs -0 xcrun swift-format lint --strict --configuration .swift-format
# Engine tests
swift test --package-path Packages/TimePhraseEngine
# App build and tests
xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
```

## Key Technical Decisions

- **Overlay window, not wallpaper rewriting**: window level `CGWindowLevelForKey(.desktopWindow) + 1`, behavior `[.canJoinAllSpaces, .stationary, .ignoresCycle]`, click-through, transparent. Same technique as the original and Übersicht; leaves the user's wallpaper untouched and needs no entitlements.
- **Minute-boundary scheduling**: one-shot timer to the next full minute (with tolerance) instead of a drifting 60 s repeat; refresh on wake, clock, time zone, day and locale changes.
- **Screens by display ID**: overlays keyed by `NSScreenNumber`; screen-change notifications debounced.
- **Stable phrase per minute**: the random preposition is chosen once per minute so redraws do not flicker.
- **Data-driven phrasing**: variants re-authored from the original JS behavior, never copied assets; new languages should mostly be data.
- **Launch at login is opt-in** and its status is read from `SMAppService` each time, since the user can change it in System Settings.

---
_Document standards and patterns, not every dependency_
