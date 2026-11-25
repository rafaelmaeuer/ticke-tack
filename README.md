# TickeTack

Native Swift/SwiftUI rewrite of the TICKE-TACK word-clock app for macOS.

The original app (v1.8) ships only as an x86_64 binary and stops running when Rosetta 2 is removed in macOS 28. This rewrite targets Apple silicon (arm64) on macOS 14 Sonoma or later.

---

## Prerequisites

- macOS with Xcode 16 or later (includes `swift-format`)
- Git
- [Claude Code](https://code.claude.com/docs/en/overview) CLI or VSCode extension
- [CodeGraph](https://github.com/colbymchenry/codegraph) 1.6.3 or later
- Node.js 22+ (only for the CC-SDD upgrade script)

---

## Setup

```bash
git clone <repo-url> ticketack
cd ticketack

# CodeGraph index
codegraph init
```

### Original App Reference

Place the original `TICKE-TACK.app` in `original/` to use it as a behavior reference. The folder is gitignored — never commit the bundle or reuse its assets.

---

## Build & Test

```bash
# Lint
git ls-files -z '*.swift' | xargs -0 xcrun swift-format lint --strict --configuration .swift-format

# App: build and run the app tests
xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO

# Engine: run the Time Phrase Engine package tests
swift test --package-path Packages/TimePhraseEngine
```

### Run the app

```bash
xcodebuild build -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' -derivedDataPath build
open build/Build/Products/Debug/TickeTack.app
```

Or open `TickeTack.xcodeproj` in Xcode and run the `TickeTack` scheme.

### Manual testing

Before a release, run the [manual test checklist](docs/manual-test-checklist.md). It covers desktop layering, Stage Manager, Spaces, displays, sleep and wake, launch at login, VoiceOver and macOS 26.

### Fonts

The default phrase font is Raleway Thin v3.000 from [github.com/impallari/Raleway](https://github.com/impallari/Raleway), shipped unmodified under the SIL Open Font License 1.1. The license text is in `TickeTack/Resources/Fonts/OFL.txt` and ships with the app.

---

## Releases

This repo uses a **main-only** flow without CI: feature branches open PRs against `main`, and every merge is a release.

Each PR owns one versioned section `## [X.X.X] - YYYY-MM-DD (summary)` at the top of `CHANGELOG.md` — there is no `## [Unreleased]` section. The version must be higher than the latest `v*` tag. Before merging, run lint and both test commands from [Build & Test](#build--test) locally. After the merge, tag the merge commit with an annotated `vX.X.X` tag.

---

## Development Workflow

All work follows Spec-Driven Development with Claude Code (CC-SDD v3):

```text
/branch  →  /plan  →  /kiro-discovery  →  spec (requirements → design → tasks)  →  /kiro-impl  →  /kiro-validate-impl  →  /done
```

See `CLAUDE.md` for commands, conventions and the full workflow.

### Upgrading CC-SDD

```bash
./.kiro/scripts/upgrade-cc-sdd.sh
```

Never run `npx cc-sdd@latest` directly — the wrapper keeps `kiro-discovery` and `kiro-impl` model-invocable.
