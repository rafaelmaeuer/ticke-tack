# Brief: desktop-overlay-app

## Problem

TICKE-TACK users see the time as a sentence on their desktop wallpaper. The original app is x86_64-only and stops running when Rosetta 2 is removed in macOS 28, so this feature disappears for them.

## Current State

There is no app code yet. The original draws its phrase with a legacy `WebView` in one desktop-level window per screen. Its settings offer: open at login, use own wallpaper, wallpaper rotation, monitor selection (all or one), status bar icon, Dock icon, design (wallpaper + CSS font style) and language. `time-phrase-engine` provides the phrase text.

## Desired Outcome

A native macOS 14+ arm64 app that runs from the menu bar and shows the current fuzzy German phrase on top of the user's own wallpaper, below the desktop icons, on all or one selected monitor. It updates on every minute boundary and survives sleep/wake, clock and time zone changes, and monitor changes. A settings window lets the user choose the variant, text style and monitors, and turn launch at login on or off.

## Approach

- One borderless, transparent window per screen: level `CGWindowLevelForKey(.desktopWindow) + 1`, collection behavior `[.canJoinAllSpaces, .stationary, .ignoresCycle]`, `ignoresMouseEvents = true`, `isOpaque = false`, `backgroundColor = .clear`, `hasShadow = false`, `isReleasedWhenClosed = false`, frame = `screen.frame`.
- `NSHostingView` as `contentView` with `sizingOptions = []`; SwiftUI text with a subtle shadow for readability.
- Screens matched by `NSScreenNumber` (CGDirectDisplayID); `didChangeScreenParametersNotification` debounced (~0.5 s).
- Redraw scheduled to the next minute boundary (one-shot timer with tolerance, or `TimelineView(.everyMinute)`). Refresh on wake (workspace notification center), `NSSystemClockDidChange`, `NSSystemTimeZoneDidChange`, `NSCalendarDayChanged`, locale change.
- `MenuBarExtra` with Settings and Quit; `LSUIElement` (no Dock icon).
- Launch at login via `SMAppService.mainApp`, opt-in, status re-read every time settings open.
- Settings persisted with `@AppStorage`/`UserDefaults`.

## Scope

- **In**: overlay windows, multi-monitor handling and monitor selection, minute-accurate updates, menu bar item, settings window (variant list with sample phrase, font family, size, color, position), launch at login, Xcode project and app target.
- **Out**: phrase logic (engine), bundled wallpapers and wallpaper rotation, Dock icon toggle, alarms and custom phrases, share/info pages, screensaver, code signing/notarization/distribution.

## Boundary Candidates

- Overlay window management (creation, screens, levels, lifecycle).
- Clock scheduling (minute boundaries, wake and clock-change events).
- Settings model and persistence.
- Settings UI and menu bar item.
- Launch-at-login service wrapper.

## Out of Boundary

- How phrases are built — consumed from `time-phrase-engine` only.
- Changing the system wallpaper.

## Upstream / Downstream

- **Upstream**: `time-phrase-engine`; AppKit, SwiftUI, ServiceManagement.
- **Downstream**: future `additional-languages` spec (more entries in the variant list), possible distribution/signing spec.

## Existing Spec Touchpoints

- **Extends**: none
- **Adjacent**: `time-phrase-engine` — keep the engine free of clock and UI concerns.

## Constraints

- Swift 6 strict concurrency; window and view work on `@MainActor`.
- macOS 14 Sonoma minimum; arm64.
- VoiceOver-friendly settings UI; overlay windows stay inaccessible to clicks.
- Must test manually: Stage Manager with "Show Desktop Items" off, "click wallpaper to reveal desktop", multiple Spaces, multiple displays, macOS 26.
- Never reuse fonts, images or HTML from `original/`.
