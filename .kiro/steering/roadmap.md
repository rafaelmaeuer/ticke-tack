# Roadmap

## Overview

TickeTack is a native rewrite of the TICKE-TACK word clock for macOS. The original (v1.8, 2017) is an x86_64-only Swift/AppKit app that renders HTML/JS in a legacy `WebView`, so it stops running when Rosetta 2 is removed in macOS 28. The rewrite shows the current time as a fuzzy phrase ("Es ist circa halb vier.") directly on the desktop wallpaper, as a native arm64 Swift/SwiftUI app for macOS 14+.

The work splits into a pure, data-driven phrase engine and a thin menu-bar app that draws the phrase in a transparent, click-through window at desktop level on each screen. The original app in `original/` (gitignored) is the behavior reference only — its assets are not reused.

## Approach Decision

- **Chosen**: Desktop-level overlay window — one borderless, transparent, click-through `NSWindow` per screen at `CGWindowLevelForKey(.desktopWindow) + 1`, hosting a SwiftUI view; data-driven Swift phrase engine.
- **Why**: Same technique as the original and as Übersicht/Plash today. The user's wallpaper stays untouched, updates are live and cheap, it works with dynamic wallpapers, and it needs no entitlements.
- **Rejected alternatives**:
    - Rendered wallpaper image via `NSWorkspace.setDesktopImageURL` — writes a file every minute, flickers, sets only the current Space, breaks dynamic wallpapers, needs restore logic.
    - WidgetKit desktop widget — fixed widget sizes and styling, no large free-floating text, dimmed when inactive.

## Scope

- **In**: Fuzzy German time phrases in all 7 original variants (de, de2–de7), desktop overlay on one or all monitors, menu bar icon with settings (variant, font, size, color, position, monitor selection), launch at login.
- **Out**: Non-German languages (future spec), bundled default wallpapers and wallpaper rotation, alarms and user-defined phrases, share/info pages, screensaver, the random "Zeit etwas Gutes zu tun" line, day/night themes, code signing and distribution.

## Constraints

- Swift 6 (strict concurrency), SwiftUI, AppKit only where needed; macOS 14 Sonoma minimum; arm64 only (decided in desktop-overlay-app).
- Prefer Apple frameworks; no third-party packages without justification.
- Never copy assets, HTML, CSS, fonts or audio from `original/`. Phrase tables are re-authored in Swift/JSON using the original JS only as a behavior reference.
- Work happens on `main` (user decision); the main-only versioned changelog flow applies.

## Boundary Strategy

- **Why this split**: The phrase engine is pure logic (`Date` + `Calendar` + variant → `String`) with no UI. It can be fully unit-tested on its own and later extended with more languages as data only. The app owns everything AppKit/SwiftUI: windows, screens, settings and lifecycle.
- **Shared seams to watch**:
    - The engine's public API (variant identifiers, display names, sample phrase for the settings list, phrase for a date).
    - Randomness: prepositions are picked at random in the original — the engine must accept an injectable random source so tests are deterministic and the app does not flicker between redraws within the same minute.
    - Time injection: the app supplies the date and calendar/time zone; the engine never reads the clock itself.

## Specs (dependency order)

- [x] time-phrase-engine -- Swift package turning a date into a fuzzy German phrase, data-driven tables for all 7 German variants. Dependencies: none
- [x] desktop-overlay-app -- macOS 14+ menu-bar app drawing the phrase on the wallpaper per screen, with settings and launch at login. Dependencies: time-phrase-engine

## Future (not in this round)

- additional-languages -- Port the 38 non-German languages from the original (per-language hour-rollover thresholds, multiple templates, grammar tables, RTL and CJK typography) onto the engine. Note: the composer draws the softening word once per phrase (the original drew per `{{ p }}`), so add a validation that each template has at most one `{{ p }}`, and watch the fidelity-suite runtime (~18 s of the 30 s budget with German only).
