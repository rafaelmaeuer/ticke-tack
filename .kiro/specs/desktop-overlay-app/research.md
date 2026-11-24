# Research & Design Decisions

## Summary

- **Feature**: `desktop-overlay-app`
- **Discovery Scope**: New Feature (greenfield app target, first Xcode project in the repository) with one upstream integration (`time-phrase-engine`).
- **Key Findings**:
    - A borderless, transparent, click-through window per screen at `CGWindowLevelForKey(.desktopWindow) + 1` with `[.canJoinAllSpaces, .stationary, .ignoresCycle]` draws above the wallpaper and below desktop icons on every Space and needs no entitlements (same technique as the original, Übersicht and Plash).
    - `Timer` fire dates are based on a monotonic clock that pauses during sleep and does not follow wall-clock changes, so a one-shot timer to the next minute boundary must be re-armed on wake, clock, time zone, day and locale events.
    - Xcode 16 file-system-synchronized groups (`objectVersion = 77`) make a hand-authored `project.pbxproj` feasible: source folders are referenced once, files inside them are picked up automatically, so implementation tasks can add Swift files without editing the project file.

## Research Log

### Desktop-level overlay windows

- **Context**: Requirement 1 (phrase on the desktop, click-through, all Spaces, not in window lists).
- **Sources Consulted**: Apple documentation for `NSWindow.Level`, `CGWindowLevelForKey`, `NSWindow.CollectionBehavior`, `NSHostingView.sizingOptions`; the original app's behavior (screenshots in `original/Images/`, read-only); open-source desktop overlays (Übersicht, Plash) as prior art; viability findings supplied with the batch request.
- **Findings**:
    - Level `CGWindowLevelForKey(.desktopWindow) + 1` sits above the wallpaper and below Finder's desktop icon window (`.desktopIconWindow`).
    - `[.canJoinAllSpaces, .stationary, .ignoresCycle]` shows the window on every Space, keeps it fixed during Mission Control / Space switches, and excludes it from `⌘` window cycling. `isExcludedFromWindowsMenu = true` removes it from the Window menu.
    - `ignoresMouseEvents = true` passes every mouse event through; `isOpaque = false`, `backgroundColor = .clear`, `hasShadow = false` make it invisible except for drawn content; `animationBehavior = .none` avoids zoom-in animations on creation; `isReleasedWhenClosed = false` is required when the controller owns the window under ARC.
    - `NSHostingView.sizingOptions = []` stops SwiftUI from resizing the window to the text's intrinsic size; the window frame stays `screen.frame`.
    - Stage Manager with "Show Desktop Items" off and "click wallpaper to reveal desktop" (macOS 14+) behave differently from classic desktop; only manual testing can confirm visibility. macOS 26 must be checked manually as well.
- **Implications**: `OverlayWindow` encapsulates this configuration in one place; behavior is verified by a manual checklist (9.6), configuration values by a unit test.

### Screens and their identity

- **Context**: Requirement 3 (monitor selection, display changes).
- **Findings**:
    - `NSScreen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")]` yields the `CGDirectDisplayID` (`UInt32`), stable for a physical display while it is connected and normally across reconnects.
    - `NSScreen.localizedName` (macOS 10.15+) is the name macOS shows in System Settings.
    - `NSApplication.didChangeScreenParametersNotification` fires several times for one physical change (arrangement, resolution, mirroring); debouncing ~0.5 s collapses bursts.
    - `screen.visibleFrame` excludes the menu bar and Dock; `screen.frame` is the full display.
- **Implications**: `ScreenDescriptor` value type keyed by display ID; the stored single-display selection keeps the ID plus the last known name to label it when disconnected; a debouncer sits between the notification and reconciliation.

### Minute-boundary scheduling and system time events

- **Context**: Requirement 2.
- **Findings**:
    - `Timer` with `fireDate` = next full minute and `tolerance` ≈ 0.1 s, added to the main run loop in `.common` mode, fires within the 1 s budget while letting the system coalesce wakeups.
    - Timers do not advance during sleep and ignore manual clock changes; therefore re-arm on `NSWorkspace.didWakeNotification`, `NSWorkspace.screensDidWakeNotification` (both on `NSWorkspace.shared.notificationCenter`), `.NSSystemClockDidChange`, `.NSSystemTimeZoneDidChange`, `.NSCalendarDayChanged` and `NSLocale.currentLocaleDidChangeNotification` (on `NotificationCenter.default`).
    - `TimeZone.current` is cached; `NSTimeZone.resetSystemTimeZone()` before recomputing ensures the new zone is used. `Calendar.autoupdatingCurrent` follows time zone and locale changes.
    - `TimelineView(.everyMinute)` was considered: it schedules per view (one per screen), cannot react to the custom events above, and splits "current minute" ownership across windows.
- **Implications**: one app-wide `MinuteClock` owns "the current minute"; all screens read the same value, which also guarantees 1.4.

### Swift 6 strict concurrency with AppKit callbacks

- **Findings**: Notification observers registered with `queue: .main` and timer blocks scheduled on the main run loop run on the main thread but are typed as non-isolated `@Sendable` closures. `MainActor.assumeIsolated { }` is the documented way to enter main-actor isolation there. Async `notifications(named:)` sequences deliver non-`Sendable` `Notification` values across isolation and add task lifetime management with no benefit here.
- **Implications**: all app types are `@MainActor`; observers and timers use `queue: .main` / main run loop plus `MainActor.assumeIsolated`. The debouncer uses a cancellable `Task` with `Task.sleep(for:)`.

### Settings window and menu bar in an agent app

- **Findings**:
    - `LSUIElement = YES` (build setting `INFOPLIST_KEY_LSUIElement`) hides the Dock icon and app menu.
    - `MenuBarExtra` (macOS 13+) with the default `.menu` style provides the menu bar item. The `Settings` scene plus the `openSettings` environment action (macOS 14+) opens the settings window; an agent app must call `NSApp.activate()` so the window comes to the front.
    - SwiftUI `ColorPicker(supportsOpacity: true)`, `Slider`, `Stepper`, `Picker` and `List` selection are keyboard and VoiceOver accessible when given labels.
- **Implications**: `MenuBarMenu` uses `openSettings` then activates the app; settings tabs are standard SwiftUI controls with explicit labels.

### Launch at login

- **Findings**: `SMAppService.mainApp` (macOS 13+) offers `register()`, `unregister()` (both throwing) and `status` (`.enabled`, `.notRegistered`, `.requiresApproval`, `.notFound`). The user can toggle the item in System Settings › General › Login Items at any time; `SMAppService.openSystemSettingsLoginItems()` opens that pane. Registration works for ad-hoc signed builds on the developer's Mac; distribution signing is out of scope.
- **Implications**: no stored launch-at-login flag; status is read each time the settings window appears (7.4).

### Xcode project authoring and CI

- **Findings**:
    - Xcode 16 introduced `PBXFileSystemSynchronizedRootGroup` (`objectVersion = 77`). Files placed in a synchronized folder become target members without project edits. GitHub's `macos-15` runner ships Xcode 16, which reads this format; local Xcode 27 also reads it.
    - `GENERATE_INFOPLIST_FILE = YES` with `INFOPLIST_KEY_*` build settings avoids a separate Info.plist.
    - A local package is referenced with `XCLocalSwiftPackageReference` (`relativePath = Packages/TimePhraseEngine`) and linked with `XCSwiftPackageProductDependency`.
    - A shared scheme (`xcshareddata/xcschemes/TickeTack.xcscheme`) is required for `xcodebuild -scheme TickeTack` on a clean CI checkout. Its test action lists only `TickeTackTests`, so the engine's tests (run by the engine spec's own CI step) are not run twice.
    - On arm64, the linker ad-hoc signs binaries even with `CODE_SIGNING_ALLOWED=NO`; with hardened runtime off there is no library validation, so a hosted unit test bundle loads into the app.
- **Implications**: project file and scheme are hand-authored once (task 1.1) and verified with the exact CI command.

## Architecture Pattern Evaluation

| Option | Description | Strengths | Risks / Limitations | Notes |
| --- | --- | --- | --- | --- |
| Composition root + `@Observable` models + thin AppKit controllers | One `AppCoordinator` builds models (clock, phrase, settings, login item) and controllers (overlay); views observe models | Matches steering ("views render state from `@Observable` models; AppKit wrapped in small controller types"); logic testable with injected fakes | Coordinator must not grow logic | Selected |
| Pure SwiftUI scenes with `@AppStorage` and `TimelineView` | Each overlay view reads `@AppStorage` and schedules its own timeline | Less code | Window creation still needs AppKit; scheduling duplicated per screen; hard to test; no custom event refresh | Rejected |
| Combine pipelines | Publishers for clock, screens, settings | Familiar reactive style | Steering prefers Observation; adds a framework for little gain | Rejected |

## Design Decisions

### Decision: One app-wide minute clock instead of per-view timelines

- **Context**: 1.4, 2.1–2.8.
- **Alternatives Considered**:
    1. `TimelineView(.everyMinute)` in each overlay view.
    2. One `MinuteClock` with a one-shot timer, re-armed by system events.
- **Selected Approach**: Option 2. `MinuteClock.currentMinute` is the single source of "now (truncated to the minute)".
- **Rationale**: one phrase for all screens, deterministic tests with a fake scheduler, explicit event handling.
- **Trade-offs**: a few lines of timer code vs. a built-in view.
- **Follow-up**: manual sleep/wake and clock-change checks.

### Decision: Settings store over `UserDefaults` instead of scattered `@AppStorage`

- **Context**: 8.4–8.6, 1.10, 3.4, 4.8.
- **Alternatives Considered**: `@AppStorage` in each view; one `@Observable SettingsStore` with injected `UserDefaults`.
- **Selected Approach**: `SettingsStore` validates on load (unknown variant, out-of-range size, bad JSON → defaults per key), writes through on every change, and is observed by views and controllers.
- **Rationale**: validation and defaults in one place; tests use a throwaway `UserDefaults(suiteName:)`; the overlay observes settings instead of copying them (structure steering).
- **Trade-offs**: a little more code than `@AppStorage`.

### Decision: German UI strings with a String Catalog

- **Context**: 8.2, 8.3. The original UI and user base are German; English should be addable later.
- **Selected Approach**: development region `de`; all UI strings are German source strings in `Localizable.xcstrings` (`LocalizedStringKey` / `String(localized:)`). Adding English later means adding a language to the catalog, without code changes.
- **Trade-offs**: English-speaking contributors read German source strings.

### Decision: Nine fixed text positions with visible-frame insets

- **Context**: 4.4–4.6. The original placed text freely via CSS; free dragging is impossible on a click-through window.
- **Selected Approach**: `TextPosition` enum of 9 alignments; layout inside `screen.visibleFrame` translated to window coordinates plus a fixed 48 pt margin; text wraps within that width.

### Decision: Generalized display selection

- **Generalization**: "all displays" and "one display" are both a filter over the current screen list (`ScreenSelection.targets`), with a fallback to the main display. A future "several displays" option would extend the enum only.
- **Simplification**: no separate "per-screen style"; one style for all screens.

### Decision: Build vs. adopt

- All capabilities come from Apple frameworks (AppKit, SwiftUI, ServiceManagement, Observation). No third-party package (e.g. LaunchAtLogin, Defaults, XcodeGen) is adopted: each would replace a few dozen lines and the steering requires justification for any third-party package.

## Risks & Mitigations

- Stage Manager / "click wallpaper to reveal desktop" may hide desktop-level windows on some macOS versions — manual checklist item; window level constant isolated in `OverlayWindow` for quick adjustment.
- Settings window opening behind other apps in an agent app (notably on newer macOS) — `NSApp.activate()` after `openSettings`; manual check on macOS 14 and 26.
- Hosted unit tests failing to load without signing in CI — hardened runtime off; fallback documented in design: replace `CODE_SIGNING_ALLOWED=NO` with `CODE_SIGN_IDENTITY=-` in the app build step.
- Hand-authored `project.pbxproj` errors — synchronized groups keep it small; verified by `xcodebuild -list` and the CI command in task 1.1.
- Hosted unit tests launch the real app, which would start overlays, timers and `SMAppService` and write `UserDefaults.standard` — `AppDelegate` skips starting the coordinator when `XCTestConfigurationFilePath` is set; `AppCoordinator` takes injected dependencies so wiring is tested with fakes (added after the task-graph sanity review).
- Engine not yet implemented when app work starts — app tasks that call the engine depend on the engine's public API being available; the project foundation task only needs the engine package to exist.

## References

- Apple Developer Documentation: `NSWindow.Level`, `NSWindow.CollectionBehavior`, `NSHostingView.sizingOptions`, `NSScreen.localizedName`, `MenuBarExtra`, `OpenSettingsAction`, `SMAppService`, `Timer.tolerance`, `NSWorkspace.didWakeNotification`.
- `.kiro/specs/time-phrase-engine/design.md` — public API consumed (`PhraseEngine`, `VariantCatalog`, `VariantInfo`, `VariantID`, `PhraseError`).
- `.kiro/steering/tech.md`, `structure.md` — stack, folder layout, testing rules.
- `original/Images/*.png` (gitignored, read-only) — settings tabs Design / Sprache / Erweitert / Info and the example desktop (thin white text, top-left); used for behavior and labelling only.

## Change 2026-11-23: Free Phrase Placement

- **Trigger**: Manual testing feedback. The user wants the phrase centered by default and placed by drag and drop on a display preview instead of the 3×3 picker. Requirement 4.4 changed; 4.9 now says centered; 4.10–4.13 were added.
- **Placement model**: a unit point (x, y) in the allowed area. The phrase's own point (x, y) is aligned with the area's point (x, y), which is how SwiftUI's nine `Alignment` values already behave. So:
    - every value in 0…1 keeps the whole phrase inside the area (4.5) without extra clamping of the text frame;
    - the nine old positions map exactly to x, y ∈ {0, 0.5, 1} (4.13).
- **Why a custom `Layout`**: SwiftUI `Alignment` only offers fixed guides. A small `Layout` (macOS 13+) that places one subview at `(bounds − size) × (x, y)` is pure and testable through a static origin function. The overlay and the preview share it, so the preview matches the wallpaper.
- **Apply on drop**: the approved requirement moves the wallpaper phrase on drop. The marker follows the drag through local view state, and the store is written once in `onEnded`. This also avoids a stream of `UserDefaults` writes during the drag.
- **Keyboard and VoiceOver**: `onKeyPress` (macOS 14) handles the arrow keys. `spokenDescription` reduces the point to the nearest of the nine German words already in the String Catalog.
- **Slider ticks**: `Slider(step:)` on macOS draws one tick mark per step. Over 12…200 that is 189 marks, which look like a dense line. The binding now rounds to whole points and the slider has no `step`. This was fixed directly as a bug (Path B).

## Change 2026-11-24: Bundled Raleway Thin Default Font

- **Trigger**: user feedback ("still missing the default font from the original"). The original app's default design `design22.css` sets `font-family: 'RalewayThin'`. The website's default `design52.css` (www.ticketack.de) uses the same font for German.
- **Source**: the font is not copied from `original/` (requirement 9.3). It comes from the upstream project github.com/impallari/Raleway, file `fonts/v3.000 Fontlab/TTF/Raleway-Thin.ttf`. That file has family "Raleway", style "Thin" and PostScript name `Raleway-Thin`; the v4020 OTF instead uses the family name "Raleway-v4020". The license is SIL OFL 1.1 with the Reserved Font Name "Raleway". Shipping the file unmodified with `OFL.txt` (from google/fonts `ofl/raleway/OFL.txt`) is allowed, and the name may be kept because the font is not modified.
- **Loading**: the font is registered at runtime per process with `CTFontManagerRegisterFontsForURL(.process)`. This avoids hand-editing Info.plist keys in a project that uses a generated Info.plist, and the registration can be tested in the hosted test bundle.
- **Stored value**: a missing `fontFamily` now means the bundled default, and the system font gets the reserved value ".SystemFont". Families starting with "." are hidden system families, so the value cannot clash with a real family. Existing users who had no family stored, which used to mean the system font, switch to Raleway Thin. That is the intended new default.
- **Preview fix (Path B, same day)**: the drag mapped the pointer position directly to the placement fraction, so the text did not stay under the pointer. It now moves by the drag translation within the free space. The focus ring is replaced by an accent-colored dashed outline.
