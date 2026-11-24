# Implementation Plan

> Cross-spec prerequisite: tasks that call the phrase engine or its variant catalog need the `time-phrase-engine` public API (its tasks 5.1 and 5.2). Task 1.1 needs only the engine package manifest (engine task 1.1). Nothing under `Packages/TimePhraseEngine/` is created or changed by these tasks.
>
> CI command used throughout ("the CI test command"): `xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO`. If hosted tests cannot load unsigned, task 1.1 switches the flag to `CODE_SIGN_IDENTITY=-` and the CI step, the README and task 6.1 use that final form.

- [x] 1. Foundation: Xcode project, CI, shared value types
- [x] 1.1 Create the app project with app and unit-test targets
    - Create the Xcode project in the 16+ format with synchronized folders for the app sources and the tests, an app target and a hosted unit-test target, and a local package reference to the engine package linked into the app
    - Apply the build settings from the design: macOS 14 deployment target, arm64 only, Swift 6 language mode with complete concurrency checking, generated Info.plist with agent-app mode (no Dock icon, no app menu), hardened runtime and sandbox off, no entitlements, ad-hoc local signing, German development region, string extraction on
    - Add a shared scheme whose test action runs only the app's unit-test target, an empty String Catalog and an asset catalog with an empty app-icon set (no original assets)
    - Add a minimal app entry point with a placeholder menu bar item and one Swift Testing smoke test that imports the app module and the engine module
    - Run the CI test command; if the hosted test bundle fails to load because the app is unsigned, switch to the ad-hoc signing form documented above and record which form is final
    - Done when the project lists the shared scheme, the final CI test command passes locally with the smoke test, the built app binary contains only arm64, the launched app shows no Dock icon, and strict swift-format lint reports no findings
    - Requires the engine package manifest from `time-phrase-engine` task 1.1
    - _Requirements: 6.5, 9.1, 9.2, 9.5_

- [x] 1.2 Point the CI app build step at the project and update the README
    - In the app build-and-test step of the main CI workflow, use the final CI test command from 1.1 inside the existing Xcode-project guard and skip message; leave the engine test step (placed before this step), lint step, version gate and summary job untouched
    - Remove the step's `Package.swift` → `swift test` fallback branch: the repository has no root `Package.swift` and the engine has its own test step
    - Update the README: arm64 and macOS 14 target instead of a Universal binary and how to build and run the app with the same command, plus the engine test command `swift test --package-path Packages/TimePhraseEngine` (the checklist link is added in 6.2)
    - Done when the workflow diff touches only the app build-and-test step, its command is identical to the locally passing command from 1.1, and the README build/run section describes the app
    - _Requirements: 9.4, 9.5_

- [x] 1.3 Implement the shared value types
    - Test first: the nine text positions map to distinct frame alignments and matching text alignments; colors clamp components to 0…1 and survive a JSON round trip; the monitor selection (all displays, or one display with id and last known name) survives a JSON round trip; the default text style is system font, 64 pt, opaque white, top-leading, and the size range is 12…200
    - Also add the screen description value (display ID, name, frame, visible frame, main flag) and the four-state login item status
    - Done when the value-type tests pass and all six types are concurrency-safe values usable by every later task
    - _Requirements: 3.7, 4.2, 4.3, 4.4, 4.9_

- [x] 2. Core: models, pure logic and system adapters
- [x] 2.1 (P) Implement minute arithmetic, the one-shot scheduler and the minute clock
    - Test first: start of minute drops seconds; next boundary is strictly later and exactly one minute after the start of the current minute
    - Test first with a fake scheduler (in the test support folder) and a controllable "now": starting schedules the next boundary; firing advances the current minute; refreshing after a simulated clock jump sets the new minute and reschedules; repeated refreshes within one minute leave the current minute unchanged and keep a single pending schedule
    - Implement the timer-backed scheduler as a one-shot timer on the main run loop with 0.1 s tolerance, entering main-actor isolation explicitly; never more than one pending timer
    - Done when the minute-boundary and minute-clock tests pass and the clock exposes the current minute as observable state
    - _Boundary: MinuteBoundary, MinuteScheduling, TimerMinuteScheduler, MinuteClock_
    - _Requirements: 2.1, 2.2, 2.4, 2.8_

- [x] 2.2 (P) Implement the system time event monitor
    - Test first: posting wake, screens-wake, clock-change, time-zone-change, day-change and locale-change notifications on injected private notification centers calls the handler with the matching event; after stopping, no further calls
    - Observe the workspace center for the two wake events and the default center for the other four, on the main queue
    - Done when the event monitor tests pass for all six events and for stop
    - _Boundary: SystemTimeEventMonitor_
    - _Requirements: 2.3, 2.4, 2.5, 2.6_

- [x] 2.3 (P) Implement the persisted settings store
    - Add a test helper that provides a fresh, isolated user-defaults domain per test and removes it afterwards
    - Test first: an empty store yields standard German (`de2`), the default style and all displays; every setting survives a new store instance on the same defaults; an unknown variant, undecodable color or selection, and font sizes 500 and 3 each fall back to default or clamp while the other settings keep their values; setters write immediately; an absent single-display selection is kept; resetting the variant restores `de2`
    - Validate the variant against the engine's catalog only when the store loads; the variant setter writes any identifier through unvalidated (runtime fallback belongs to the phrase provider); never touch the shared standard defaults in logic or tests
    - Test first: setting an identifier the catalog does not know at runtime is stored as given
    - Done when the settings store tests pass and the store is observable for variant, text style and monitor selection
    - Requires the engine's public catalog (`time-phrase-engine` 5.1)
    - _Boundary: SettingsStore_
    - _Requirements: 1.10, 3.4, 4.2, 4.7, 4.9, 5.3, 5.4, 8.4, 8.5, 8.6_

- [x] 2.4 (P) Implement screen providing, screen selection and the overlay plan
    - Test first with a fake screen provider (in the test support folder): all displays selects every screen; a connected single display selects only it; a missing single display falls back to the main screen, or the first screen when none is marked main; no screens yields none
    - Test first: the overlay plan creates new display IDs, updates kept ones, removes vanished ones, and is empty for empty input
    - Implement the system screen provider reading display ID, localized name, frame, visible frame and main flag, skipping screens without a display number
    - Done when the screen selection and overlay plan tests pass and a hosted test shows the system provider returns at least one screen with a non-zero display ID
    - _Boundary: ScreenProviding, SystemScreenProvider, ScreenSelection, OverlayPlan_
    - _Requirements: 1.1, 3.1, 3.2, 3.3, 3.4, 3.5, 3.7_

- [x] 2.5 (P) Implement overlay layout, font resolution and the debouncer
    - Test first: insets for a screen with a top menu bar and a bottom Dock, and for a side Dock, equal the visible-frame offsets plus the 48 pt margin; the maximum text width is never negative
    - Test first: no family and an unknown family resolve to the light system font; an installed family is reported installed and appears in the sorted family list
    - Test first: three debounced calls within the delay run the action once; a call after the delay runs again
    - Done when the layout, font resolver and debouncer tests pass
    - _Boundary: OverlayLayout, FontResolver, Debouncer_
    - _Requirements: 3.6, 4.1, 4.5, 4.6, 4.8, 4.9_

- [x] 2.6 (P) Implement the launch-at-login service wrapper and model
    - Test first with a fake login item service (in the test support folder): a new install shows the toggle off; turning it on registers and turning it off unregisters, each followed by a status re-read; an external status change appears after refresh; approval-required status sets the approval hint; a thrown error sets a German error message and re-reads the actual status
    - Implement the system adapter over the main-app login item service, including opening the Login Items pane of System Settings
    - Done when the login item model tests pass and the adapter compiles against the real service
    - _Boundary: LoginItemService, SystemLoginItemService, LoginItemModel_
    - _Requirements: 7.1, 7.2, 7.3, 7.4, 7.5, 7.6_

- [x] 2.7 Implement the phrase provider
    - Test first with the real engine, a fixed minute and fixed calendars: the phrase equals the engine's phrase for that minute, variant and per-minute seed; recomputing within the minute keeps the phrase; changing the variant to `de3` changes it; Berlin and Los Angeles calendars give different hour words
    - Test first: setting a variant identifier the engine catalog does not know on the store while the app runs (the engine's identifier type accepts any raw string) makes the engine throw unknown-variant, which resets the store to `de2` and yields a `de2` phrase
    - Recompute automatically when the current minute or the variant changes, not when only the text style changes
    - Tests of automatic recomputation await the observation change (a `withObservationTracking`-based helper, or a confirmation or polling with a timeout) instead of asserting synchronously
    - Done when the phrase provider tests pass
    - _Depends: 2.1, 2.3_
    - Requires the engine's public phrase API (`time-phrase-engine` 5.2)
    - _Requirements: 1.4, 1.10, 2.2, 2.5, 2.7_

- [x] 3. Overlay windows
- [x] 3.1 Build the overlay window and the phrase view
    - Test first: a created overlay window has the level one above the desktop window level, joins all Spaces, is stationary and ignored by window cycling, ignores mouse events, is transparent without shadow, is excluded from the Window menu, cannot become key or main, has no open/close animation, covers the screen frame, and its hosting view has empty sizing options
    - Build the phrase view: styled text in the resolved font, color and position inside the layout insets, wrapping at the maximum width, subtle dark shadow, hidden from accessibility
    - Test first: the phrase view hosted for a sample screen lays out with the text inside the insets and its width not above the maximum text width
    - Every test closes each window it creates before returning, and the window-creating suite runs serialized
    - Done when the overlay window and phrase view tests pass
    - _Depends: 2.5, 2.7_
    - _Requirements: 1.2, 1.3, 1.5, 1.6, 1.7, 1.9, 4.4, 4.5, 4.6, 4.7_

- [x] 3.2 Build the overlay controller
    - Test first with a fake screen provider and real windows: starting with two screens and all displays creates two windows; selecting one display and reconciling leaves one; removing that display falls back to the main display; re-adding that display to the fake provider and reconciling leaves only that display; tearing down leaves no windows
    - Debounce screen-parameter change notifications by 0.5 s before reconciling; key windows by display ID; give each window its own screen layout
    - Every test tears down the controller and its windows before returning, and the suite runs serialized
    - Done when the overlay controller tests pass
    - _Depends: 2.4, 2.5, 2.7, 3.1_
    - _Requirements: 1.1, 3.2, 3.3, 3.4, 3.5, 3.6, 6.4_

- [x] 4. Settings window and menu bar

> Tasks 4.1–4.4 use German string literals only and do not edit the String Catalog; task 5.3 adds all catalog entries.

- [x] 4.1 (P) Build the design tab with the position picker
    - Font family picker with a "Systemschrift" entry plus installed families, size slider and stepper limited to 12…200, color picker with opacity, and a 3×3 position grid
    - The position grid is keyboard operable with arrow keys and announces each position ("oben links" … "unten rechts") and its selected state to VoiceOver
    - Test first: the tab hosted with an isolated settings store lays out without errors; setting size, color, family and position through its bindings writes to the store immediately and clamps size
    - Done when the design tab tests pass
    - _Depends: 2.3, 2.5_
    - _Boundary: DesignSettingsView, PositionPicker_
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.7, 8.4, 8.7_

- [x] 4.2 (P) Build the language tab
    - List all engine variants in catalog order with display name and sample phrase, mark and store the selection, and give each row an accessibility label combining name and sample
    - Test first: the tab hosted with an isolated settings store lists rows whose count and order equal the engine's `VariantCatalog.all` (no hard-coded count); selecting a row updates the store's variant
    - Done when the language tab tests pass
    - Requires the engine's public catalog (`time-phrase-engine` 5.1)
    - _Depends: 2.3_
    - _Boundary: LanguageSettingsView_
    - _Requirements: 5.1, 5.2, 5.3, 5.5, 8.7_

- [x] 4.3 (P) Build the general tab
    - Monitor picker with "Alle Monitore", one entry per current display by name, and the stored but absent display labelled as not connected
    - Launch-at-login toggle bound to the login item model, approval hint with a button that opens System Settings, error text with a warning icon; re-read login status and screens whenever the tab appears
    - Test first with the fake screen provider and fake login service: the hosted tab lists all-displays plus each fake screen and the absent stored display; approval and error states are exposed; toggling calls register or unregister on the fake
    - Done when the general tab tests pass
    - _Depends: 2.3, 2.4, 2.6_
    - _Boundary: GeneralSettingsView_
    - _Requirements: 3.1, 3.4, 3.8, 7.1, 7.4, 7.5, 7.6, 8.7_

- [x] 4.4 Build the settings window container and the menu bar menu
    - Tabbed settings window "TickeTack Einstellungen" with the tabs Design, Sprache and Allgemein
    - Menu bar menu with "Einstellungen…" (opens settings and activates the app so the window comes to the front) and "TickeTack beenden"
    - Done when a hosted test lays out the settings container with all three tabs and the menu content with both actions without errors
    - _Depends: 4.1, 4.2, 4.3_
    - _Requirements: 6.2, 6.3, 8.1_

- [x] 5. Integration
- [x] 5.1 Build the coordinator with event routing and selection observation
    - Build the coordinator with injected dependencies plus a production factory that is the only place touching system singletons; start and stop all models and the overlay controller
    - Route every system time event to a clock refresh and phrase recompute, resetting the cached system time zone first on time zone changes; reconcile overlays when the monitor selection changes
    - Test first: settings-propagation tests with a coordinator built from isolated defaults, fakes and private notification centers show that changing the monitor selection reconciles the overlays, changing the variant updates the phrase, and a time zone notification triggers a refresh; each test awaits the observation change (a `withObservationTracking`-based helper, or a confirmation or polling with a timeout) instead of asserting synchronously; each test stops the coordinator and closes its windows, and the suite runs serialized
    - Done when the propagation tests pass
    - _Depends: 2.2, 3.2_
    - _Requirements: 1.1, 1.4, 2.3, 2.4, 2.5, 2.6, 2.7, 3.8, 8.5_

- [x] 5.2 Wire the app delegate, test-host guard and app scenes
    - App delegate creates the production coordinator and starts it at launch, stops it at termination; the app keeps running with the settings window closed
    - When the process runs as a unit-test host, do not construct the production coordinator at all (no standard defaults, no login item status read, no timer, no windows); the menu bar label is static and the settings scene and menu content render only when a coordinator exists
    - Show the menu bar item with a system symbol, the menu from 4.4 and the settings scene
    - The app delegate exposes a static weak reference to itself (`AppDelegate.shared`), set in its initializer, because the application delegate seen by AppKit is SwiftUI's adaptor object
    - Test first: inside the test host `AppDelegate.shared` is set and holds no production coordinator (so no production-created window exists); the test does not assert a global window count
    - Done when the test-host test passes and launching the built app shows the phrase on every display above the wallpaper with desktop icons still clickable, the menu bar item with working settings and quit actions, no Dock icon, and settings restored from the previous run
    - _Depends: 4.4, 5.1_
    - _Requirements: 1.8, 6.1, 6.2, 6.3, 6.4, 6.5, 6.6, 8.5_

- [x] 5.3 Complete the German String Catalog
    - Add every German menu, settings and error string used by the app explicitly to the String Catalog with German as the source language; this task is the only one that edits the catalog
    - Test first: the bundle's development localization is German and sample keys ("Einstellungen…", "TickeTack beenden", "Alle Monitore") looked up with a sentinel default value never return the sentinel
    - Done when the localization lookup tests pass for the sample keys and every German literal in the app sources has a catalog entry
    - _Requirements: 8.2, 8.3_

- [x] 6. Validation
- [x] 6.1 Run the automated quality gates
    - Run the full app test suite with the final CI test command, strict swift-format lint over all Swift files, and confirm the scheme's test action contains no engine test target
    - Review that every non-private type and function has a `///` doc comment, as the tech steering requires (the lint configuration does not enforce this rule)
    - Confirm the built app is arm64 only, has no entitlements, and that no file in the app or tests was copied from the original app's assets, fonts, images, HTML or CSS
    - Done when all app tests pass, lint reports no findings, and each confirmation above is recorded in the task notes
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5_

- [x] 6.2 Write and run the manual test checklist
    - Write the checklist from the design: desktop layering and click-through, Stage Manager with "Show Desktop Items" off, click wallpaper to reveal desktop, multiple Spaces and full-screen apps, Mission Control and window cycling, multiple displays including unplug/replug and resolution changes, sleep and wake, clock and time zone changes, launch at login including changes in System Settings, VoiceOver and keyboard-only settings, and the repeat on macOS 26
    - Add the README link to the checklist file
    - Run every item available on the developer setup and record macOS version, date and result; mark items needing unavailable hardware or macOS versions as pending
    - Done when the checklist file exists and is linked from the README, every item has a result or "pending", and each failing item is either fixed and re-run to a pass, or recorded in the checklist as a known issue with a follow-up ticket reference
    - _Requirements: 1.2, 1.5, 1.6, 1.7, 1.8, 2.3, 3.5, 6.4, 7.4, 8.7, 9.6_

- [x] 7. Free phrase placement (change 2026-11-23)

> Replaces the nine fixed positions with drag placement on a display preview and makes the default centered. New German strings go straight into the String Catalog in the task that adds them.

- [x] 7.1 (P) Add the placement value and the shared placement layout
    - Add the placement value type from the design: unit point clamped to 0…1 on init and decode, centered constant, legacy mapping for the nine old raw values, point-to-placement mapping for a rectangle, arrow-key steps of 0.05 that stop at the edges, wrapped-line alignment by thirds, and the German spoken description of the nearest of nine regions
    - Add the single-subview layout that places its subview at the placement inside its bounds and pins an oversized subview to the origin
    - Purely additive: existing types and views stay untouched
    - Test first: clamping, legacy mapping for all nine values, point mapping at corners, center and outside, step and edge behavior, spoken words, alignment thirds; layout origin for (0, 0), (0.5, 0.5), (1, 1) and an oversized subview
    - Done when the new value and layout tests pass and the full suite stays green
    - _Boundary: TextPlacement, PlacementLayout_
    - _Requirements: 4.5, 4.10, 4.11, 4.12, 4.13_

- [x] 7.2 Switch style, store and overlay to the placement and remove the nine positions
    - The text style holds the placement with a centered default; the settings store persists it under its new key, migrates a known old position value once (writes the new key, removes the old one) and drops an unknown old value
    - The overlay phrase view places the phrase with the shared layout inside the existing insets, wrapping at the existing maximum width, lines aligned from the placement
    - Remove the old position type, the 3×3 picker, the design tab's position row and their tests; the nine German region words now come from the placement type
    - Test first: store default is centered, round-trip, migration of each old value, unknown old value falls back to center; the overlay window layout test checks the phrase stays inside the insets for corner, center and edge placements
    - Done when the full suite passes with no reference to the old position type or picker
    - _Depends: 7.1_
    - _Boundary: TextStyle, SettingsStore, PhraseOverlayView, DesignSettingsView_
    - _Requirements: 4.5, 4.6, 4.9, 4.11, 4.13_

- [x] 7.3 Build the placement preview and put it into the design tab
    - Add the preview from the design: display aspect ratio with dimmed menu bar and Dock areas, dashed allowed area, the selected variant's sample phrase as the scaled marker in the chosen font, size and color, placed with the shared layout
    - Dragging moves the marker inside the allowed area and writes the placement once on drop; arrow keys move it with keyboard focus; VoiceOver reads "Position" with the spoken description, a hint, and actions to move it
    - Add the preview as the design tab's "Position" row; the tab gets the screen provider to choose the preview display; add the new German strings to the String Catalog
    - Test first: preview display choice for all displays, a present single display and an absent one; the preview hosted with an isolated store lays out; drop and arrow-key handlers write the expected placement; the design tab still lays out with the screen provider
    - Done when the preview, design tab and localization catalog tests pass
    - _Depends: 7.1, 7.2_
    - _Boundary: PlacementPreview, DesignSettingsView, SettingsView, Localizable.xcstrings_
    - _Requirements: 4.4, 4.10, 4.12, 8.7_

- [x] 7.4 Verify placement end to end and update the checklist
    - Run the full app test suite and strict lint; launch the built app and confirm the phrase starts centered on a fresh defaults domain
    - Update the manual checklist: replace the nine-position items with drag, drop, keyboard, VoiceOver, multi-display and legacy-migration items, marked pending (manual)
    - Done when all tests and lint pass and the checklist has the new placement items
    - _Depends: 7.3_
    - _Requirements: 4.4, 4.9, 4.11, 4.13, 9.6_

- [x] 8. Bundled default font (change 2026-11-24)

- [x] 8.1 Bundle Raleway Thin and resolve it as the default font
    - Add the upstream Raleway v3.000 Thin TTF and its OFL.txt under the app's resources in a Fonts folder, unmodified; register the font once per process at runtime and log a failed registration once
    - The font resolver resolves no family to Raleway Thin, the reserved system value and any unresolvable family to the system font in light weight, and an installed family at regular weight; the family list does not show the bundled family twice
    - Test first: the bundled font registers and resolves by its PostScript name; the system value and an unknown family give the system fallback; the bundle contains the font and the license text; the family list holds no hidden or duplicate entries
    - Done when the resolver tests pass and the built app contains both files
    - _Boundary: FontResolver, Resources/Fonts_
    - _Requirements: 4.1, 4.8, 4.9, 4.14_

- [x] 8.2 Offer the default and system fonts in the design tab
    - The font picker lists "Raleway Thin (Standard)" for the default, "Systemschrift" for the system font, then the installed families; the new German strings are in the String Catalog
    - Update the text style and settings store documentation and tests so an absent family means the bundled default and the system value round-trips
    - Add manual checklist items for the default font on a fresh start and for switching between the default, system and an installed font; mention the font and its license in the README
    - Test first: choosing the default, the system font and an installed family writes the expected stored value; the store keeps the system value across a new instance
    - Done when the design tab, store and localization tests pass, lint is clean, and the checklist and README are updated
    - _Depends: 8.1_
    - _Boundary: DesignSettingsView, TextStyle, SettingsStore, Localizable.xcstrings, docs, README_
    - _Requirements: 4.1, 4.9, 4.14, 8.7_

- [x] 9. Hideable menu bar item (change 2026-11-24)

- [x] 9.1 Move the settings window to an AppKit window controller
    - Add the settings window controller: toolbar-style tab controller with the three tabs hosting the existing SwiftUI tab content, created on first show, reused afterwards, activating the app and bringing the window to the front
    - Reduce the settings view to the tab descriptions and per-tab content; the coordinator owns the controller and offers "show settings"; the menu's settings item calls it; the app drops the SwiftUI Settings scene
    - Re-opening the running app shows the settings; the first launch stays in the background
    - Test first: one window with three toolbar tabs and German labels, reused on a second show, activation called; the menu's settings item and the re-open handler call the injected show action; re-open returns false
    - Done when these tests and the existing settings view tests pass and the app builds without the Settings scene
    - _Boundary: SettingsWindowController, SettingsView, AppCoordinator, AppDelegate, MenuBarMenu, TickeTackApp_
    - _Requirements: 6.2, 6.3, 6.9_

- [x] 9.2 Let the user hide the menu bar item and quit from the settings
    - Store "show menu bar item" (default on), bind the menu bar item's insertion to it so a Command-drag removal turns it off, and add the toggle, the hint and the quit button to the general tab with their German strings in the String Catalog
    - Add manual checklist items for hiding, re-opening via Spotlight, Command-drag removal and quitting from the settings
    - Test first: store default, round-trip and invalid value; the toggle writes the store; the quit button calls the injected terminate action
    - Done when the store, general tab and localization tests pass, lint is clean and the checklist is updated
    - _Depends: 9.1_
    - _Boundary: SettingsStore, GeneralSettingsView, TickeTackApp, Localizable.xcstrings, docs_
    - _Requirements: 6.1, 6.7, 6.8, 6.10, 6.11, 8.4_

## Implementation Notes

- 1.1: hosted tests load unsigned → CI keeps `CODE_SIGNING_ALLOWED=NO`. Synchronized folders: new files in TickeTack/ and TickeTackTests/ need no pbxproj edits. Use `-derivedDataPath` outside the repo. Placeholder MenuBarExtra in TickeTackApp.swift is replaced in 4.4/5.2.
- 1.3: RGBAColor clamps on init/decode only (components are `var` per design); TextStyle.fontSize clamps via didSet. ScreenDescriptor/LoginItemStatus tests live in TextStyleTests.swift (may move later).
- 2.1: MinuteClock seeds currentMinute in init (readable before start()); refresh() is idempotent and re-arms only while running. Test helpers TimeBox/ChangeCounter live in MinuteClockTests.swift — move to Support/ if reused. design.md "ScheduledTick token" comment is stale (contract has schedule/cancel only).
- 2.2: SystemTimeEventMonitor has no deinit cleanup — owner (5.1 coordinator) must call stop(); coordinator also calls NSTimeZone.resetSystemTimeZone() on .timeZoneChanged. workspaceCenter has no default: pass NSWorkspace.shared.notificationCenter.
- 2.3: TestDefaults(suiteName:) needs a FIXED suite name per suite type and the suite must be `@Suite(.serialized)`; it empties the domain on init/deinit (UUID suites leak plist files via cfprefsd). Variant validated only on load; setter writes through; `resetVariant()` for runtime fallback.
- 2.4: `ScreenDescriptor.isMain` = CGMainDisplayID (menu-bar display, not NSScreen.main). `FakeScreenProvider.connectedScreens` is mutable for reconnect tests; `ScreenDescriptor.fake(id:name:isMain:)` helper in Support. Real-screen tests skip when NSScreen.screens is empty.
- 2.5: Debouncer has optional `sleep:` init param (tests use ManualSleeper in DebouncerTests.swift — move to Support/ if reused); no deinit cancel, a pending action still runs after release (owner is long-lived). FontResolver hides "."-prefixed system families; installed family uses weight 5 (regular).
- 2.6: German string "Anmeldeobjekt konnte nicht geändert werden." must be added to Localizable.xcstrings in 5.3. Tests never touch real SMAppService (pure static status mapper only).
- 2.7: PhraseProvider auto-recompute is async (one MainActor hop after change) — tests use `waitUntil` (Support/WaitUntil.swift). Calendar injected as closure: production passes `{ .autoupdatingCurrent }`; coordinator calls clock.refresh() then provider.recompute() on time-zone/locale events. TimeBox/ChangeCounter now in Support/.
- 3.1: OverlayWindow is created hidden — the controller (3.2) must `orderFrontRegardless()`; `update(screen:content:)` swaps root view + frame. View is `PhraseOverlayView(provider:settings:layout:fontResolver:onTextFrameChange:)` (hook nil in prod). Window tests: `.serialized`, `defer close`, skip without screens.
- 3.2: OverlayController teardown is `tearDown()`; debounce delay comes from the injected Debouncer — 5.1 must build `Debouncer(delay: .milliseconds(500))`. Monitor-selection observation belongs to 5.1. ManualSleeper now in Support/. Scheme test target is parallelizable=NO (suites run one at a time).
- 4.1: catalog strings for 5.3: "Schrift", "Systemschrift", "Schriftgröße", "Textfarbe", "Position", "%lld Punkt", "%lld pt", positions "oben links/oben Mitte/oben rechts/Mitte links/Mitte/Mitte rechts/unten links/unten Mitte/unten rechts". DesignSettingsView reads font families in init — 4.4 container may cache. Bindings exposed as internal computed props for tests.
- 4.3: catalog strings for 5.3: "Monitorauswahl", "Alle Monitore", "%@ (nicht verbunden)", "TickeTack beim Anmelden öffnen", "Das Öffnen beim Anmelden muss in den Systemeinstellungen erlaubt werden.", "Systemeinstellungen öffnen", "Fehler: %@". Construct as `GeneralSettingsView(settings:loginItem:screenProvider:)`.
- 4.4: catalog strings for 5.3: "TickeTack Einstellungen", "Design", "Sprache", "Allgemein", "Einstellungen…", "TickeTack beenden". `Settings` scene not added yet (5.2) — `openSettings()` no-ops until then. Window title via .navigationTitle may be overridden by tab name in a Settings scene: verify in the launched app (5.2/6.2).
- 5.1: AppDelegate must hold the coordinator STRONGLY (closures are weak) and call `stop()` in applicationWillTerminate. Never call `AppCoordinator.production()` in the test host (reads .standard defaults + SMAppService status). Scenes use `coordinator.settings/.loginItem/.screens`.
- 5.2: launch verified (UIElement, one full-screen window at desktop+1, clean quit). Deferred to 6.2 manual checklist (no Screen Recording permission for automated screenshots): phrase visibly rendered, desktop icons clickable, menu Einstellungen…/Beenden actions, settings restored after relaunch, settings window title.
- 5.3: new UI strings must be added to BOTH Localizable.xcstrings (manual, de translated) and LocalizationCatalogTests.allKeys. Prettier skips .xcstrings (--ignore-unknown).
- 6.1: CI command `xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO` → 168 tests in 29 suites passed; clean build-for-testing has 0 Swift warnings.
- 6.1: strict swift-format lint over all Swift files → no findings.
- 6.1: scheme test action testables = TickeTackTests only; engine runs separately (`swift test --package-path Packages/TimePhraseEngine`, 180 pass).
- 6.1: doc audit — only gap `OverlayWindow.init?(coder:)` now documented; no undocumented non-private declarations remain.
- 6.1: built app arm64 only; no entitlements; no CODE_SIGN_ENTITLEMENTS; no .entitlements file.
- 6.1: no files from original/ (no filename/shasum matches); only non-Swift files are two Contents.json + Localizable.xcstrings; AppIcon has no images.
- 6.2: docs/manual-test-checklist.md — 6 automated items PASS on macOS 27.2.1; 46 pending (manual / second display / macOS 26). Before release a human must run the pending items; req 9.6 (macOS 26) unproven until section 13 runs.
- 7.1: TextPlacement x/y are settable vars (clamp only in init/decode/moved/placement(at:in:)) — build new values through those, never assign x/y directly.
- 7.2: PhraseOverlayView limits width with a private MaxWidthLayout, not frame(maxWidth:) (that widens short phrases and cancels x). The preview in 7.3 must use the same width limit so it matches the wallpaper.
- 7.3: Drag uses minimumDistance 0 (a click places the marker) and may not give keyboard focus; check focus and arrow keys in the live app (7.4 checklist).
- 7.4: 200 app + 180 engine tests pass, lint clean. Live smoke launch skipped on purpose: a second instance would migrate the user's real defaults domain. Checklist items PL-01–PL-07 (placement) added as pending (manual).
- 8.1: the synchronized folder copies Resources/Fonts flat into Contents/Resources (no pbxproj folder reference); bundledFontURL checks Fonts/ then the root. Font verified byte-identical to upstream impallari/Raleway v3.000 (not original/).
- Fix 2026-11-24: inside a grouped Form the row's own gesture takes mouse drags from a child's normal-priority DragGesture; the marker uses highPriorityGesture. PlacementDragTests drives real drags via NSApp.postEvent (window.sendEvent does not reach SwiftUI gestures).
- Fix 2026-11-24: Text inside the settings Form is selectable, and its AppKitTextInteractionView shows the I-beam and resets pushed cursors; the marker text uses .textSelection(.disabled). SwiftUI pointerStyle did not override it (made it worse). PlacementDragTests asserts no text interaction view over the preview; hover itself cannot be driven by posted events.
- 9.1: SwiftUI Settings scene cannot be opened without a live SwiftUI view (showSettingsWindow: only logs "Please use SettingsLink" on macOS 27); settings now use SettingsWindowController. Window title follows the selected tab (toolbar tab controller).
- 9.2: whether the App body re-evaluates on store changes (MenuBarExtra isInserted) cannot be unit-tested; manual rows H-01, H-03, H-05 confirm it. Fallback if H-05 fails: hold the state in @AppStorage("showsMenuBarItem") in the App.
