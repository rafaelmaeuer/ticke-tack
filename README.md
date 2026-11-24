# TickeTack

Native Swift/SwiftUI rewrite of the TICKE-TACK word-clock app for macOS.

The original app (v1.8) ships only as an x86_64 binary and stops running when Rosetta 2 is removed in macOS 28. This rewrite targets Apple silicon (arm64) on macOS 14 Sonoma or later.

> **Status:** project setup. The app scope (word clock, themes, languages, alarms, login item, screensaver) is defined through specs in `.kiro/specs/`.

---

## Prerequisites

- macOS with Xcode 16 or later (includes `swift-format`)
- Git
- [Claude Code](https://code.claude.com/docs/en/overview) CLI or VSCode extension
- [CodeGraph](https://github.com/colbymchenry/codegraph) 1.6.3 or later
- Node.js 22+ (only for the CC-SDD upgrade script)
- [UV](https://docs.astral.sh/uv/) (only for `pre-commit`)

---

## Setup

```bash
git clone <repo-url> ticketack
cd ticketack

# Git hooks (worktree bootstrap)
mkdir -p .git/hooks
cp .githooks/post-checkout.sh .git/hooks/post-checkout
chmod +x .git/hooks/post-checkout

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

# App: build and run the app tests (same command as CI)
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

## CI & Releases

This repo uses a **main-only** flow: feature branches open PRs against `main`, and every merge is a release.

| Workflow           | Runs on                       | Does                                        |
| ------------------ | ----------------------------- | ------------------------------------------- |
| `build-main.yml`   | Feature pushes, PRs to `main` | Lint, build, test; version gate on PRs      |
| `release-main.yml` | Push to `main`                | GitHub Release `vX.X.X` from `CHANGELOG.md` |

Each PR owns one versioned section `## [X.X.X] - YYYY-MM-DD (summary)` at the top of `CHANGELOG.md` — there is no `## [Unreleased]` section. The version must be higher than the latest `v*` tag. Make `ci-success` the required status check in the branch protection for `main`.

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
