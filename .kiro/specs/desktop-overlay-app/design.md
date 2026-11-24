# Design Document: desktop-overlay-app

## Overview

**Purpose**: The TickeTack app is the native macOS 14+ arm64 menu-bar application that draws the current fuzzy German phrase from the Time Phrase Engine on the desktop of one or every display, keeps it exact to the minute, and offers a German settings window for variant, text style, monitor selection and launch at login.

**Users**: Long-time TICKE-TACK users on Apple silicon who glance at their desktop for a sense of time. Maintainers use the app's unit tests and a manual checklist to keep window behavior correct across macOS releases.

**Impact**: Adds the Xcode project `TickeTack.xcodeproj` with the app target `TickeTack` and the unit-test target `TickeTackTests`, the app sources under `TickeTack/`, tests under `TickeTackTests/`, a manual test checklist, and updates to `README.md` and the app build step of `.github/workflows/build-main.yml`.

### Goals

- One transparent, click-through overlay window per included display, at desktop level on every Space.
- One phrase per wall-clock minute, shown within 1 s of the minute change and after wake, clock, time zone, day and locale changes.
- Settings (variant, font family, size, color, position, monitor selection) applied immediately and restored at launch; launch at login opt-in.
- Logic testable without windows: clock, screen selection, layout, settings and login-item state run under Swift Testing with injected fakes.

### Non-Goals

- Phrase wording, variant data, randomness algorithm (owned by `time-phrase-engine`).
- Changing or rotating the wallpaper, bundled wallpapers, Dock icon toggle, alarms, custom phrases, share/info pages, screensaver.
- Code signing, notarization, distribution, Universal (x86_64) builds.
- Non-German UI translations (the String Catalog makes them addable later).

### Decided Product Defaults

Confirmed by the user after the design draft (recorded here as decisions, not assumptions):

| Topic | Decision |
| --- | --- |
| Default variant | `de2` (standard German) |
| Default text style | Bundled Raleway Thin (the original's default design font), 96 pt, opaque white, centered (placement 0.5, 0.5) (changed 2026-11-24) |
| Text placement | Free placement by dragging a marker in a scaled display preview, applied on drop; unit point inside the visible frame minus a 48 pt margin (changed 2026-11-23, replaces the nine fixed positions) |
| Font size range | 12–200 pt |
| Selected monitor missing | Phrase moves to the main display; the stored selection is kept and the phrase returns to that monitor when it reconnects |
| UI language | German labels as source strings in a String Catalog (development region `de`); English can be added later without code changes |

## Boundary Commitments

### This Spec Owns

- The Xcode project, its app and unit-test targets, the shared scheme `TickeTack`, build settings (arm64, macOS 14, Swift 6, `LSUIElement`), and the local package reference to `Packages/TimePhraseEngine`.
- App lifecycle: `@main` app, menu bar item with "Einstellungen…" and "TickeTack beenden", settings scene.
- Overlay windows: creation, configuration, placement per screen, teardown; screen tracking and debouncing; the SwiftUI phrase view and its layout.
- Minute scheduling and system time event handling; the "current minute" value.
- Requesting phrases from the engine with the current minute, calendar, selected variant and per-minute seed, and the fallback for an unknown variant.
- Settings model, defaults, validation and persistence in `UserDefaults`.
- Launch-at-login wrapper and its UI state.
- German UI strings in `TickeTack/Resources/Localizable.xcstrings`. String Catalog ownership: views and models use German string literals (`LocalizedStringKey`, `String(localized:)`); only the dedicated catalog task edits `Localizable.xcstrings`, adding every entry explicitly, so parallel UI tasks never write the same file.
- The "Build & test" step of `.github/workflows/build-main.yml` (the `xcodebuild` app build and test), the manual test checklist `docs/manual-test-checklist.md`, and the README build/run section.

### Out of Boundary

- Everything under `Packages/TimePhraseEngine/` (sources, tests, fixtures, `Package.swift`); consumed read-only through its public API.
- The engine CI step (`swift test --package-path Packages/TimePhraseEngine`) in `.github/workflows/build-main.yml`, added and owned by `time-phrase-engine`. This spec must not add a second engine test run.
- The lint step, the version gate and `ci-success` job in `build-main.yml`, `release-main.yml`, `.swift-format` (reused unchanged).
- `CHANGELOG.md` entries (handled by `/done` / `/release`).
- Anything in `original/` (read-only behavior reference; no assets copied).

### Allowed Dependencies

- Apple frameworks: Foundation, AppKit, SwiftUI, Observation, ServiceManagement, CoreGraphics (display IDs and window level only).
- `TimePhraseEngine` public API only: `PhraseEngine.phrase(for:calendar:variant:seed:)`, `PhraseEngine.minuteSeed(for:)`, `VariantCatalog.all`, `VariantCatalog.info(for:)`, `VariantInfo`, `VariantID`, `PhraseError`.
- Tests: Swift Testing (`import Testing`), `@testable import TickeTack`, `import TimePhraseEngine`.
- Forbidden: third-party packages; private/SPI AppKit APIs; reading `Date()`, `NSScreen.screens`, `UserDefaults.standard` or `SMAppService.mainApp` inside logic types (only in the composition root and the thin system adapters listed below); any change under `Packages/TimePhraseEngine/`; any dependency from the engine to the app.

### Revalidation Triggers

- Changes to the engine's public API, variant identifiers, catalog order or `minuteSeed(for:)` semantics (engine side).
- Changes to the stored `UserDefaults` keys or encodings in this spec (breaks settings of existing installs).
- Raising the macOS minimum or changing the window level / collection behavior (re-run the manual checklist).
- Changing the CI app build step or the scheme's test action (re-check that engine tests run exactly once).

## Architecture

### Architecture Pattern & Boundary Map

Selected pattern: **composition root with `@Observable` models and thin AppKit controllers**. `AppCoordinator` builds every model and controller once at launch and injects system adapters. Views observe models; controllers own AppKit windows.

```mermaid
graph TB
    App[TickeTackApp] --> Delegate[AppDelegate]
    App --> MenuBar[MenuBarMenu]
    App --> SettingsUI[SettingsView]
    Delegate --> Coordinator[AppCoordinator]
    Coordinator --> Clock[MinuteClock]
    Coordinator --> Events[SystemTimeEventMonitor]
    Coordinator --> Phrase[PhraseProvider]
    Coordinator --> Store[SettingsStore]
    Coordinator --> Overlay[OverlayController]
    Coordinator --> Login[LoginItemModel]
    Events --> Clock
    Clock --> Scheduler[TimerMinuteScheduler]
    Phrase --> Clock
    Phrase --> Store
    Phrase --> Engine[TimePhraseEngine]
    Overlay --> Screens[SystemScreenProvider]
    Overlay --> Debounce[Debouncer]
    Overlay --> Window[OverlayWindow]
    Window --> View[PhraseOverlayView]
    View --> Phrase
    View --> Store
    SettingsUI --> Store
    SettingsUI --> Login
    SettingsUI --> Engine
    Login --> Service[SystemLoginItemService]
```

**Architecture Integration**:

- Domain boundaries: `Clock/` (time), `Phrase/` (engine call), `Settings/` (preferences and settings UI), `Overlay/` (screens, windows, phrase view), `LoginItem/` (launch at login), `App/` (lifecycle, menu bar, wiring).
- Steering compliance: all UI and window types `@MainActor`; time, calendar, screens, defaults and login service injected; views thin; one primary type per file; Apple frameworks only.
- Dependency direction (enforced; a file may use only types to its left or in its own group):
  `Value types (ScreenDescriptor, TextPlacement, RGBAColor, MonitorSelection, TextStyle, LoginItemStatus)` → `Pure logic (MinuteBoundary, ScreenSelection, OverlayPlan, OverlayLayout, PlacementLayout, FontResolver)` → `System adapters and protocols (MinuteScheduling/TimerMinuteScheduler, ScreenProviding/SystemScreenProvider, LoginItemService/SystemLoginItemService, Debouncer, SystemTimeEventMonitor)` → `Models (MinuteClock, SettingsStore, PhraseProvider, LoginItemModel)` → `Views (PhraseOverlayView, settings views, MenuBarMenu)` → `Controllers (OverlayWindow, OverlayController)` → `Composition (AppCoordinator, AppDelegate, TickeTackApp)`.

### Technology Stack

| Layer | Choice / Version | Role in Feature | Notes |
| --- | --- | --- | --- |
| Language | Swift 6, language mode 6 (`SWIFT_VERSION = 6.0`) | App and tests | Strict concurrency complete by default |
| Platform | macOS 14.0 deployment target, `ARCHS = arm64` | App target | `ONLY_ACTIVE_ARCH` default; no x86_64 |
| UI | SwiftUI (`MenuBarExtra`, `Settings`, `openSettings`), AppKit (`NSWindow`, `NSScreen`, `NSHostingView`, `NSFontManager`) | Menu bar, settings, overlay | `NSHostingView.sizingOptions = []` |
| State | Observation (`@Observable`), `UserDefaults` | Models and persistence | No `@AppStorage` in views |
| Login item | ServiceManagement `SMAppService.mainApp` | Launch at login | macOS 13+ API |
| Engine | Local package `Packages/TimePhraseEngine`, product `TimePhraseEngine` | Phrases and variant catalog | `XCLocalSwiftPackageReference` |
| Project | Xcode 16+ project format `objectVersion = 77`, synchronized folder groups | Build | Opens in Xcode 16 (CI runner) and newer |
| Tests | Swift Testing, hosted unit-test bundle | `TickeTackTests` | `TEST_HOST` = app |
| Localization | String Catalog `Localizable.xcstrings`, development region `de` | German UI strings | English can be added later |
| CI | GitHub Actions `macos-15`, existing `build-main.yml` | Build and test app | Engine tests in a separate step owned by the engine spec |

## File Structure Plan

### Directory Structure

```text
TickeTack.xcodeproj/
├── project.pbxproj                        # objectVersion 77; targets TickeTack (app) and TickeTackTests (hosted unit tests);
│                                          # synchronized groups TickeTack/ and TickeTackTests/; local package Packages/TimePhraseEngine
└── xcshareddata/xcschemes/
    └── TickeTack.xcscheme                 # Shared scheme; build TickeTack; test action runs TickeTackTests only
TickeTack/
├── App/
│   ├── TickeTackApp.swift                 # @main App: MenuBarExtra + Settings scene, NSApplicationDelegateAdaptor
│   ├── AppDelegate.swift                  # Creates AppCoordinator; starts it at launch unless running as a unit-test host
│   ├── AppCoordinator.swift               # Composition root: builds models, adapters, overlay controller; wires observation
│   ├── MenuBarMenu.swift                  # Menu content: "Einstellungen…" (settings window controller), "TickeTack beenden"
│   └── SettingsWindowController.swift     # AppKit settings window: toolbar-style tabs hosting the SwiftUI tab views
├── Clock/
│   ├── MinuteBoundary.swift               # Pure: start of minute, next minute boundary
│   ├── MinuteScheduling.swift             # Protocol MinuteScheduling + ScheduledTick token
│   ├── TimerMinuteScheduler.swift         # One-shot Timer on main run loop, tolerance 0.1 s
│   ├── MinuteClock.swift                  # @Observable currentMinute; refresh(); re-arms scheduler
│   └── SystemTimeEventMonitor.swift       # Wake, clock, time zone, day, locale notifications → handler
├── Phrase/
│   └── PhraseProvider.swift               # @Observable phrase text from engine; unknown-variant fallback
├── Settings/
│   ├── TextPlacement.swift                # Unit point (x, y) in the allowed area; legacy nine-position mapping; text alignment
│   ├── RGBAColor.swift                    # Codable sRGB color with opacity, SwiftUI Color bridge
│   ├── MonitorSelection.swift             # .allDisplays / .display(id, name), Codable
│   ├── TextStyle.swift                    # fontFamily, fontSize, color, position + defaults and size range
│   ├── SettingsStore.swift                # @Observable settings over injected UserDefaults; validation; defaults
│   └── Views/
│       ├── SettingsView.swift             # SettingsTab (title, symbol) and the SwiftUI content of each tab
│       ├── DesignSettingsView.swift       # Font family, size, color, position
│       ├── PlacementPreview.swift         # Scaled display preview with draggable, keyboard-movable phrase marker
│       ├── LanguageSettingsView.swift     # Variant list with display name + sample phrase
│       └── GeneralSettingsView.swift      # Monitor picker, launch-at-login toggle, approval hint, error text
├── Overlay/
│   ├── ScreenDescriptor.swift             # Value: displayID, name, frame, visibleFrame, isMain
│   ├── ScreenProviding.swift              # Protocol ScreenProviding
│   ├── SystemScreenProvider.swift         # NSScreen.screens → [ScreenDescriptor]
│   ├── ScreenSelection.swift              # Pure: targets(for:in:) incl. main-display fallback
│   ├── OverlayPlan.swift                  # Pure diff: create / update / remove display IDs
│   ├── OverlayLayout.swift                # Pure: insets from frame vs visibleFrame + margin, max text width
│   ├── PlacementLayout.swift              # SwiftUI Layout placing one subview at a TextPlacement inside its bounds
│   ├── FontResolver.swift                 # Default (bundled Raleway Thin) / system / family → Font; fallback; family list
│   ├── Debouncer.swift                    # Cancel-and-restart Task.sleep debouncer
│   ├── PhraseOverlayView.swift            # SwiftUI text with style, shadow, alignment, wrapping
│   ├── OverlayWindow.swift                # NSWindow configured for desktop level, click-through
│   └── OverlayController.swift            # Owns windows by display ID; reconcile(); screen-change observation
├── LoginItem/
│   ├── LoginItemStatus.swift              # enabled / notRegistered / requiresApproval / notFound
│   ├── LoginItemService.swift             # Protocol LoginItemService
│   ├── SystemLoginItemService.swift       # SMAppService.mainApp adapter
│   └── LoginItemModel.swift               # @Observable UI state: refresh, setEnabled, error message
└── Resources/
    ├── Localizable.xcstrings              # German source strings for menu and settings
    ├── Fonts/Raleway-Thin.ttf             # Raleway v3.000 Thin, unmodified from github.com/impallari/Raleway (OFL 1.1)
    ├── Fonts/OFL.txt                      # Raleway license text, shipped with the font
    └── Assets.xcassets/                   # Empty AppIcon set and Contents.json (no original assets)
TickeTackTests/
├── Support/
│   ├── TestHostTests.swift                # Asserts no production coordinator exists inside the test host
│   ├── FakeMinuteScheduler.swift          # Records scheduled date, fires on demand
│   ├── FakeScreenProvider.swift           # Returns configured descriptors
│   ├── FakeLoginItemService.swift         # Scripted status and errors
│   └── TestDefaults.swift                 # Fresh UserDefaults(suiteName:) per test, removed afterwards
├── Clock/  MinuteBoundaryTests, MinuteClockTests, SystemTimeEventMonitorTests
├── Phrase/ PhraseProviderTests
├── Settings/ TextPlacementTests, RGBAColorTests, MonitorSelectionTests, SettingsStoreTests
├── Overlay/ ScreenSelectionTests, OverlayPlanTests, OverlayLayoutTests, PlacementLayoutTests, FontResolverTests, DebouncerTests, OverlayWindowTests,
│            OverlayControllerTests
├── Settings/Views/ DesignSettingsViewTests, PlacementPreviewTests, LanguageSettingsViewTests, GeneralSettingsViewTests (hosted render + model effects)
├── App/ SettingsPropagationTests (AppCoordinator wiring with injected fakes)
├── LoginItem/ LoginItemModelTests
└── Localization/ LocalizationCatalogTests
docs/
└── manual-test-checklist.md               # Manual verification list (9.6)
```

### Modified Files

- `.github/workflows/build-main.yml` — the "Build & test" step only, keeping its existing guard structure (`if compgen -G '*.xcodeproj'` runs the app build, otherwise it echoes a skip message): pass `-project TickeTack.xcodeproj` explicitly to `xcodebuild test`; keep `-scheme "$XCODE_SCHEME"`, `-destination 'platform=macOS'` and `CODE_SIGNING_ALLOWED=NO`. If hosted tests cannot load unsigned on the runner, replace `CODE_SIGNING_ALLOWED=NO` with `CODE_SIGN_IDENTITY=-` (ad-hoc, no certificate). Remove the `elif [ -f Package.swift ]; then swift test` fallback: the repository has no root `Package.swift`, and the engine has its own step. The engine `swift test` step (owned by `time-phrase-engine`) sits before this app `xcodebuild` step. The engine test step, the lint step and the other jobs stay untouched.
- `README.md` — state arm64 / macOS 14 (replacing "Universal binary"), add "Run the app" instructions, list the engine test command `swift test --package-path Packages/TimePhraseEngine` next to the app test command, and a link to `docs/manual-test-checklist.md` (the link is added together with the checklist file); keep existing sections.

## System Flows

### Minute update and system events

```mermaid
sequenceDiagram
    participant Sched as TimerMinuteScheduler
    participant Events as SystemTimeEventMonitor
    participant Clock as MinuteClock
    participant Phrase as PhraseProvider
    participant View as PhraseOverlayView
    Sched->>Clock: tick at minute boundary
    Events->>Clock: wake or clock or zone or day or locale
    Clock->>Clock: currentMinute = start of minute of now
    Clock->>Sched: schedule next boundary
    Clock-->>Phrase: observation change
    Phrase->>Phrase: engine phrase with minuteSeed
    Phrase-->>View: observation change on all screens
```

- `refresh()` always cancels the pending tick and schedules a new one, so duplicate events are harmless.
- A time zone event first calls `NSTimeZone.resetSystemTimeZone()`; `PhraseProvider` reads `Calendar.autoupdatingCurrent` at each computation.

### Screen change and monitor selection

```mermaid
flowchart TD
    Notify[screen parameters changed] --> Debounce[debounce 0.5 s]
    SelChange[monitor selection changed] --> Reconcile
    Debounce --> Reconcile[reconcile]
    Reconcile --> Read[read screen descriptors]
    Read --> Targets[ScreenSelection targets]
    Targets --> Plan[OverlayPlan diff by display id]
    Plan --> Create[create windows]
    Plan --> Update[set frame and layout]
    Plan --> Remove[order out and release]
```

## Requirements Traceability

| Requirement | Summary | Components | Interfaces | Flows |
| --- | --- | --- | --- | --- |
| 1.1 | Phrase on every included display | OverlayController, ScreenSelection, PhraseOverlayView | `reconcile()`, `targets(for:in:)` | Screen change |
| 1.2 | Above wallpaper, below icons | OverlayWindow | `OverlayWindow.desktopLevel` | — |
| 1.3 | Wallpaper untouched, only text | OverlayWindow, PhraseOverlayView | transparent window config | — |
| 1.4 | Same phrase on all displays | MinuteClock, PhraseProvider | single `phrase` property | Minute update |
| 1.5 | Click-through | OverlayWindow | `ignoresMouseEvents` | — |
| 1.6 | Not in switcher/cycling/Window menu | OverlayWindow | `.ignoresCycle`, `isExcludedFromWindowsMenu` | — |
| 1.7 | All Spaces, no movement | OverlayWindow | `.canJoinAllSpaces`, `.stationary`, `animationBehavior` | — |
| 1.8 | Visible when desktop revealed | OverlayWindow, manual checklist | desktop level | — |
| 1.9 | Subtle shadow | PhraseOverlayView | `.shadow` | — |
| 1.10 | Unknown variant fallback | PhraseProvider, SettingsStore | `PhraseError.unknownVariant`, `resetVariant()` | Minute update |
| 2.1 | Update within 1 s of minute | MinuteClock, TimerMinuteScheduler, MinuteBoundary | `nextBoundary(after:)`, tolerance 0.1 s | Minute update |
| 2.2 | Stable phrase within minute | PhraseProvider | `minuteSeed(for:)` of `currentMinute` | Minute update |
| 2.3 | Refresh on wake | SystemTimeEventMonitor, MinuteClock | wake notifications → `refresh()` | Minute update |
| 2.4 | Refresh on clock change | SystemTimeEventMonitor, MinuteClock | `.NSSystemClockDidChange` | Minute update |
| 2.5 | Refresh on time zone change | SystemTimeEventMonitor, PhraseProvider | `.NSSystemTimeZoneDidChange`, `autoupdatingCurrent` | Minute update |
| 2.6 | Refresh on day and locale change | SystemTimeEventMonitor | `.NSCalendarDayChanged`, `currentLocaleDidChangeNotification` | Minute update |
| 2.7 | Variant change applied | PhraseProvider, SettingsStore | observation of `variant` | — |
| 2.8 | No sub-minute periodic work | TimerMinuteScheduler, MinuteClock | one-shot timer only | — |
| 3.1 | All displays + one entry per display | GeneralSettingsView, ScreenProviding | `screens()`, `localizedName` | — |
| 3.2 | All displays | ScreenSelection | `.allDisplays` | Screen change |
| 3.3 | Single connected display | ScreenSelection | `.display(id:name:)` | Screen change |
| 3.4 | Missing display → main, keep selection | ScreenSelection, SettingsStore | fallback to `isMain` | Screen change |
| 3.5 | Correct placement within 2 s | OverlayController, OverlayPlan | `reconcile()` | Screen change |
| 3.6 | Rebuild once after burst | Debouncer, OverlayController | `schedule(_:)` 0.5 s | Screen change |
| 3.7 | Stable display identity | ScreenDescriptor, MonitorSelection | `displayID: CGDirectDisplayID` | — |
| 3.8 | Selection applied within 1 s | AppCoordinator, OverlayController | observation of `monitorSelection` | Screen change |
| 4.1 | Default font, system font, installed families | FontResolver, DesignSettingsView | `availableFamilies()`, `systemFontFamily` | — |
| 4.2 | Size 12–200 pt | TextStyle, SettingsStore, DesignSettingsView | `TextStyle.sizeRange` | — |
| 4.3 | Color with opacity | RGBAColor, DesignSettingsView | `ColorPicker(supportsOpacity:)` | — |
| 4.4 | Drag placement in preview, applied on drop | PlacementPreview, SettingsStore, PlacementLayout | `placement(at:in:)`, `textStyle.placement` | Placement drag |
| 4.5 | Inside visible area with margin | OverlayLayout, PlacementLayout, PhraseOverlayView | `insets`, `origin(for:in:placement:)` | — |
| 4.6 | Wrap long phrase | OverlayLayout, PhraseOverlayView | `maxTextWidth` | — |
| 4.7 | Style change applied immediately | SettingsStore, PhraseOverlayView | observation | — |
| 4.8 | Missing or unloadable font → system font | FontResolver | `font(family:size:)` | — |
| 4.14 | Bundled font with license | Resources/Fonts, FontResolver | `registerBundledFont()` | — |
| 4.9 | Default style (centered) | TextStyle, TextPlacement | `TextStyle.default`, `TextPlacement.center` | — |
| 4.10 | Marker kept inside preview area | PlacementPreview, TextPlacement | `placement(at:in:)` clamps to 0…1 | Placement drag |
| 4.11 | Relative placement on every display | TextPlacement, PlacementLayout | unit point in the allowed area | — |
| 4.12 | Arrow keys and VoiceOver wording | PlacementPreview, TextPlacement | `moved(_:)`, `spokenDescription` | — |
| 4.13 | Legacy nine positions keep their place | SettingsStore, TextPlacement | `TextPlacement(legacyPosition:)` | — |
| 5.1 | List all variants in order | LanguageSettingsView | `VariantCatalog.all` | — |
| 5.2 | Mark selection | LanguageSettingsView | `List(selection:)` | — |
| 5.3 | Select and store | SettingsStore | `variant` setter | — |
| 5.4 | Default `de2` | SettingsStore | `SettingsStore.defaultVariant` | — |
| 5.5 | Distinguish by sample phrase | LanguageSettingsView | row shows `samplePhrase` | — |
| 6.1 | Menu bar item | TickeTackApp | `MenuBarExtra` | — |
| 6.2 | Settings and quit actions | MenuBarMenu | buttons | — |
| 6.3 | Open/bring settings to front | MenuBarMenu, SettingsWindowController | `show()` | — |
| 6.4 | Quit removes phrase | MenuBarMenu, OverlayController | `NSApp.terminate`, `tearDown()` | — |
| 6.5 | No Dock icon or app menu | Project build settings | `INFOPLIST_KEY_LSUIElement = YES` | — |
| 6.6 | Runs with settings closed | AppCoordinator | lifetime owned by AppDelegate | — |
| 6.7 | Hide/show the menu bar item | SettingsStore, GeneralSettingsView, TickeTackApp | `isMenuBarItemShown`, `MenuBarExtra(isInserted:)` | — |
| 6.8 | Hint how to get back | GeneralSettingsView | hint text | — |
| 6.9 | Re-open shows settings | AppDelegate, SettingsWindowController | `applicationShouldHandleReopen`, `show()` | Re-open |
| 6.10 | Quit from the settings | GeneralSettingsView | "TickeTack beenden" button | — |
| 6.11 | ⌘-drag removal counts as hiding | TickeTackApp, SettingsStore | `isInserted` binding written by the system | — |
| 7.1 | Opt-in toggle, off by default | GeneralSettingsView, LoginItemModel | `isEnabled` from status | — |
| 7.2 | Register | LoginItemModel, SystemLoginItemService | `register()` | — |
| 7.3 | Unregister | LoginItemModel, SystemLoginItemService | `unregister()` | — |
| 7.4 | Re-read status on open | GeneralSettingsView, LoginItemModel | `refresh()` on appear | — |
| 7.5 | Approval hint + open System Settings | LoginItemModel, GeneralSettingsView | `.requiresApproval`, `openSystemSettings()` | — |
| 7.6 | Error message, actual state | LoginItemModel | `errorMessage`, `refresh()` after failure | — |
| 8.1 | Sections Design, Sprache, Allgemein | SettingsView, SettingsWindowController | toolbar-style `NSTabViewController` | — |
| 8.2 | German labels | Localizable.xcstrings, views | German source strings | — |
| 8.3 | Translatable texts | Localizable.xcstrings | String Catalog | — |
| 8.4 | Immediate apply | SettingsStore | write-through setters | — |
| 8.5 | Restore at launch | SettingsStore | `init(defaults:)` loads | — |
| 8.6 | Invalid setting → default per key | SettingsStore | per-key validation | — |
| 8.7 | Keyboard and VoiceOver | Settings views, PlacementPreview | `accessibilityLabel`, standard controls | — |
| 9.1 | arm64, macOS 14 | Project build settings | `ARCHS`, `MACOSX_DEPLOYMENT_TARGET` | — |
| 9.2 | No entitlements | Project build settings, OverlayWindow | no entitlements file, sandbox off | — |
| 9.3 | No original assets | All resources | SF Symbol menu icon, system fonts, Raleway fetched from upstream | — |
| 9.4 | CI builds and tests app | build-main.yml, shared scheme | `xcodebuild test` | — |
| 9.5 | Engine tests at most once | Shared scheme test action | `TickeTackTests` only | — |
| 9.6 | Manual checklist | docs/manual-test-checklist.md | — | — |

## Components and Interfaces

| Component | Domain/Layer | Intent | Req Coverage | Key Dependencies (P0/P1) | Contracts |
| --- | --- | --- | --- | --- | --- |
| MinuteBoundary | Clock / pure | Minute start and next boundary | 2.1 | Foundation (P0) | Service |
| MinuteScheduling, TimerMinuteScheduler | Clock / adapter | One-shot tick at a date | 2.1, 2.8 | Foundation `Timer` (P0) | Service |
| MinuteClock | Clock / model | Owns `currentMinute` | 1.4, 2.1–2.6, 2.8 | MinuteScheduling (P0) | Service, State |
| SystemTimeEventMonitor | Clock / adapter | System time events → handler | 2.3–2.6 | NotificationCenter, NSWorkspace (P0) | Event |
| PhraseProvider | Phrase / model | Phrase text for current minute | 1.4, 1.10, 2.2, 2.5, 2.7 | MinuteClock, SettingsStore, TimePhraseEngine (P0) | Service, State |
| Value types (TextPlacement, RGBAColor, MonitorSelection, TextStyle) | Settings / values | Typed preferences | 3.7, 4.2–4.4, 4.9–4.13 | SwiftUI (P1) | State |
| SettingsStore | Settings / model | Persisted, validated preferences | 1.10, 3.4, 4.7, 5.3, 5.4, 8.4–8.6 | UserDefaults (P0), VariantCatalog (P0) | Service, State |
| Settings views | Settings / UI | German settings window | 3.1, 4.1–4.4, 4.10, 4.12, 5.1, 5.2, 5.5, 7.1, 7.4, 7.5, 8.1, 8.2, 8.7 | SettingsStore, LoginItemModel, FontResolver (P0) | — |
| ScreenDescriptor, ScreenProviding, SystemScreenProvider | Overlay / adapter | Screen snapshot | 3.1, 3.7 | AppKit `NSScreen` (P0) | Service |
| ScreenSelection | Overlay / pure | Which screens get overlays | 1.1, 3.2–3.4 | — | Service |
| OverlayPlan | Overlay / pure | Diff of windows to create/update/remove | 3.5 | — | Service |
| OverlayLayout | Overlay / pure | Insets and text width | 4.5, 4.6 | — | Service |
| FontResolver | Overlay / adapter | Family → Font, fallback | 4.1, 4.8, 4.9 | AppKit `NSFontManager` (P0) | Service |
| Debouncer | Overlay / utility | Collapse bursts | 3.6 | Swift Concurrency (P0) | Service |
| PhraseOverlayView | Overlay / UI | Styled phrase text | 1.3, 1.9, 4.4–4.7, 4.11 | PhraseProvider, SettingsStore (P0) | — |
| OverlayWindow | Overlay / controller | Desktop-level click-through window | 1.2, 1.3, 1.5–1.8 | AppKit (P0) | State |
| OverlayController | Overlay / controller | Window lifecycle per display | 1.1, 3.5, 3.6, 3.8, 6.4 | ScreenProviding, Debouncer, OverlayPlan (P0) | Service, Event |
| LoginItemStatus, LoginItemService, SystemLoginItemService | LoginItem / adapter | SMAppService wrapper | 7.2, 7.3, 7.5 | ServiceManagement (P0) | Service |
| LoginItemModel | LoginItem / model | Toggle state, hint, error | 7.1–7.6 | LoginItemService (P0) | Service, State |
| TickeTackApp, AppDelegate, AppCoordinator, MenuBarMenu | App / composition | Lifecycle, wiring, menu | 6.1–6.6, 3.8 | all models (P0) | — |
| Project, scheme, CI step, checklist | Build | Build, test, verify | 6.5, 9.1–9.6 | Xcode 16+, GitHub Actions (P0) | Batch |

### Clock

#### MinuteBoundary

| Field | Detail |
| --- | --- |
| Intent | Pure minute arithmetic on absolute time |
| Requirements | 2.1 |

```swift
enum MinuteBoundary {
    /// Start of the absolute minute containing `date` (seconds and fractions dropped, UTC-based, zone-independent).
    static func startOfMinute(containing date: Date) -> Date
    /// The first minute boundary strictly after `date`.
    static func nextBoundary(after date: Date) -> Date
}
```

- Computed as `floor(timeIntervalSince1970 / 60) * 60`; all supported time zones have whole-minute offsets, so absolute and wall-clock minute boundaries coincide.
- Postcondition: `nextBoundary(after: d) > d` and `nextBoundary(after: d) - startOfMinute(containing: d) == 60`.

#### MinuteScheduling and TimerMinuteScheduler

| Field | Detail |
| --- | --- |
| Intent | Run an action once at a given date |
| Requirements | 2.1, 2.8 |

```swift
@MainActor
protocol MinuteScheduling: AnyObject {
    /// Schedules `action` once at `date`; replaces any pending schedule.
    func schedule(at date: Date, _ action: @escaping @MainActor () -> Void)
    func cancel()
}

@MainActor
final class TimerMinuteScheduler: MinuteScheduling { init(tolerance: TimeInterval = 0.1) }
```

- `TimerMinuteScheduler` creates `Timer(fire:interval:0:repeats:false)`, sets `tolerance`, adds it to `RunLoop.main` in `.common` mode, and enters main-actor isolation with `MainActor.assumeIsolated`. At most one timer exists (2.8).

#### MinuteClock

| Field | Detail |
| --- | --- |
| Intent | Single source of the current wall-clock minute |
| Requirements | 1.4, 2.1, 2.3, 2.4, 2.5, 2.6, 2.8 |

**Contracts**: Service [x] / State [x]

```swift
@MainActor @Observable
final class MinuteClock {
    private(set) var currentMinute: Date
    init(now: @escaping @MainActor () -> Date, scheduler: any MinuteScheduling)
    /// Recomputes `currentMinute` from `now()` and re-arms the scheduler for the next boundary.
    func refresh()
    func start()   // refresh() and begin ticking
    func stop()    // cancel scheduler
}
```

- `currentMinute` is assigned only when its value changes, so observers are not notified within the same minute (2.2).
- Each scheduled tick calls `refresh()`; therefore a late or early-woken tick self-corrects.

#### SystemTimeEventMonitor

| Field | Detail |
| --- | --- |
| Intent | Translate system time events into one handler call |
| Requirements | 2.3, 2.4, 2.5, 2.6 |

**Contracts**: Event [x]

```swift
@MainActor
final class SystemTimeEventMonitor {
    enum Event: Sendable, Equatable { case didWake, screensDidWake, clockChanged, timeZoneChanged, dayChanged, localeChanged }
    init(center: NotificationCenter = .default, workspaceCenter: NotificationCenter, handler: @escaping @MainActor (Event) -> Void)
    func start()
    func stop()
}
```

- Subscribed events: `NSWorkspace.didWakeNotification`, `NSWorkspace.screensDidWakeNotification` on `workspaceCenter` (production: `NSWorkspace.shared.notificationCenter`); `.NSSystemClockDidChange`, `.NSSystemTimeZoneDidChange`, `.NSCalendarDayChanged`, `NSLocale.currentLocaleDidChangeNotification` on `center`.
- Observers use `queue: .main` and `MainActor.assumeIsolated`. `stop()` removes all observers.
- Coordinator handler: for `.timeZoneChanged` call `NSTimeZone.resetSystemTimeZone()` first; for every event call `MinuteClock.refresh()` and `PhraseProvider.recompute()` (needed when the minute value is unchanged but zone or locale changed).

### Phrase

#### PhraseProvider

| Field | Detail |
| --- | --- |
| Intent | Ask the engine for the phrase of the current minute |
| Requirements | 1.4, 1.10, 2.2, 2.5, 2.7 |

**Contracts**: Service [x] / State [x]

```swift
@MainActor @Observable
final class PhraseProvider {
    private(set) var phrase: String
    init(clock: MinuteClock, settings: SettingsStore, calendar: @escaping @MainActor () -> Calendar)
    /// Recomputes `phrase`; called automatically on changes of clock.currentMinute and settings.variant.
    func recompute()
}
```

- Computation: `try PhraseEngine.phrase(for: clock.currentMinute, calendar: calendar(), variant: settings.variant, seed: PhraseEngine.minuteSeed(for: clock.currentMinute))`.
- On `PhraseError.unknownVariant`: call `settings.resetVariant()` (sets `SettingsStore.defaultVariant`), then compute again with the default; the default is always known by the engine catalog (1.10).
- Change tracking via `withObservationTracking` on `clock.currentMinute` and `settings.variant`, re-armed after each change; style changes do not recompute the phrase (2.2).
- Production calendar: `{ Calendar.autoupdatingCurrent }`. The engine never reads the clock; this type never reads `Date()` either (it uses `clock.currentMinute`).

### Settings

#### Value types

```swift
/// Where the phrase sits inside the allowed area: (0, 0) = top-leading, (1, 1) = bottom-trailing.
/// The phrase's own point (x, y) is aligned with the area's point (x, y), so every value in 0…1 keeps the
/// whole phrase inside the area, and the nine old positions map exactly to x, y ∈ {0, 0.5, 1}.
struct TextPlacement: Codable, Hashable, Sendable {
    var x: Double                                          // clamped to 0…1 on init and decode
    var y: Double
    static let center: TextPlacement                       // (0.5, 0.5)
    static let keyboardStep: Double = 0.05
    init(x: Double, y: Double)
    init?(legacyPosition rawValue: String)                 // "topLeading" … "bottomTrailing" → corner/edge/center point
    /// Maps a point inside a rectangle of `size` (preview coordinates) to a placement, clamped to 0…1 (4.10).
    static func placement(at point: CGPoint, in size: CGSize) -> TextPlacement
    func moved(_ direction: MoveDirection) -> TextPlacement // ± keyboardStep, clamped (4.12)
    var textAlignment: TextAlignment { get }               // x < 1/3 leading, x > 2/3 trailing, else center
    var spokenDescription: String { get }                  // nearest of nine German words, e.g. "oben links", "Mitte" (4.12)
    enum MoveDirection: Sendable { case up, down, left, right }
}

struct RGBAColor: Codable, Hashable, Sendable {
    var red: Double; var green: Double; var blue: Double; var opacity: Double   // sRGB, 0...1, clamped on init
    static let white: RGBAColor
    init(red: Double, green: Double, blue: Double, opacity: Double)
    init(_ color: Color)                                   // via NSColor(color).usingColorSpace(.sRGB); falls back to white
    var color: Color { get }
}

enum MonitorSelection: Codable, Hashable, Sendable {
    case allDisplays
    case display(id: CGDirectDisplayID, name: String)      // name = last known localizedName, for labels when disconnected
}

struct TextStyle: Hashable, Sendable {
    var fontFamily: String?                                // nil = bundled Raleway Thin; FontResolver.systemFontFamily = system font
    var fontSize: Double                                   // clamped to sizeRange
    var color: RGBAColor
    var placement: TextPlacement
    static let sizeRange: ClosedRange<Double> = 12...200
    static let `default`: TextStyle                        // nil (Raleway Thin), 96, .white, .center
}
```

#### SettingsStore

| Field | Detail |
| --- | --- |
| Intent | Validated, persisted user preferences |
| Requirements | 1.10, 3.4, 4.2, 4.7, 4.9, 5.3, 5.4, 8.4, 8.5, 8.6 |

**Contracts**: Service [x] / State [x]

```swift
@MainActor @Observable
final class SettingsStore {
    static let defaultVariant: VariantID = .de2
    var variant: VariantID            // write-through
    var textStyle: TextStyle          // write-through; fontSize clamped on set
    var monitorSelection: MonitorSelection
    init(defaults: UserDefaults)      // loads and validates every key
    func resetVariant()
}
```

**State Management**

| Key | Type in UserDefaults | Valid when | Default |
| --- | --- | --- | --- |
| `variant` | `String` (VariantID rawValue) | `VariantCatalog.info(for:) != nil` | `de2` |
| `fontFamily` | `String`, absent = bundled Raleway Thin, `".SystemFont"` = system font | non-empty | absent |
| `fontSize` | `Double` | within 12…200 (out-of-range values are clamped) | 96 |
| `textColor` | `Data` (JSON `RGBAColor`) | decodes | white, opacity 1 |
| `textPlacement` | `Data` (JSON `TextPlacement`) | decodes; components clamped to 0…1 | center (0.5, 0.5) |
| `textPosition` (legacy, read once) | `String` | one of the nine old raw values | — |
| `monitorSelection` | `Data` (JSON `MonitorSelection`) | decodes | `allDisplays` |

- Each key is validated independently when the store loads; an invalid value is replaced by its default and rewritten, other keys keep their values (8.6). The `variant` setter writes through without validation (it accepts any `VariantID`); a variant that becomes unknown while the app runs is handled by `PhraseProvider` (engine throws `unknownVariant` → `resetVariant()`) (1.10).
- Setters write synchronously to `UserDefaults`; no save step (8.4). The stored single-display selection is never changed by the app when the display is absent (3.4).
- Migration (4.13): when `textPlacement` is absent and `textPosition` holds a known old value, the store loads `TextPlacement(legacyPosition:)`, writes `textPlacement` and removes `textPosition`. An unknown old value is removed and the default is used.
- Launch at login is not stored here; `SMAppService` is the source of truth.

#### Settings views

Summary-only UI components (no new boundaries):

- `SettingsView`: no longer a scene or `TabView`; it provides `SettingsTab` (German title, SF Symbol: "Design" `textformat`, "Sprache" `globe`, "Allgemein" `gearshape`) and `static func content(for:settings:loginItem:screenProvider:fontResolver:)`, which `SettingsWindowController` hosts per tab (change 2026-11-24, see below).
- `DesignSettingsView`: `Form` with `Picker("Schrift")` (entries "Raleway Thin (Standard)" = `nil`, "Systemschrift" = `FontResolver.systemFontFamily`, then `FontResolver.availableFamilies()` without the bundled family), `Slider` (no `step`: a stepped macOS slider draws one tick per step; the binding rounds to whole points) + `Stepper("Schriftgröße")` bound to `fontSize` 12…200, `ColorPicker("Textfarbe", supportsOpacity: true)`, `PlacementPreview` in a "Position" row. It receives `screenProvider` to pick the preview display.
- `PlacementPreview`: see the component block below.

#### PlacementPreview

| Field | Detail |
| --- | --- |
| Intent | Let the user place the phrase by dragging a marker on a scaled display preview |
| Requirements | 4.4, 4.10, 4.12 |

```swift
struct PlacementPreview: View {
    init(settings: SettingsStore, screen: ScreenDescriptor?)  // nil → 16:10 fallback preview
    /// The preview screen: first of ScreenSelection.targets(for: settings.monitorSelection, in: screens), else nil.
    static func previewScreen(selection: MonitorSelection, screens: [ScreenDescriptor]) -> ScreenDescriptor?
}
```

- Draws a rounded rectangle with the display's aspect ratio (width ≈ 260 pt), a dimmed band for the menu bar/Dock areas and a dashed outline of the allowed area (visible frame minus margin), all scaled by `previewWidth / screen.frame.width`.
- The marker is the selected variant's `samplePhrase` in the chosen font, color and `fontSize × scale` (minimum 6 pt), wrapped at `maxTextWidth × scale`, placed with `PlacementLayout` inside the allowed-area rectangle.
- `DragGesture(coordinateSpace: allowed area)`: during the drag a local `@State` placement moves the marker (`TextPlacement.placement(at:in:)`, clamped, 4.10); `onEnded` writes `settings.textStyle.placement` once (4.4). The overlay therefore moves on drop, not during the drag.
- Keyboard: `.focusable()` + `.onKeyPress` for the four arrow keys writes `placement.moved(_:)` (4.12). VoiceOver: one element labelled "Position", value `spokenDescription`, hint "Mit den Pfeiltasten verschieben"; `accessibilityAdjustableAction` moves right/left and named actions "Nach oben" / "Nach unten" move vertically.
- `LanguageSettingsView`: `List(VariantCatalog.all, selection:)` showing `displayName` (headline) and `samplePhrase` (secondary); accessibility label combines both (5.5).
- `GeneralSettingsView`: `Picker("Monitorauswahl")` with "Alle Monitore", one entry per current `ScreenDescriptor` by `name`, plus the stored absent display as "\(name) (nicht verbunden)"; `Toggle("TickeTack beim Anmelden öffnen")`; approval hint text with button "Systemeinstellungen öffnen"; error text in red with a warning icon (not color alone). Calls `loginItem.refresh()` and re-reads screens in `.onAppear` (7.4).

### Overlay

#### ScreenDescriptor, ScreenProviding, SystemScreenProvider

```swift
struct ScreenDescriptor: Hashable, Sendable {
    let displayID: CGDirectDisplayID
    let name: String
    let frame: CGRect          // global AppKit coordinates
    let visibleFrame: CGRect
    let isMain: Bool           // primary display (menu bar screen, NSScreen.screens.first)
}

@MainActor protocol ScreenProviding { func screens() -> [ScreenDescriptor] }
@MainActor struct SystemScreenProvider: ScreenProviding {}   // reads NSScreen.screens
```

- `SystemScreenProvider` skips any `NSScreen` without an `NSScreenNumber`.

#### ScreenSelection, OverlayPlan, OverlayLayout

| Field | Detail |
| --- | --- |
| Intent | Pure decisions behind window management |
| Requirements | 1.1, 3.2, 3.3, 3.4, 3.5, 4.5, 4.6 |

```swift
enum ScreenSelection {
    /// .allDisplays → all; .display(id) → that screen if present, else the main screen (or first screen); [] when no screens.
    static func targets(for selection: MonitorSelection, in screens: [ScreenDescriptor]) -> [ScreenDescriptor]
}

struct OverlayPlan: Equatable {
    let create: [ScreenDescriptor]
    let update: [ScreenDescriptor]
    let remove: Set<CGDirectDisplayID>
    static func make(existing: Set<CGDirectDisplayID>, targets: [ScreenDescriptor]) -> OverlayPlan
}

struct OverlayLayout: Equatable {
    static let margin: CGFloat = 48
    let insets: EdgeInsets     // window-local; top = frame.maxY - visibleFrame.maxY + margin, bottom = visibleFrame.minY - frame.minY + margin,
                               // leading = visibleFrame.minX - frame.minX + margin, trailing = frame.maxX - visibleFrame.maxX + margin
    let maxTextWidth: CGFloat  // max(visibleFrame.width - 2 * margin, 0)
    init(screen: ScreenDescriptor)
}
```

#### PlacementLayout

```swift
struct PlacementLayout: Layout {
    let placement: TextPlacement
    /// Origin of a subview of `size` inside `bounds`: bounds.origin + (bounds.size - size) × (x, y);
    /// a subview larger than the bounds is pinned to the bounds' origin on that axis.
    static func origin(for size: CGSize, in bounds: CGRect, placement: TextPlacement) -> CGPoint
}
```

- Proposes the bounds' size to its single subview (so the text wraps at its own `maxTextWidth`), takes all offered space, places the subview at `origin(for:in:placement:)`. Used by both `PhraseOverlayView` and `PlacementPreview`, so the preview matches the wallpaper (4.11).

#### FontResolver

```swift
@MainActor
struct FontResolver {
    static let systemFontFamily = ".SystemFont"            // stored value for "Systemschrift"; never a real family name
    static let bundledFontName = "Raleway-Thin"            // PostScript name of Resources/Fonts/Raleway-Thin.ttf
    init(fontManager: NSFontManager = .shared, bundle: Bundle = .main)
    func availableFamilies() -> [String]                   // sorted, de-duplicated, no "."-prefixed families, no "Raleway" from the bundle
    func isInstalled(_ family: String) -> Bool
    /// nil → bundled Raleway Thin; systemFontFamily → system font, light weight; installed family → regular weight;
    /// anything that cannot be resolved → system font, light weight (4.8).
    func font(family: String?, size: Double) -> Font
}
```

- The bundled font is registered once per process with `CTFontManagerRegisterFontsForURL(url, .process, nil)` from `Bundle.main.url(forResource: "Raleway-Thin", withExtension: "ttf", subdirectory: "Fonts")`; a failed registration is logged once and leads to the system fallback. Runtime registration keeps the generated Info.plist unchanged (no `ATSApplicationFontsPath`). The synchronized folder copies `Resources/Fonts/` flat into `Contents/Resources/`, so the lookup tries the `Fonts` subdirectory first and then the bundle root.
- The font is fetched from upstream (github.com/impallari/Raleway, v3.000 Fontlab TTF, family "Raleway", style "Thin"), not copied from `original/` (9.3). It is shipped unmodified, so the Reserved Font Name "Raleway" is respected (4.14).
- Installed family: `NSFontManager.font(withFamily:traits:[] ,weight: 5, size:)`; if nil, fall back to `.system(size:weight:.light)` (4.8).

#### Debouncer

```swift
@MainActor
final class Debouncer {
    init(delay: Duration)                                      // production 0.5 s
    func schedule(_ action: @escaping @MainActor () -> Void)   // cancels a pending action, runs after `delay`
    func cancel()
}
```

#### PhraseOverlayView

Summary-only: `Text(phraseProvider.phrase)` with `FontResolver.font`, `foregroundStyle(style.color.color)`, `multilineTextAlignment(placement.textAlignment)`, a private max-width layout that offers the text at most `layout.maxTextWidth` but keeps the text's own size (a plain `frame(maxWidth:)` would widen a short phrase to the full width and cancel the x placement), placed by `PlacementLayout(placement:)` that fills the window inside `.padding(layout.insets)`; `.shadow(color: .black.opacity(0.35), radius: 3, x: 0, y: 1)` (1.9); no background; `accessibilityHidden(true)` because the window is not interactive. Re-renders automatically when the phrase or style changes (4.7, 2.7).

#### OverlayWindow

| Field | Detail |
| --- | --- |
| Intent | Desktop-level, transparent, click-through window for one screen |
| Requirements | 1.2, 1.3, 1.5, 1.6, 1.7, 1.8 |

**Contracts**: State [x]

```swift
@MainActor
final class OverlayWindow: NSWindow {
    static let desktopLevel = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
    init(screen: ScreenDescriptor, content: some View)
    func update(screen: ScreenDescriptor, content: some View)   // setFrame(screen.frame, display: true) + replace root view
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
```

- Configuration: `styleMask = .borderless`, `backing = .buffered`, `level = desktopLevel`, `collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]`, `ignoresMouseEvents = true`, `isOpaque = false`, `backgroundColor = .clear`, `hasShadow = false`, `isReleasedWhenClosed = false`, `animationBehavior = .none`, `isExcludedFromWindowsMenu = true`, frame = `screen.frame`, `contentView = NSHostingView(rootView:)` with `sizingOptions = []`. Shown with `orderFrontRegardless()` (agent app is not active).

#### OverlayController

| Field | Detail |
| --- | --- |
| Intent | Keep exactly one overlay per target screen |
| Requirements | 1.1, 3.5, 3.6, 3.8, 6.4 |

**Contracts**: Service [x] / Event [x]

```swift
@MainActor
final class OverlayController {
    init(screens: any ScreenProviding, settings: SettingsStore, phrase: PhraseProvider,
         fontResolver: FontResolver, debouncer: Debouncer, center: NotificationCenter = .default)
    func start()                       // reconcile() and observe screen changes
    func reconcile()                   // plan by display ID; create, update, order out and drop removed windows
    func scheduleReconcile()           // via debouncer (screen-change notifications)
    func tearDown()                    // order out all windows, stop observing
    var displayIDs: Set<CGDirectDisplayID> { get }   // for tests and diagnostics
}
```

- Subscribed event: `NSApplication.didChangeScreenParametersNotification` → `scheduleReconcile()` (3.6).
- Monitor selection change: `AppCoordinator` observes `settings.monitorSelection` with `withObservationTracking` and calls `reconcile()` directly (3.8).
- Windows are keyed by `CGDirectDisplayID`; the view per window gets that screen's `OverlayLayout`.

### Login item

#### Menu bar visibility and settings window (change 2026-11-24)

| Field | Detail |
| --- | --- |
| Intent | Let the user hide the menu bar item and still reach the settings by opening the app again |
| Requirements | 6.1, 6.3, 6.7–6.11 |

- **Why not the SwiftUI `Settings` scene**: with the menu bar item hidden, no SwiftUI view is alive to call `openSettings`. On macOS 27 (checked in the test host) `NSApp.sendAction(showSettingsWindow:)` only logs "Please use SettingsLink for opening the Settings scene" and opens nothing. The settings window therefore moves to AppKit.

```swift
@MainActor
final class SettingsWindowController {
    init(settings: SettingsStore, loginItem: LoginItemModel, screenProvider: any ScreenProviding,
         fontResolver: FontResolver = FontResolver(), activate: @escaping @MainActor () -> Void = { NSApp.activate() })
    private(set) var window: NSWindow?                   // created on first show, kept (isReleasedWhenClosed = false)
    func show()                                          // create if needed, center on first show, activate, makeKeyAndOrderFront
}
```

- The window's content view controller is an `NSTabViewController` with `tabStyle = .toolbar`, one `NSTabViewItem` per `SettingsTab` (label = title, image = `NSImage(systemSymbolName:)`) hosting `NSHostingController(rootView: SettingsView.content(for:...))`. This gives the same toolbar tabs as the SwiftUI `Settings` scene, and the window title follows the selected tab. Every tab gets the design tab's size (measured once through `sizingOptions = .preferredContentSize`, then fixed with `sizingOptions = []` and `preferredContentSize`), so switching tabs never resizes the window (user request 2026-11-24). Style mask `[.titled, .closable]`, width `SettingsView.width`.
- `AppCoordinator` owns one `SettingsWindowController` and exposes `showSettings()`.
- `MenuBarMenu` gets an injected `openSettings: @MainActor () -> Void` (production: `AppDelegate.shared?.coordinator?.showSettings()`) instead of `@Environment(\.openSettings)`. Activation moves into `show()`.
- `AppDelegate.applicationShouldHandleReopen(_:hasVisibleWindows:)` calls `coordinator?.showSettings()` and returns `false` (6.9). The first launch does not call it, so the app starts in the background.
- `TickeTackApp` drops the `Settings` scene and uses `MenuBarExtra(_:systemImage:isInserted:)` bound to `settings.isMenuBarItemShown` (default `true` without a coordinator). When the user ⌘-drags the item out of the menu bar, the system writes `false` through the binding (6.11).
- `SettingsStore.isMenuBarItemShown: Bool`, key `showsMenuBarItem` (`Bool`, absent = `true`, a non-Bool value is replaced by `true` and rewritten), written immediately (6.7, 8.4, 8.6).
- `GeneralSettingsView` adds `Toggle("Symbol in der Menüleiste anzeigen")`, then the hint "Ist das Symbol ausgeblendet, öffne TickeTack erneut, zum Beispiel über Spotlight, um diese Einstellungen zu zeigen." (6.8), and a `Button("TickeTack beenden")` with an injected terminate action (6.10).
- **Tests**:
    - `SettingsStoreTests`: default `true`, round-trip, invalid value replaced.
    - `SettingsWindowControllerTests`: `show()` creates one toolbar-style window with three tabs and the German labels, a second `show()` reuses it, and `activate` is called. The window is closed after each test.
    - `GeneralSettingsViewTests`: the toggle binding writes the store, and the quit button calls the injected terminate action.
    - `MenuBarMenuTests`: the settings item calls the injected action.
    - `AppDelegateTests`: re-open calls the injected show action and returns `false`.
    - Manual checklist: hide, re-open via Spotlight, ⌘-drag removal, quit from the settings.

#### LoginItemService, SystemLoginItemService, LoginItemModel

| Field | Detail |
| --- | --- |
| Intent | Launch-at-login state and actions for the settings UI |
| Requirements | 7.1, 7.2, 7.3, 7.4, 7.5, 7.6 |

**Contracts**: Service [x] / State [x]

```swift
enum LoginItemStatus: Sendable, Equatable { case enabled, notRegistered, requiresApproval, notFound }

@MainActor protocol LoginItemService {
    var status: LoginItemStatus { get }
    func register() throws
    func unregister() throws
    func openSystemSettings()
}

@MainActor struct SystemLoginItemService: LoginItemService   // SMAppService.mainApp; openSystemSettingsLoginItems()

@MainActor @Observable
final class LoginItemModel {
    private(set) var status: LoginItemStatus
    private(set) var errorMessage: String?
    var isEnabled: Bool { get }              // status == .enabled || status == .requiresApproval
    var needsApproval: Bool { get }          // status == .requiresApproval
    init(service: any LoginItemService)
    func refresh()                           // re-read status, keep errorMessage
    func setEnabled(_ enabled: Bool)         // register/unregister; on error set localized message; always refresh()
    func openSystemSettings()
}
```

- The toggle starts off for a new install because `SMAppService.mainApp.status` is `.notRegistered` until the user turns it on (7.1).
- Error messages are German strings from the catalog ("Anmeldeobjekt konnte nicht geändert werden.") plus the system error's `localizedDescription`; no stack traces.

### App

Summary-only composition components:

- `TickeTackApp`: `@main`; `@NSApplicationDelegateAdaptor(AppDelegate.self)`; `MenuBarExtra("TickeTack", systemImage: "text.bubble")` containing `MenuBarMenu`; no `Settings` scene: the settings window is the AppKit `SettingsWindowController` owned by `AppCoordinator` (change 2026-11-24).
- `AppDelegate`: holds `private(set) var coordinator: AppCoordinator?` and exposes `static weak var shared: AppDelegate?`, set to `self` in `init`. `NSApp.delegate` is SwiftUI's adaptor object, not `AppDelegate`, so hosted tests reach the instance through `AppDelegate.shared`. Unless the process is a unit-test host (`ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil`), its `init` sets `coordinator = AppCoordinator.production()` and `applicationDidFinishLaunching` calls `coordinator?.start()`. In the test host the production coordinator is never constructed, so no `SettingsStore(defaults: .standard)`, no `SystemLoginItemService` / `SMAppService` status read, no timer and no window exists; hosted tests build their own coordinators with injected fakes. `applicationWillTerminate` calls `coordinator?.stop()`.
- `TickeTackApp` scenes tolerate a nil coordinator: the `MenuBarExtra` label is static, and the menu content renders only `if let coordinator = appDelegate.coordinator` (in the test host it is empty).
- `AppCoordinator`: owns and wires all models and controllers; `start()` / `stop()`. Its designated initializer takes every dependency so wiring is testable with fakes:

```swift
@MainActor
final class AppCoordinator {
    let settings: SettingsStore
    let clock: MinuteClock
    let phrase: PhraseProvider
    let loginItem: LoginItemModel
    let overlay: OverlayController
    let screens: any ScreenProviding
    init(defaults: UserDefaults, scheduler: any MinuteScheduling, now: @escaping @MainActor () -> Date,
         calendar: @escaping @MainActor () -> Calendar, screens: any ScreenProviding, loginService: any LoginItemService,
         notificationCenter: NotificationCenter, workspaceCenter: NotificationCenter, debounceDelay: Duration)
    /// Production wiring: `.standard` defaults, `TimerMinuteScheduler()`, `{ Date() }`, `{ .autoupdatingCurrent }`,
    /// `SystemScreenProvider()`, `SystemLoginItemService()`, `.default`, `NSWorkspace.shared.notificationCenter`, 0.5 s.
    static func production() -> AppCoordinator
    func start()   // settings loaded; clock, event monitor, phrase provider, overlay controller started; selection observed
    func stop()
}
```

  `production()` is the only place that touches real system singletons.
- `MenuBarMenu`: `Button("Einstellungen…")` with `⌘,` calls `openSettings()` then `NSApp.activate()`; `Divider`; `Button("TickeTack beenden")` with `⌘Q` calls `NSApp.terminate(nil)`.

### Build and verification

- **Project**: targets `TickeTack` (application, bundle ID `de.ticketack.TickeTack`, product name TickeTack) and `TickeTackTests` (unit-test bundle, `TEST_HOST = $(BUILT_PRODUCTS_DIR)/TickeTack.app/Contents/MacOS/TickeTack`, `BUNDLE_LOADER = $(TEST_HOST)`). Shared build settings: `MACOSX_DEPLOYMENT_TARGET = 14.0`, `ARCHS = arm64`, `SWIFT_VERSION = 6.0`, `SWIFT_STRICT_CONCURRENCY = complete`, `GENERATE_INFOPLIST_FILE = YES`, `INFOPLIST_KEY_LSUIElement = YES`, `INFOPLIST_KEY_CFBundleDisplayName = TickeTack`, `ENABLE_HARDENED_RUNTIME = NO`, `ENABLE_APP_SANDBOX = NO`, no entitlements file, `CODE_SIGN_STYLE = Automatic`, `CODE_SIGN_IDENTITY = -`, `DEVELOPMENT_TEAM` empty, `SWIFT_EMIT_LOC_STRINGS = YES`, `developmentRegion = de`, `knownRegions = (de, Base)`. The `TimePhraseEngine` package product links into the `TickeTack` app target only; `TickeTackTests` is hosted (`TEST_HOST` / `BUNDLE_LOADER`) and imports `TimePhraseEngine` through the host app without linking it a second time. The smoke test of task 1.1 proves `import TimePhraseEngine` compiles in the test target.
- **Scheme**: `TickeTack.xcscheme` (shared): build action TickeTack; test action with testable `TickeTackTests` only; launch action TickeTack.
- **CI**: see Modified Files. `xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` builds the app (including the engine library) and runs only app tests; the engine spec's separate step runs engine tests once (9.5).
- **Manual checklist** (`docs/manual-test-checklist.md`): for each item record macOS version, date and result: (1) phrase visible above wallpaper, below desktop icons; icons clickable and draggable through the text; (2) Stage Manager on with "Show Desktop Items" off; (3) "Click wallpaper to reveal desktop" on (Always and Only in Stage Manager); (4) three Spaces plus a full-screen app — phrase on each desktop, no sliding; (5) Mission Control and `⌘Tab`/`⌘\`` — overlay not listed; (6) two displays: all, one, unplug selected display (falls back to main), replug (returns), change resolution and arrangement; (7) sleep/wake and display sleep — correct minute within 1 s after unlock; (8) change clock and time zone in System Settings; (9) launch at login on/off, also toggled in System Settings › Login Items, re-open settings; (10) VoiceOver walkthrough of all three tabs and keyboard-only operation; (11) repeat (1)–(7) on macOS 26.

## Data Models

### Domain Model

- Aggregate: `SettingsStore` (variant, text style, monitor selection) — the single source of user preferences; views and controllers observe it.
- Value objects: `TextStyle`, `TextPlacement`, `RGBAColor`, `MonitorSelection`, `ScreenDescriptor`, `OverlayPlan`, `OverlayLayout`, `LoginItemStatus`.
- Derived state (not persisted): `MinuteClock.currentMinute`, `PhraseProvider.phrase`, `LoginItemModel.status`.
- Invariants: `fontSize ∈ 12…200`; after loading, `variant` is known to `VariantCatalog` (later writes are not validated; the phrase provider resets an unknown variant at runtime); colors are sRGB components in 0…1; one overlay window per target display ID.

### Data Contracts & Integration

- `MonitorSelection` JSON: `{"allDisplays":{}}` or `{"display":{"id":4280324,"name":"LG UltraFine"}}` (Swift synthesized `Codable` for enums with associated values). `RGBAColor` JSON: `{"red":1,"green":1,"blue":1,"opacity":1}`.
- `VariantID` stored as its raw string, compatible with the engine's single-value `Codable` contract.
- Engine call contract: inputs `currentMinute`, `Calendar.autoupdatingCurrent`, `settings.variant`, `PhraseEngine.minuteSeed(for: currentMinute)`; output non-empty `String` or `PhraseError.unknownVariant`.

## Error Handling

### Error Strategy

| Situation | Response | Requirement |
| --- | --- | --- |
| Stored variant unknown at load | Replace with `de2` and rewrite | 8.6, 1.10 |
| Engine throws `unknownVariant` at runtime | `resetVariant()`, recompute with default | 1.10 |
| Stored value undecodable / out of range | Per-key default (size clamped) | 8.6 |
| Selected font family not installed | System font, light weight | 4.8 |
| Selected display absent | Overlay on main display, selection kept | 3.4 |
| No screens reported (headless moment) | No windows; next screen-change reconcile restores them | 3.5 |
| `register()` / `unregister()` throws | German error text + system description in settings; status re-read | 7.6 |
| Login item requires approval | Hint text and "Systemeinstellungen öffnen" | 7.5 |

- No force unwraps, `try!`, `fatalError` or implicitly unwrapped optionals in app sources (lint rules `NeverForceUnwrap`, `NeverUseForceTry`, `NeverUseImplicitlyUnwrappedOptionals`).

### Monitoring

- `os.Logger` (subsystem = bundle ID) at `.debug` for reconcile plans and clock refresh reasons, `.error` for login item failures. No personal data is logged.

## Testing Strategy

All automated tests use Swift Testing in `TickeTackTests`, are `@MainActor` where they touch models, and run via `xcodebuild test -scheme TickeTack -destination 'platform=macOS'`.

### Unit Tests

- `MinuteBoundaryTests`: `startOfMinute` drops seconds (12:34:59.999 → 12:34:00); `nextBoundary` from 12:34:00 is 12:35:00 and from 12:34:59.9 is 12:35:00 (2.1).
- `MinuteClockTests` with `FakeMinuteScheduler` and a mutable fake `now`: `start()` schedules the next boundary; firing the tick advances `currentMinute`; `refresh()` after a simulated clock jump (now moved back 2 h) sets the new minute and reschedules; repeated `refresh()` within one minute keeps `currentMinute` unchanged and only one pending schedule exists (2.1, 2.2, 2.4, 2.8).
- `SystemTimeEventMonitorTests`: posting each of the six notifications on injected private `NotificationCenter`s calls the handler with the matching event; after `stop()` no calls (2.3–2.6).
- `PhraseProviderTests` (real engine): phrase equals `PhraseEngine.phrase(... seed: minuteSeed)` for a fixed minute; equal across repeated recompute within a minute; changes after variant change to `de3` (awaited through the observation change, not asserted synchronously); uses supplied calendar time zone (Berlin vs. Los Angeles give different hour words); an unknown stored variant id resets settings to `de2` and yields a `de2` phrase (1.4, 1.10, 2.2, 2.5, 2.7).
- `SettingsStoreTests` with `TestDefaults`: defaults on empty store (`de2`, 96 pt, white, centered, all displays, `fontFamily` absent = Raleway Thin) (4.9, 5.4); round-trip of every key through a new store instance (8.5); invalid variant, bad JSON, size 500 and size 3 each fall back/clamp while other keys keep values (8.6); setters write immediately (8.4); absent display selection is preserved (3.4).
- `SettingsStoreTests` migration: each of the nine old `textPosition` values loads as its point and is rewritten as `textPlacement` with the old key removed; an unknown old value falls back to center (4.13).
- `TextPlacementTests`: clamping on init and decode; legacy mapping for all nine values; `placement(at:in:)` at corners, center and outside the area (4.10); `moved` steps and stops at the edges; `spokenDescription` for the nine regions; `textAlignment` thirds (4.12).
- `PlacementLayoutTests`: origin at (0,0), (0.5,0.5), (1,1) and for an oversized subview (4.5, 4.11).
- `PlacementPreviewTests`: hosted render; `previewScreen` for all displays, a single present display and an absent one (fallback to main).
- `RGBAColorTests`, `MonitorSelectionTests`: color clamping and JSON round-trip; selection JSON round-trip (4.3, 3.7).
- `ScreenSelectionTests`: all displays → all; connected single → that one; missing single → main; missing single and no main flag → first; empty screens → empty (1.1, 3.2–3.4).
- `OverlayPlanTests`: add, remove, keep-and-update, identical sets, empty → empty (3.5).
- `OverlayLayoutTests`: a 1512×982 screen with 24 pt menu bar and 70 pt bottom Dock yields the expected insets including margin; side Dock yields leading/trailing inset; `maxTextWidth` never negative (4.5, 4.6).
- `FontResolverTests`: `nil` resolves to the bundled Raleway Thin (the font registers and its PostScript name is `Raleway-Thin`); `systemFontFamily` and `"No Such Font Family"` resolve to the system fallback; the bundled family is not listed twice; the bundle contains `Fonts/OFL.txt` (4.14); an installed family ("Helvetica Neue") is reported installed and listed (4.1, 4.8).
- `DebouncerTests`: three `schedule` calls within the delay run the action once; a call after the delay runs again (3.6).
- `LoginItemModelTests` with `FakeLoginItemService`: initial `.notRegistered` → toggle off (7.1); `setEnabled(true)` calls `register()` and refreshes (7.2); `setEnabled(false)` calls `unregister()` (7.3); external status change visible after `refresh()` (7.4); `.requiresApproval` → `needsApproval` (7.5); thrown error → `errorMessage` set and status re-read (7.6).
- `OverlayWindowTests`: a created window has the specified level, collection behavior, `ignoresMouseEvents`, transparency, shadow off, `isExcludedFromWindowsMenu`, cannot become key, frame equals the screen frame, and hosting view sizing options are empty (1.2, 1.3, 1.5–1.7).
- `LocalizationCatalogTests`: the bundle's development localization is `de`; sample keys ("Einstellungen…", "TickeTack beenden", "Alle Monitore") are looked up with a sentinel default value (`Bundle.main.localizedString(forKey:value:"__missing__",table:nil)`) and must not return the sentinel, proving the entries exist in the compiled table (8.2, 8.3). The German entries are added to `Localizable.xcstrings` explicitly (one task owns the file, see String Catalog ownership below); the lookup test is the gate. Automatic extraction into the catalog is not relied upon, because command-line builds are not guaranteed to write back to the catalog.
- Settings view tests (`DesignSettingsViewTests`, `LanguageSettingsViewTests`, `GeneralSettingsViewTests`): each view is hosted in an `NSHostingView` with an isolated `SettingsStore` and the test fakes and laid out without errors; model-level effects are asserted (size set via the bound value is clamped and stored immediately; the language tab's row count and order equal `VariantCatalog.all` (not a hard-coded count); selecting a variant updates `settings.variant`; approval and error states of `LoginItemModel` are exposed to the view) (4.1–4.4, 5.1–5.3, 7.5, 7.6, 8.4).
- `TestHostTests`: inside the test host, `AppDelegate.shared` is non-nil and its `coordinator` is nil (no production coordinator was constructed), so no production-created overlay window exists. It does not assert a global window count, because other suites create windows. Window hygiene: every test that creates windows (`OverlayWindowTests`, `OverlayControllerTests`, `SettingsPropagationTests`) closes or tears down each window it creates before returning, and these suites are marked `.serialized`.

### Integration Tests

- `OverlayControllerTests` (hosted, real `OverlayWindow`, `FakeScreenProvider`): `start()` with two screens and `.allDisplays` creates two windows; switching selection to one display and calling `reconcile()` leaves one; removing that display from the fake falls back to the main display; re-adding it to the fake and calling `reconcile()` leaves only that display (3.4, returns on reconnect); `tearDown()` leaves none (1.1, 3.2–3.5, 3.8, 6.4).
- `SettingsPropagationTests` (App/, `AppCoordinator` built with isolated defaults, `FakeMinuteScheduler`, `FakeScreenProvider`, `FakeLoginItemService` and private notification centers): changing `settings.monitorSelection` reconciles the overlay controller's display IDs; changing `settings.variant` updates `phrase.phrase`; posting a time-zone-change notification triggers a clock refresh and phrase recompute (2.5, 2.7, 3.8, 4.7). Observation-driven effects are asynchronous, so each test awaits the change (a `withObservationTracking`-based helper, or a confirmation / polling with a timeout) instead of asserting synchronously.

### Manual and CI Verification

- Manual checklist items (9.6) cover 1.2, 1.5–1.8, 2.3–2.6, 3.5, 6.1–6.5, 7.x, 8.7 end-to-end.
- CI (9.4, 9.5): the app step runs `TickeTackTests` only; a reviewer confirms the scheme's test action lists no engine test target.

### Performance

- Idle CPU: no timers other than one per minute; target < 0.1 % average CPU and no wakeups beyond the minute tick (checked once with Activity Monitor during manual testing).
- Phrase update latency at the minute boundary: ≤ 0.1 s timer tolerance plus one SwiftUI render, well under the 1 s budget.

## Security Considerations

- No network access, no sandbox entitlements, no stored secrets. Settings contain only display preferences.
- The overlay window never becomes key and ignores mouse events, so it cannot capture input.
