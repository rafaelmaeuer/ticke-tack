# Requirements Document

## Project Description (Input)

TICKE-TACK users see the time as a sentence on their desktop wallpaper. The original app is x86_64-only and stops running when Rosetta 2 is removed in macOS 28, so this feature disappears for them. There is no app code yet; `time-phrase-engine` provides the phrase text. The desired outcome is a native macOS 14+ arm64 app that runs from the menu bar and shows the current fuzzy German phrase on top of the user's own wallpaper, below the desktop icons, on all or one selected monitor. It updates on every minute boundary and survives sleep/wake, clock and time zone changes, and monitor changes. A settings window lets the user choose the variant, text style and monitors, and turn launch at login on or off. See `brief.md` for the full discovery context.

## Introduction

TickeTack is the native rewrite of the TICKE-TACK word clock. This feature is the app itself: a quiet menu-bar application that draws the current fuzzy German phrase ("Es ist circa halb vier.") on the desktop of one or every display, keeps it accurate to the minute, and offers a settings window for the phrase variant, the text style, the monitor selection and launch at login.

"The phrase" below always means the text the Time Phrase Engine returns for the current minute, the selected variant, and the user's current calendar and time zone. "The desktop" means the layer above the wallpaper and below desktop icons and all application windows.

## Boundary Context

- **In scope**: drawing the phrase on the desktop of each selected display; tracking displays as they are connected, disconnected or rearranged; updating the phrase at every minute boundary and after sleep/wake, clock, time zone, day and locale changes; the menu bar item; the settings window (variant list with sample phrase, font family, font size, text color, text position, monitor selection, launch at login); persisting settings; launch at login; the app project, its build and its automated tests in CI.
- **Out of scope**: how phrases are worded (owned by `time-phrase-engine`); changing or rotating the system wallpaper; bundled wallpapers; a Dock icon or Dock icon toggle; alarms and user-defined phrases; share and info pages; screensaver; code signing, notarization and distribution; non-German languages.
- **Adjacent expectations**: the Time Phrase Engine returns a phrase for a supplied point in time, calendar, variant and seed, and lists the available variants with display name and sample phrase. The engine's own automated tests already run in CI; this feature adds the app's build and tests without running the engine tests a second time.

## Requirements

### Requirement 1: Phrase on the desktop

**Objective:** As a word-clock user, I want the current phrase drawn on my desktop above my own wallpaper, so that I see a calm sense of time whenever I look at the desktop.

#### Acceptance Criteria

1. While the app is running, the TickeTack app shall show the phrase on the desktop of every display included by the monitor selection.
2. The TickeTack app shall draw the phrase above the wallpaper and below desktop icons and all application windows.
3. The TickeTack app shall leave the user's wallpaper unchanged and draw nothing except the phrase text on the desktop.
4. The TickeTack app shall show the same phrase on every display at the same moment.
5. The TickeTack app shall pass all clicks, drags and scroll events on the phrase area through to the desktop and desktop icons beneath it.
6. The TickeTack app shall keep the phrase out of the app switcher, window cycling, Mission Control window lists and the Window menu.
7. When the user switches to another Space or uses a full-screen app's desktop, the TickeTack app shall show the phrase on the desktop of every Space without moving or animating it.
8. When the user reveals the desktop (Show Desktop, click wallpaper to reveal desktop, or Stage Manager), the TickeTack app shall keep the phrase visible on the desktop.
9. The TickeTack app shall draw the phrase with a subtle shadow so that it stays readable on light and dark wallpapers.
10. If the Time Phrase Engine reports that the stored variant is unknown, the TickeTack app shall switch the selection to the default variant and show the phrase of the default variant.

### Requirement 2: Minute-accurate updates

**Objective:** As a word-clock user, I want the phrase to change exactly when the minute changes, so that the fuzzy time is never stale.

#### Acceptance Criteria

1. When a new minute starts on the wall clock, the TickeTack app shall show the phrase for that minute within 1 second.
2. While the minute does not change, the TickeTack app shall show one unchanged phrase, even when the display is redrawn or settings unrelated to the variant change.
3. When the Mac wakes from sleep or the displays wake, the TickeTack app shall show the phrase for the current minute within 1 second of the desktop becoming visible.
4. When the system clock is changed, the TickeTack app shall show the phrase for the new current minute within 1 second and continue to update on the new minute boundaries.
5. When the system time zone changes, the TickeTack app shall show the phrase for the current minute in the new time zone within 1 second.
6. When the calendar day changes or the system locale changes, the TickeTack app shall show the phrase for the current minute within 1 second.
7. When the user selects a different variant, the TickeTack app shall show the phrase of the new variant on all displays within 1 second.
8. While the phrase is unchanged, the TickeTack app shall perform no periodic work more often than once per minute, apart from reacting to system events.

### Requirement 3: Displays and monitor selection

**Objective:** As a user with one or more displays, I want to choose whether the phrase appears on every display or on one display, so that it fits my setup.

#### Acceptance Criteria

1. The TickeTack app shall offer the monitor selection "all displays" and one entry per currently connected display, named as macOS names the display.
2. Where "all displays" is selected, the TickeTack app shall show the phrase on every connected display.
3. Where a single display is selected and that display is connected, the TickeTack app shall show the phrase only on that display.
4. If the selected single display is not connected, the TickeTack app shall show the phrase on the main display, keep the stored selection, and return to the selected display when it is connected again.
5. When a display is connected, disconnected, rearranged or changes resolution, the TickeTack app shall place the phrase correctly on every included display within 2 seconds.
6. When display changes arrive in quick succession, the TickeTack app shall rebuild its displays once after the changes settle rather than once per change.
7. The TickeTack app shall recognize a display by a stable identity so that the stored single-display selection still refers to the same display after reconnecting it during the same login session.
8. When the user changes the monitor selection, the TickeTack app shall apply it within 1 second without a restart.

### Requirement 4: Text style

**Objective:** As a word-clock user, I want to choose font, size, color and position of the phrase, so that it fits my wallpaper.

#### Acceptance Criteria

1. The TickeTack app shall let the user choose the font family from the fonts installed on the Mac, and offer the bundled Raleway Thin font (marked as the default) and the system font as entries.
2. The TickeTack app shall let the user choose the font size between 12 and 200 points.
3. The TickeTack app shall let the user choose the text color, including its opacity.
4. The TickeTack app shall let the user place the phrase freely by dragging a phrase marker inside a scaled preview of the display in the design settings; when the user drops the marker, the TickeTack app shall move the phrase on the wallpaper to the matching place.
5. The TickeTack app shall keep the phrase inside the visible area of each display, at a margin from the display edges and outside the menu bar and Dock areas.
6. If the phrase is wider than the available width, the TickeTack app shall wrap it onto further lines and keep it within the display.
7. When the user changes any text style option, the TickeTack app shall show the change on all displays within 1 second without a restart.
8. If the stored font family is no longer installed, or the bundled font cannot be loaded, the TickeTack app shall draw the phrase in the system font and keep showing the phrase.
9. The TickeTack app shall start with a default style of the bundled Raleway Thin font, 96 points, white, centered on the display, as the original app's default design did.
10. While the user drags the phrase marker, the TickeTack app shall keep the marker inside the preview area that matches the allowed phrase area of criterion 5.
11. The TickeTack app shall store the placement relative to the allowed phrase area, so that the phrase appears at the same relative place on every display and after a display resolution change.
12. The TickeTack app shall let the user move the phrase marker with the arrow keys when it has keyboard focus, and shall announce the placement to VoiceOver in words (for example, "Mitte" or "oben links").
13. When a placement from an earlier version (one of the nine positions) is stored, the TickeTack app shall show the phrase at the same place as before.
14. The TickeTack app shall ship the Raleway Thin font unmodified from its upstream project under the SIL Open Font License 1.1, together with the license text.

### Requirement 5: Phrase variant selection

**Objective:** As a word-clock user, I want to pick the German variant or dialect from a list with examples, so that I can choose the wording I like.

#### Acceptance Criteria

1. The TickeTack app shall list every variant offered by the Time Phrase Engine, in the engine's order, each with its display name and its sample phrase.
2. The TickeTack app shall mark the currently selected variant in the list.
3. When the user selects a variant in the list, the TickeTack app shall store it and use it for the phrase.
4. The TickeTack app shall use the standard German variant (`de2`) as the default variant.
5. The TickeTack app shall let the user distinguish variants with the same display name by their sample phrase.

### Requirement 6: Menu bar item and app presence

**Objective:** As a word-clock user, I want the app to live quietly in the menu bar, so that it stays out of my way but is easy to reach.

#### Acceptance Criteria

1. While the app is running and the menu bar item is not hidden by the user, the TickeTack app shall show an item in the menu bar.
2. The TickeTack app shall offer the menu bar actions "open settings" and "quit".
3. When the user chooses "open settings", the TickeTack app shall open the settings window in front of other windows, or bring it to the front if it is already open.
4. When the user chooses "quit", the TickeTack app shall remove the phrase from all displays and end.
5. The TickeTack app shall show no Dock icon and no app menu bar while running.
6. While the settings window is closed, the TickeTack app shall keep showing and updating the phrase.
7. The TickeTack app shall let the user hide and show the menu bar item in the general settings, show it by default, and apply the choice immediately and after a restart.
8. Where the menu bar item can be hidden, the TickeTack app shall explain next to the option that opening the app again shows the settings.
9. When the user opens the TickeTack app again while it is already running (for example from the Finder, Spotlight or Launchpad), the TickeTack app shall open the settings window in front of other windows, whether or not the menu bar item is hidden; the first launch starts in the background without opening the settings.
10. The TickeTack app shall offer a "quit" action in the general settings, so the app can be ended while the menu bar item is hidden.
11. When the user removes the menu bar item by dragging it out of the menu bar with the Command key, the TickeTack app shall treat it as hiding the item and show the option as off.

### Requirement 7: Launch at login

**Objective:** As a word-clock user, I want to decide whether the app starts at login, so that the clock is there without me starting it.

#### Acceptance Criteria

1. The TickeTack app shall offer a launch-at-login option in the settings window, turned off until the user turns it on.
2. When the user turns launch at login on, the TickeTack app shall register itself to start at login.
3. When the user turns launch at login off, the TickeTack app shall unregister itself from starting at login.
4. When the settings window opens, the TickeTack app shall show the current launch-at-login state as macOS reports it, including changes the user made in System Settings.
5. If macOS requires the user's approval for launch at login, the TickeTack app shall say so in the settings window and offer to open the Login Items section of System Settings.
6. If registering or unregistering fails, the TickeTack app shall show a short error message in the settings window and show the actual state.

### Requirement 8: Settings window and persistence

**Objective:** As a word-clock user, I want one clear settings window whose choices are kept, so that I set the app up once.

#### Acceptance Criteria

1. The TickeTack app shall group the settings window into the sections design (text style), language (variant list) and general (monitor selection and launch at login).
2. The TickeTack app shall label the settings window and the menu bar actions in German.
3. The TickeTack app shall keep all user-visible texts of the settings window and menu bar in a form that can be translated to further languages without changing behavior.
4. When the user changes a setting, the TickeTack app shall apply it immediately without a confirm or save step.
5. When the app starts, the TickeTack app shall restore the variant, text style and monitor selection the user chose before.
6. If a stored setting is missing or invalid, the TickeTack app shall use that setting's default value and keep the other stored settings.
7. The TickeTack app shall make every settings control usable with the keyboard and announce it with a meaningful label to VoiceOver.

### Requirement 9: Platform, quality and build

**Objective:** As the maintainer, I want the app built for current Macs and checked automatically, so that it keeps working after Rosetta 2 is gone.

#### Acceptance Criteria

1. The TickeTack app shall run natively on Apple silicon Macs with macOS 14 Sonoma or later, without Rosetta 2.
2. The TickeTack app shall need no special permissions or entitlements from the user to show the phrase.
3. The TickeTack app shall use no assets, fonts, images, HTML or CSS from the original app.
4. When a pull request is checked in CI, the CI pipeline shall build the app and run its automated tests, and fail if the build or a test fails.
5. The CI pipeline shall run the Time Phrase Engine tests no more than once per run.
6. The TickeTack app shall be verified manually before release against a written checklist covering Stage Manager with "Show Desktop Items" off, click wallpaper to reveal desktop, multiple Spaces, multiple displays, sleep and wake, and macOS 26.
