# CLAUDE.md — TickeTack

Native rewrite of the **TICKE-TACK** macOS word-clock app. The original (v1.8, 2017, bundle `de.augenzucker.ticketack`) ships as an x86_64-only binary and stops running once Rosetta 2 is removed (macOS 28). This repo rebuilds it as a native Apple silicon (arm64) Swift/SwiftUI app for macOS 14+.

---

## Original App (Reference Only)

`original/TICKE-TACK.app` is a local, gitignored reference copy. **Never commit it and never copy its assets, fonts, HTML or audio into the rewrite.** Use it only to understand behavior.

| Aspect   | Original                                                                     |
| -------- | ---------------------------------------------------------------------------- |
| Binary   | Mach-O x86_64, Swift 5 / AppKit, Xcode 11, min. macOS 10.12                  |
| UI       | HTML/CSS/JS rendered in a WebView (`Resources/html`)                         |
| Features | Word clock, themes/designs, languages (de/en+), alarms with sound, settings  |
| Extras   | Login-item helper (`TicketackLauncher.app`), screensaver variant (`htmlscr`) |
| Store    | Mac App Store (App ID 486501473), category Lifestyle                         |

---

## Stack

| Concern    | Choice                                                         |
| ---------- | -------------------------------------------------------------- |
| Language   | Swift 6 (strict concurrency)                                   |
| UI         | SwiftUI, AppKit only where SwiftUI has no equivalent           |
| Arch       | arm64 (Apple silicon only)                                     |
| Min. macOS | 14 Sonoma                                                      |
| Tests      | Swift Testing / XCTest via `xcodebuild test`                   |
| Formatting | `swift-format` (bundled with Xcode), config in `.swift-format` |
| Login item | `SMAppService` (replaces the embedded launcher helper)         |

---

## Commands

```bash
# Lint
git ls-files -z '*.swift' | xargs -0 xcrun swift-format lint --strict --configuration .swift-format

# Format
git ls-files -z '*.swift' | xargs -0 xcrun swift-format format --in-place --configuration .swift-format

# Build & test (scheme name set in .github/workflows/build-main.yml)
xcodebuild test -project TickeTack.xcodeproj -scheme TickeTack -destination 'platform=macOS' CODE_SIGNING_ALLOWED=NO
```

---

## Daily Workflow

| Command         | Description                                          |
| --------------- | ---------------------------------------------------- |
| `/ticket [ID]`  | Load a Jira ticket and move it to "In Progress"      |
| `/ticket-list`  | List tickets in the current sprint                   |
| `/branch`       | Create feature branch with conventional naming       |
| `/plan [task]`  | Start Spec-Driven planning (MANDATORY before coding) |
| `/changelog`    | Update the PR's versioned section in CHANGELOG.md    |
| `/commit`       | Smart commit with Conventional Commits               |
| `/release`      | Version the current feature PR (main-only flow)      |
| `/pull-request` | Create PR from changelog entries                     |
| `/done`         | Clean session close — cleanup, changelog, PR prep    |

```text
/ticket [ID]  →  /branch  →  /plan  →  implement  →  /changelog  →  /commit  →  /done
```

---

## Release Flow (main only)

This repo has **no `dev` branch** and **no `## [Unreleased]` section**. Feature branches open PRs against `main`, and every merge to `main` is a release.

1. Feature branch start — the first changelog edit (or `/release`) opens a versioned section `## [X.X.X] - YYYY-MM-DD (short summary)` at the top of `CHANGELOG.md`, bumped above the latest `v*` tag.
2. Same PR — later changes go into that section. A versioned section not yet on `origin/main` belongs to the current PR; never open a second one.
3. Merge to `main` — `release-main.yml` creates the GitHub Release `vX.X.X` from that section.

### CI (`.github/workflows/`)

| File               | Trigger                                 | Purpose                                                   |
| ------------------ | --------------------------------------- | --------------------------------------------------------- |
| `build-main.yml`   | Push to non-main branches, PR to `main` | swift-format lint, `xcodebuild test`, version gate on PRs |
| `release-main.yml` | Push to `main`                          | GitHub Release from the first `## [X.X.X]` heading        |

- Workflows are self-contained (GitHub-hosted `macos-15` runner). No org reusable workflows, no Azure, no Docker.
- `ci-success` is the single required status check. Add every new CI job to its `needs`.
- The version gate fails if the first `## [X.X.X]` heading is missing or not higher than the latest `v*` tag.
- Code signing, notarization and distribution are not set up yet — define them in a spec.

---

## Spec-Driven Development (CC-SDD v3)

Every feature follows this workflow — no exceptions. CC-SDD v3 ships as skills under `.claude/skills/kiro-*/`. All spec files live in `.kiro/specs/<feature-name>/` and steering files in `.kiro/steering/`, both committed to the repo.

### Steering vs Specs

- **Steering** (`.kiro/steering/`) — project-wide rules and persistent project memory. Defaults: `product.md`, `tech.md`, `structure.md`. Custom files managed via `/kiro-steering-custom`.
- **Specs** (`.kiro/specs/<feature-name>/`) — per-feature formalized process (requirements, design, tasks, research, validation).

Spec and implementation skills load the core steering files (`product.md`, `tech.md`, `structure.md`) and reuse them from context rather than rereading unchanged files. Custom steering is loaded only when project rules require it or it is relevant to the task.

### Phase 0 — Project Memory (one-time)

```text
/kiro-steering              → Bootstrap steering from codebase
/kiro-steering-custom       → Add custom steering files
```

Keep steering current and verify alignment with `/kiro-spec-status` after major changes.

### Phase 1 — Discovery (mandatory entry point)

```text
/kiro-discovery "<idea>"    → Routes work into one of five paths and writes
                              brief.md + roadmap.md as needed.
```

| Path  | When                                                               | Output                            | Follow-up                                        |
| ----- | ------------------------------------------------------------------ | --------------------------------- | ------------------------------------------------ |
| **A** | Request extends an existing spec's domain                          | (no new files)                    | `/kiro-spec-requirements <existing-feature>`     |
| **B** | Bug fix, config change, trivial refactor — no spec boundary needed | (no new files)                    | Implement directly → `/done`                     |
| **C** | One new spec, fits a single boundary                               | `.kiro/specs/<name>/brief.md`     | `/kiro-spec-init <name>` (or `/kiro-spec-quick`) |
| **D** | Multi-domain or >20-task work                                      | `roadmap.md` + brief per new spec | `/kiro-spec-batch`                               |
| **E** | Mixed: some existing-spec updates, some new specs, some direct     | `roadmap.md` + brief per new spec | `/kiro-spec-batch` (or `init` if one new spec)   |

### Phase 2 — Specification (Paths C / D / E)

```text
/kiro-spec-quick <feature> [--auto]   → Interactive or automatic spec generation

/kiro-spec-init "<description>"       → Initialize spec directory & metadata
/kiro-spec-requirements <feature>     → EARS-format requirements
/kiro-validate-gap <feature>          → (optional) Validate requirements gap
/kiro-spec-design <feature> [-y]      → Generate technical design
/kiro-validate-design <feature>       → (optional) Review design quality
/kiro-spec-tasks <feature> [-y]       → Break into implementation tasks

/kiro-spec-batch                      → All specs from roadmap.md by dependency wave
```

### Phase 3 — Implementation

```text
/kiro-impl <feature> [tasks] [--review required|inline|off]
                               → TDD implementation
/kiro-validate-impl <feature>  → Feature-level integration validation
/kiro-spec-status <feature>    → Check phase & approval status (use anytime)
```

- **Autonomous** (no task numbers) — fresh subagent per task with independent reviewer + final validation.
- **Manual** (task numbers, e.g. `1,2,3`) — selected tasks in the main context, still reviewer-gated.
- `--review required` (default), `inline`, or `off` (then `/kiro-validate-impl` is the mandatory gate).

Supporting skills: `kiro-review`, `kiro-debug`, `kiro-verify-completion`.

**Rule:** if there is even a 1% chance a skill applies to the current task, invoke it.

### Rules

- 3-phase approval workflow: Requirements → Design → Tasks → Implementation
- Human review required at each planning phase; `-y` flag only for intentional fast-track
- No code before approved tasks
- TDD mandatory: tests written before implementation code
- Always run `/kiro-validate-impl` after `kiro-impl` completes
- If scope changes: update the spec before continuing
- Think and respond in English; spec Markdown uses the language in `spec.json.language`

### Upgrading CC-SDD

Always upgrade via `./.kiro/scripts/upgrade-cc-sdd.sh`, never `npx cc-sdd@latest` directly — the wrapper re-applies the patch that keeps `kiro-discovery` and `kiro-impl` model-invocable.

---

## Swift Conventions

The Salestech Development Guidelines (`.claude/rules/dev-guidelines.md`) apply where language-agnostic: Git workflow, commits, comments (why, not what; `TODO(<ticket>)` only), naming clarity, accessibility, secrets, dependencies. Swift specifics:

- 4-space indentation, max 120 characters per line, enforced by `swift-format`.
- Types and protocols `PascalCase`; functions, properties and enum cases `camelCase`; booleans `is`/`has`/`should` prefix.
- One primary type per file; file named after it (`ClockFace.swift`).
- No force unwraps, `try!`, or implicitly unwrapped optionals outside tests.
- Doc comments (`///`) on all non-private types and functions.
- Views stay thin: state and logic in `@Observable` models, time and locale injected for testability.
- Accessibility: every view has meaningful VoiceOver labels; never rely on color alone (WCAG 2.1 AA intent).
- Prefer Apple frameworks; any third-party Swift package needs justification in the PR description.

---

## MCP Servers

| Server        | Purpose                               | Setup                                                                        |
| ------------- | ------------------------------------- | ---------------------------------------------------------------------------- |
| CodeGraph MCP | Semantic code graph for exploration   | Committed `.mcp.json` (`codegraph serve --mcp`); run `codegraph init`        |
| Notion MCP    | Development guidelines                | `claude mcp add --transport http notion https://mcp.notion.com/mcp`          |
| Atlassian MCP | Jira ticket sync (optional)           | `claude mcp add --transport http atlassian https://mcp.atlassian.com/v1/mcp` |
| Figma MCP     | Design context (optional)             | `claude mcp add --transport http figma-remote-mcp https://mcp.figma.com/mcp` |
| SonarQube MCP | Code quality (optional, Docker)       | Committed `.mcp.json`; token in gitignored `.sonarqube.env`                  |

No SonarCloud project is configured for this repo.

---

## Project Structure

```text
.claude/               # Agents, commands, hooks, rules, skills, settings
.codegraph/            # Code knowledge graph (codegraph init)
.githooks/             # Tracked git hooks; copy to .git/hooks/ after cloning
.github/workflows/     # build-main.yml, release-main.yml
.kiro/                 # CC-SDD scripts, settings, steering, specs
original/              # Gitignored x86_64 reference app — never commit
.swift-format          # swift-format configuration
CHANGELOG.md
```

The app source layout (Xcode project, targets, modules) is defined by the first spec.

---

## Rules (Always Active)

| Rule                         | Description                                         |
| ---------------------------- | --------------------------------------------------- |
| `rules/file-paths.md`        | Always wrap file paths in double quotes             |
| `rules/commits.md`           | Conventional Commits standard, never Co-Authored-By |
| `rules/error-handling.md`    | Offer to save errors as rules                       |
| `rules/dev-guidelines.md`    | Salestech Products Development Guidelines           |
| `rules/changelog.md`         | CHANGELOG version convention and terse entries      |
| `rules/pull-requests.md`     | PR base branch, draft creation, no AI attribution   |
| `rules/review-findings.md`   | Severity handling of review findings and stop rule  |
| `rules/production-access.md` | Read-only production access, no secret retrieval    |

---

## Permissions (settings.json)

**Allowed:** `cd`, `ls`, `find`, `cat`, `mkdir`
**Denied:** `.env` files, `secrets/`, `rm -f`, `rm -rf`, `git push --force`
