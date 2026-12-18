# Changelog

<!-- markdownlint-disable MD024 -->

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [0.7.0] - 2026-12-18 (App icon)

### Added

- App icon

### Changed

- App version set to 0.7.0

## [0.6.0] - 2026-11-24 (Hideable menu bar item)

### Added

- Option in Allgemein to hide the menu bar item, with a hint how to get back
- Opening the running app again shows the settings window
- "TickeTack beenden" button in Allgemein

### Changed

- Settings window managed by the app, with the same toolbar tabs
- All settings tabs share the height of the design tab

## [0.5.0] - 2026-11-24 (Raleway Thin default font)

### Added

- Bundled Raleway Thin font with its SIL Open Font License text
- "Raleway Thin (Standard)" and "Systemschrift" entries in the font picker
- Open and closed hand cursors on the phrase marker in the placement preview

### Changed

- Default style uses Raleway Thin at 96 pt, like the original's default design

### Fixed

- Phrase marker follows the pointer when dragged, also inside the design tab
- Text cursor and focus ring no longer shown over the placement preview

## [0.4.0] - 2026-11-23 (Free phrase placement)

### Added

- Placement preview in the design tab to drag the phrase to any spot
- Arrow-key and VoiceOver control of the phrase placement

### Changed

- Phrase placed freely and centered by default, replacing the nine positions
- Stored nine-position choices migrated to the same spot

### Fixed

- Tick marks no longer drawn under the font size slider

## [0.3.0] - 2026-11-20 (Desktop overlay app)

### Added

- Menu bar app showing the time phrase on the desktop wallpaper of each display
- Settings for font, size, color, position, variant and monitor selection
- Launch at login and German user interface
- Manual test checklist for desktop, display and system behavior

## [0.2.0] - 2026-11-20 (Time phrase engine)

### Added

- Time phrase engine package with all seven German variants of the original
- Golden fixtures from the original phrases to verify the engine output
- Specs and steering for the phrase engine and the overlay app

## [0.1.0] - 2026-11-20 (Project setup)

### Added

- Project scaffold adapted from the Claude Code SDD template
- Self-contained macOS CI with version gate and GitHub Release workflow
