# Manual Test Checklist — TickeTack Desktop Overlay

This checklist verifies the window behavior of the TickeTack app that unit tests cannot prove: desktop layering, click-through, Spaces, Stage Manager, displays, sleep and wake, clock changes, launch at login and accessibility. Run it before every release and after any change to the overlay window level or collection behavior (requirement 9.6).

UI terms are quoted as the app shows them (German).

---

## How to Run

1. Build and launch the Debug app as described in the README section "Run the app":

   ```bash
   xcodebuild build -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' -derivedDataPath build
   open build/Build/Products/Debug/TickeTack.app
   ```

2. Note the macOS version with `sw_vers` and today's date.
3. Work through every section. For each item fill in the columns `macOS`, `Date`, `Result` and `Notes`.
4. For the launch-at-login items, copy the built app to `/Applications` first, so macOS registers a stable path.
5. Quit menu bar managers such as Thaw, Ice or Bartender, or check their hidden section: they can hide the TickeTack item.
6. Restore every system setting you changed (time zone, automatic time, Stage Manager, desktop options, login items) when you are done.

### Result Values

- `PASS` — the expected result was observed.
- `FAIL` — the expected result was not observed. Add a row to the [Failure Log](#failure-log).
- `pending (manual)` — needs a person at the Mac (eyes, mouse, VoiceOver, System Settings).
- `pending (hardware)` — needs hardware that was not available, for example a second display.
- `pending (macOS 26)` — needs a Mac running macOS 26.

Items marked `PASS (automated)` were checked with command-line tools; see [Automated Checks](#automated-checks).

---

## 1. App Presence and Menu Bar

| ID   | Area     | Steps                                                                                                                                                                                           | Expected result                                                                                                             | Req      | macOS           | Date       | Result           | Notes                                                                                                    |
| ---- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------- | -------- | --------------- | ---------- | ---------------- | -------------------------------------------------------------------------------------------------------- |
| M-01 | Presence | Launch the app.                                                                                                                                                                                 | No Dock icon, no app menu bar; the process is an agent (UIElement) app.                                                     | 6.5      | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | `lsappinfo`: `type="UIElement"`, `Arch=ARM64`. Dock visually not checked.                                |
| M-02 | Presence | Look at the menu bar.                                                                                                                                                                           | The TickeTack item (speech-bubble symbol) is shown.                                                                         | 6.1      | 27.2.1          | 2026-11-23 | PASS             | Hidden at first by the Thaw menu bar manager (new items go to its hidden section); shown with Thaw quit. |
| M-03 | Menu     | (a) Bring another app's window to the front, open the TickeTack menu and choose "Einstellungen…". (b) Close the settings window, open the TickeTack menu and press `⌘,` while the menu is open. | In (a) and (b) the settings window opens in front of the other app's windows; if it is already open, it comes to the front. | 6.2, 6.3 | —               | —          | pending (manual) | Deferred from task 5.2. `⌘,` only works while the TickeTack menu is open.                                |
| M-04 | Menu     | With the settings window open, read its title bar on each tab ("Design", "Sprache", "Allgemein").                                                                                               | Record the actual title: "TickeTack Einstellungen" or the tab name.                                                         | 8.1, 8.2 | —               | —          | pending (manual) | Deferred from task 5.2. A Settings scene may replace the title with the tab name.                        |
| M-05 | Menu     | Open the menu, choose "TickeTack beenden".                                                                                                                                                      | The phrase disappears from all displays and the menu bar item is removed; the process ends.                                 | 6.2, 6.4 | —               | —          | pending (manual) | Deferred from task 5.2 (menu click).                                                                     |
| M-06 | Quit     | Quit the app with an Apple event (`osascript -e 'tell application id "de.ticketack.TickeTack" to quit'`).                                                                                       | The process ends and no TickeTack window is left.                                                                           | 6.4      | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | Exit 0, process gone, `CGWindowListCopyWindowInfo` lists 0 TickeTack windows.                            |
| M-07 | Presence | Close the settings window and wait for the next minute.                                                                                                                                         | The phrase keeps showing and changes at the minute boundary.                                                                | 6.6      | —               | —          | pending (manual) |                                                                                                          |

## 2. Desktop Layering and Click-Through

| ID   | Area     | Steps                                                                                                                                     | Expected result                                                                                    | Req      | macOS           | Date       | Result           | Notes                                                                                                                |
| ---- | -------- | ----------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------- | -------- | --------------- | ---------- | ---------------- | -------------------------------------------------------------------------------------------------------------------- |
| L-01 | Layering | Launch the app and list its windows with `CGWindowListCopyWindowInfo`.                                                                    | One window per display, at layer desktop + 1 (below the desktop icon layer), covering the display. | 1.1, 1.2 | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | 1 display, 1 window, layer −2147483622 (desktop −2147483623, icons −2147483603), bounds 0,0 1512×982 = screen frame. |
| L-02 | Layering | Look at the desktop with no app windows covering it. Then move a Finder window and another app window over the phrase.                    | The phrase is visible above the wallpaper, below desktop icons and below every app window.         | 1.2      | 27.2.1          | 2026-11-23 | PASS             | Deferred from task 5.2 (phrase visibly rendered).                                                                    |
| L-03 | Layering | Switch between a light and a dark wallpaper.                                                                                              | The wallpaper is unchanged; only the phrase text with a subtle shadow is drawn; it stays readable. | 1.3, 1.9 | —               | —          | pending (manual) |                                                                                                                      |
| L-04 | Clicks   | Place a desktop icon under the phrase. Click, double-click, right-click and drag it; drag a selection rectangle and scroll over the text. | Every click, drag and scroll reaches the desktop and its icons as if the phrase were not there.    | 1.5      | 27.2.1          | 2026-11-23 | PASS             | Deferred from task 5.2 (desktop icons clickable).                                                                    |

## 3. Stage Manager and Reveal Desktop

| ID   | Area          | Steps                                                                                                                                                                   | Expected result                                                               | Req | macOS | Date | Result           | Notes |
| ---- | ------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- | --- | ----- | ---- | ---------------- | ----- |
| S-01 | Stage Manager | System Settings › Desktop & Dock: turn Stage Manager on and set "Show Items: In Stage Manager" off ("Show Desktop Items" off). Open two apps, then click the wallpaper. | The phrase stays visible on the desktop, also while app windows are shown.    | 1.8 | —     | —    | pending (manual) |       |
| S-02 | Stage Manager | Same as S-01 with "Show Items: In Stage Manager" on ("Show Desktop Items" on).                                                                                          | The phrase stays visible; desktop icons stay clickable through it.            | 1.8 | —     | —    | pending (manual) |       |
| S-03 | Reveal        | Stage Manager off. Set "Click wallpaper to reveal desktop" to "Always". Open several windows, click the wallpaper, then click it again.                                 | The windows move away, the phrase stays visible and does not move or animate. | 1.8 | —     | —    | pending (manual) |       |
| S-04 | Reveal        | Set "Click wallpaper to reveal desktop" to "Only in Stage Manager" and repeat S-01 (Stage Manager on, "Show Items: In Stage Manager" off) and S-03.                     | Same as S-01 and S-03.                                                        | 1.8 | —     | —    | pending (manual) |       |
| S-05 | Show Desktop  | Use Show Desktop (`F11`, `fn F11` or the trackpad spread gesture).                                                                                                      | The phrase stays visible on the revealed desktop.                             | 1.8 | —     | —    | pending (manual) |       |

## 4. Spaces and Full-Screen Apps

| ID   | Area        | Steps                                                                                              | Expected result                                                                       | Req | macOS | Date | Result           | Notes |
| ---- | ----------- | -------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------- | --- | ----- | ---- | ---------------- | ----- |
| P-01 | Spaces      | Create three Spaces in Mission Control. Switch between them with `⌃←`/`⌃→` and the trackpad swipe. | The phrase is on the desktop of every Space and does not slide with the Space change. | 1.7 | —     | —    | pending (manual) |       |
| P-02 | Full screen | Put an app into full screen, swipe to the neighbouring desktop and back, then leave full screen.   | The phrase is shown on every desktop, unchanged and without animation.                | 1.7 | —     | —    | pending (manual) |       |

## 5. Mission Control and Window Cycling

| ID   | Area            | Steps                                                                             | Expected result                                                                             | Req      | macOS           | Date       | Result           | Notes                                                                                                       |
| ---- | --------------- | --------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------- | -------- | --------------- | ---------- | ---------------- | ----------------------------------------------------------------------------------------------------------- |
| W-01 | Window list     | List on-screen windows excluding desktop elements (`CGWindowListCopyWindowInfo`). | No TickeTack window in the normal window list.                                              | 1.6      | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | 0 TickeTack windows with `.optionOnScreenOnly` + `.excludeDesktopElements`. Collection behavior: unit test. |
| W-02 | App switcher    | Press `⌘Tab`.                                                                     | TickeTack is not listed.                                                                    | 1.6, 6.5 | —               | —          | pending (manual) |                                                                                                             |
| W-03 | Window cycling  | In Finder with two windows, press `` ⌘` `` repeatedly.                            | Focus cycles only between app windows; the overlay is never focused or brought forward.     | 1.6      | —               | —          | pending (manual) |                                                                                                             |
| W-04 | Mission Control | Open Mission Control and App Exposé.                                              | The overlay is not shown as a window thumbnail; the phrase stays on the desktop afterwards. | 1.6      | —               | —          | pending (manual) |                                                                                                             |

## 6. Displays

| ID   | Area        | Steps                                                                                                                                                                                                                                   | Expected result                                                                                                                                 | Req           | macOS | Date | Result             | Notes                                                  |
| ---- | ----------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- | ------------- | ----- | ---- | ------------------ | ------------------------------------------------------ |
| D-01 | Selection   | Connect two displays. "Allgemein" › "Monitorauswahl": choose "Alle Monitore".                                                                                                                                                           | The phrase is on both displays, the same phrase at the same moment.                                                                             | 1.4, 3.1, 3.2 | —     | —    | pending (hardware) | Only the built-in display was available on 2026-11-20. |
| D-02 | Selection   | Choose one display by name in "Monitorauswahl".                                                                                                                                                                                         | Within 1 s the phrase is only on that display.                                                                                                  | 3.3, 3.8      | —     | —    | pending (hardware) |                                                        |
| D-03 | Unplug      | With a single external display selected, unplug it.                                                                                                                                                                                     | Within 2 s the phrase is on the main display; the picker shows "… (nicht verbunden)" and keeps the entry.                                       | 3.4, 3.5      | —     | —    | pending (hardware) |                                                        |
| D-04 | Replug      | Plug the display back in.                                                                                                                                                                                                               | Within 2 s the phrase returns to that display only.                                                                                             | 3.4, 3.7      | —     | —    | pending (hardware) |                                                        |
| D-05 | Resolution  | System Settings › Displays: change the resolution of a display, then change it back.                                                                                                                                                    | Within 2 s the phrase is placed correctly inside the visible area, clear of menu bar and Dock.                                                  | 3.5, 4.5      | —     | —    | pending (manual)   | Possible with the built-in display alone.              |
| D-06 | Arrangement | Rearrange two displays in System Settings › Displays; move the menu bar to the other display.                                                                                                                                           | Within 2 s the phrase is placed correctly on every included display.                                                                            | 3.5           | —     | —    | pending (hardware) |                                                        |
| D-07 | Debounce    | Unplug and replug a display quickly several times, then wait about 1 s for the changes to settle (0.5 s debounce). Optionally list the windows with the `CGWindowListCopyWindowInfo` script from [Automated Checks](#automated-checks). | Exactly one phrase per included display, with no duplicate or stacked text; the script lists exactly one TickeTack window per included display. | 3.6           | —     | —    | pending (hardware) | Needs a second display.                                |

## 7. Sleep and Wake

| ID   | Area          | Steps                                                                                           | Expected result                                                              | Req | macOS | Date | Result           | Notes |
| ---- | ------------- | ----------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------- | --- | ----- | ---- | ---------------- | ----- |
| Z-01 | System sleep  | Choose Apple menu › Sleep. Wait at least two minutes, wake and unlock.                          | Within 1 s after the desktop is visible the phrase shows the current minute. | 2.3 | —     | —    | pending (manual) |       |
| Z-02 | Display sleep | Let only the displays sleep (Hot Corner or `pmset displaysleepnow`) for two minutes, then wake. | Within 1 s after the desktop is visible the phrase shows the current minute. | 2.3 | —     | —    | pending (manual) |       |

## 8. Clock and Time Zone

| ID   | Area           | Steps                                                                                                             | Expected result                                                                                 | Req | macOS | Date | Result           | Notes                                       |
| ---- | -------------- | ----------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- | --- | ----- | ---- | ---------------- | ------------------------------------------- |
| T-01 | Minute         | Watch the menu bar clock (with seconds) at a minute boundary.                                                     | The phrase changes within 1 s of the new minute.                                                | 2.1 | —     | —    | pending (manual) |                                             |
| T-02 | Clock change   | System Settings › General › Date & Time: turn off automatic time, set the clock 2 hours back, then forward.       | Within 1 s the phrase matches the new time, and it keeps updating at the new minute boundaries. | 2.4 | —     | —    | pending (manual) | Needs admin rights. Restore automatic time. |
| T-03 | Time zone      | Turn off automatic time zone and choose a time zone with a different hour (for example New York).                 | Within 1 s the phrase shows the current minute in the new time zone.                            | 2.5 | —     | —    | pending (manual) | Needs admin rights. Restore time zone.      |
| T-04 | Day and locale | Set the clock to 23:59 and wait for midnight; change the region in System Settings › General › Language & Region. | Within 1 s the phrase shows the current minute.                                                 | 2.6 | —     | —    | pending (manual) | Restore region and automatic time.          |

## 9. Launch at Login

| ID   | Area            | Steps                                                                                                                                 | Expected result                                                                                                                                                          | Req      | macOS | Date | Result           | Notes                            |
| ---- | --------------- | ------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------- | ----- | ---- | ---------------- | -------------------------------- |
| G-01 | Default         | Fresh install: open "Allgemein".                                                                                                      | "TickeTack beim Anmelden öffnen" is off.                                                                                                                                 | 7.1      | —     | —    | pending (manual) |                                  |
| G-02 | Turn on         | Turn "TickeTack beim Anmelden öffnen" on. Open System Settings › General › Login Items. Log out and log in.                           | TickeTack is listed under "Open at Login" and starts after login, showing the phrase.                                                                                    | 7.2      | —     | —    | pending (manual) | Use the copy in `/Applications`. |
| G-03 | Turn off        | Turn the option off and check Login Items again.                                                                                      | TickeTack is no longer listed.                                                                                                                                           | 7.3      | —     | —    | pending (manual) |                                  |
| G-04 | System Settings | Change the TickeTack login item in System Settings › General › Login Items, close and re-open the settings window ("Einstellungen…"). | The toggle shows the state System Settings reports.                                                                                                                      | 7.4      | —     | —    | pending (manual) |                                  |
| G-05 | Approval        | If macOS asks for approval (item disabled under "Allow in the Background"), open "Allgemein".                                         | The hint "Das Öffnen beim Anmelden muss in den Systemeinstellungen erlaubt werden." and the button "Systemeinstellungen öffnen" are shown; the button opens Login Items. | 7.5, 7.6 | —     | —    | pending (manual) | An error shows as "Fehler: …".   |

## 10. Settings and Persistence

| ID    | Area        | Steps                                                                                                                  | Expected result                                                                                                                                   | Req           | macOS           | Date       | Result           | Notes                                                                            |
| ----- | ----------- | ---------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- | ------------- | --------------- | ---------- | ---------------- | -------------------------------------------------------------------------------- |
| R-01  | Apply       | Change "Schrift", "Schriftgröße", "Textfarbe" (with opacity), "Position", a variant in "Sprache" and "Monitorauswahl". | Each change shows on all displays within 1 s, without a save step.                                                                                | 2.7, 4.7, 8.4 | —               | —          | pending (manual) |                                                                                  |
| R-02  | Persistence | After R-01, choose "TickeTack beenden" and relaunch the app.                                                           | The variant, text style and monitor selection from before are restored.                                                                           | 8.5           | —               | —          | pending (manual) | Deferred from task 5.2. Not automated, to leave the real app defaults untouched. |
| R-03  | Relaunch    | Quit and relaunch the app without changing settings.                                                                   | The app starts again with one overlay per display.                                                                                                | 1.1           | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | Second launch: 1 window at layer −2147483622, clean quit via Apple event.        |
| PL-01 | Default     | Start the app with no stored settings (a fresh user account, or after the defaults domain was cleared by its owner).   | The phrase is centered on each display.                                                                                                           | 4.9           | —               | —          | pending (manual) |                                                                                  |
| PL-02 | Preview     | Open "Design". Look at the "Position" row.                                                                             | A preview of the selected display shows the dimmed menu bar and Dock areas, a dashed allowed area and the sample phrase at the current placement. | 4.4           | —               | —          | pending (manual) |                                                                                  |
| PL-03 | Drag        | Drag the phrase in the preview to another spot, then outside the dashed area, and release.                             | The marker follows the pointer and stays inside the dashed area. On release, the phrase on the wallpaper moves to the matching spot within 1 s.   | 4.4, 4.10     | —               | —          | pending (manual) |                                                                                  |
| PL-04 | Keyboard    | Click the preview or reach it with `Tab`, then press the arrow keys.                                                   | The preview shows a focus ring and each arrow key moves the marker and the wallpaper phrase a small step; it stops at the edges.                  | 4.12, 8.7     | —               | —          | pending (manual) |                                                                                  |
| PL-05 | VoiceOver   | With VoiceOver on, move to the preview and use `VO` + `⇧` + arrows or the actions menu.                                | VoiceOver reads "Position", the placement in words (for example "Mitte") and the arrow-key hint; the actions move the phrase.                     | 4.12, 8.7     | —               | —          | pending (manual) |                                                                                  |
| PL-06 | Displays    | With two displays and "Alle Monitore", place the phrase near the bottom right. Change the resolution of one display.   | The phrase sits at the same relative spot on both displays and after the resolution change.                                                       | 4.11          | —               | —          | pending (manual) |                                                                                  |
| PL-07 | Migration   | Run the new build once over settings saved by the previous build with a non-default nine-position choice.              | The phrase appears at the same place as before.                                                                                                   | 4.13          | —               | —          | pending (manual) |                                                                                  |

## 11. Accessibility and Keyboard

| ID   | Area      | Steps                                                                                                                                    | Expected result                                                                                               | Req | macOS | Date | Result           | Notes                                                                 |
| ---- | --------- | ---------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------- | --- | ----- | ---- | ---------------- | --------------------------------------------------------------------- |
| A-01 | VoiceOver | Turn VoiceOver on (`⌘F5`). Walk through the tabs "Design", "Sprache" and "Allgemein" with `VO` + arrow keys.                             | Every control is announced with a meaningful German label and value (for example "Schriftgröße", "64 Punkt"). | 8.7 | —     | —    | pending (manual) |                                                                       |
| A-02 | Keyboard  | Without the mouse: open the settings with `⌘,` from the menu, move between tabs and controls with `Tab`/arrow keys, change each control. | Every control can be reached and operated with the keyboard.                                                  | 8.7 | —     | —    | pending (manual) | Turn on System Settings › Keyboard › "Keyboard navigation" if needed. |

## 12. Idle Performance

| ID   | Area | Steps                                                                                  | Expected result                                             | Req | macOS           | Date       | Result           | Notes                                        |
| ---- | ---- | -------------------------------------------------------------------------------------- | ----------------------------------------------------------- | --- | --------------- | ---------- | ---------------- | -------------------------------------------- |
| C-01 | CPU  | Sample the running app with `top -pid <pid> -stats pid,cpu,idlew` or Activity Monitor. | Average CPU below 0.1 %, no wakeups beyond the minute tick. | 2.8 | 27.2.1 (26B131) | 2026-11-20 | PASS (automated) | 4 samples at 5 s: 0.0 % CPU, 0 idle wakeups. |

## 13. Repeat on macOS 26

Repeat the sections below on a Mac running macOS 26.

| ID   | Area                     | Steps                 | Expected result  | Req           | macOS | Date | Result             | Notes                                |
| ---- | ------------------------ | --------------------- | ---------------- | ------------- | ----- | ---- | ------------------ | ------------------------------------ |
| X-01 | Layering                 | Repeat L-01 to L-04.  | As in section 2. | 1.2, 1.5, 9.6 | —     | —    | pending (macOS 26) | The developer Mac runs macOS 27.2.1. |
| X-02 | Stage Manager and reveal | Repeat S-01 to S-05.  | As in section 3. | 1.8, 9.6      | —     | —    | pending (macOS 26) |                                      |
| X-03 | Spaces                   | Repeat P-01 and P-02. | As in section 4. | 1.7, 9.6      | —     | —    | pending (macOS 26) |                                      |
| X-04 | Window lists             | Repeat W-01 to W-04.  | As in section 5. | 1.6, 9.6      | —     | —    | pending (macOS 26) |                                      |
| X-05 | Displays                 | Repeat D-01 to D-07.  | As in section 6. | 3.5, 9.6      | —     | —    | pending (macOS 26) |                                      |
| X-06 | Sleep and wake           | Repeat Z-01 and Z-02. | As in section 7. | 2.3, 9.6      | —     | —    | pending (macOS 26) |                                      |

---

## Automated Checks

Run on 2026-11-20, macOS 27.2.1 (build 26B131), Apple silicon (arm64), one built-in display (1512×982 points). The Debug app was built with `-derivedDataPath` outside the repo and launched with `open`.

- `lsappinfo info -app TickeTack` → `type="UIElement"`, `Arch=ARM64` (M-01).
- A `swift` script calling `CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID)` → one TickeTack window, layer `CGWindowLevelForKey(.desktopWindow) + 1`, bounds equal to the screen frame, on screen (L-01). The same call with `[.optionOnScreenOnly, .excludeDesktopElements]` lists no TickeTack window (W-01).
- `top -l 4 -s 5 -pid <pid> -stats pid,cpu,idlew` → 0.0 % CPU and 0 idle wakeups in every sample (C-01).
- `osascript -e 'tell application id "de.ticketack.TickeTack" to quit'` → exit 0, the process ended, no TickeTack window left (M-06). A second launch and quit behaved the same (R-03).

Screenshots and visual checks were not automated: the terminal has no Screen Recording permission.

## Failure Log

Add one row per `FAIL`. Each failure is either fixed and re-run to a pass, or kept as a known issue with a follow-up ticket.

| ID  | Date | macOS | Failure | Resolution (fixed & re-run / known issue) | Re-run result | Follow-up ticket |
| --- | ---- | ----- | ------- | ----------------------------------------- | ------------- | ---------------- |
| —   | —    | —     | None    | —                                         | —             | —                |
