While the core Spec-Driven Development (SDD) lifecycle and Red-Green-Refactor (TDD) discipline define how specifications evolve into verified implementations, real-world software engineering requires supporting workflows that manage version control checkpoints, incoming issue triage, maintenance chores, operator readiness gates, and portfolio-wide observability. In the `zuraffa_session` repository, six modular extensions—**`git`**, **`gh-triage`**, **`bug`**, **`chore`**, **`gym`**, and **`spec-stats`**—are installed under `.specify/extensions/` and wired into the Spec Kit lifecycle via declarative manifests (`extension.yml`) and the global hook registry (`.specify/extensions.yml`). Together, these extensions transform an isolated specification workflow into a complete, automated engineering pipeline where Git branches and commits are managed deterministically, GitHub issues are classified and routed without infinite loops, bugs and chores are tracked in dedicated artifact roots, operator competence is gated before implementation, and every specification's health is observable at a glance.
Sources: [extensions.yml](.specify/extensions.yml#L1-L40), [workflow-registry.json](.specify/workflows/workflow-registry.json#L1-L13)

## Extension Ecosystem and Hook Integration Architecture

Every installed extension declares its identity, required external tools, provided slash commands, configuration templates, and lifecycle hooks in a `schema_version: "1.0"` manifest (`extension.yml`). When the Spec Kit runtime initializes or executes a workflow step, it consults `.specify/extensions.yml`, which aggregates all enabled extensions (`bug`, `chore`, `gh-triage`, `git`, `gym`, `spec-stats`, `tdd`) and orders their hook executions by `priority`, `optional` status, and `condition`. Because `settings.auto_execute_hooks` is set to `true`, mandatory hooks (`optional: false`) run automatically to establish repository preconditions, while optional hooks (`optional: true`) prompt the operator or agent before executing side-effectful actions such as committing changes or running the GYM gate check.
Sources: [extensions.yml](.specify/extensions.yml#L1-L57), [extension.yml](.specify/extensions/git/extension.yml#L1-L40)

The diagram below illustrates the structural relationship between the six supporting extensions, their artifact directories, their underlying execution engines, and the core SDD lifecycle hooks they intercept. Before examining the diagram, note that **solid arrows** represent mandatory or default hook bindings registered in `.specify/extensions.yml`, whereas **dashed arrows** represent optional or explicit operator-invoked commands.

```mermaid
graph TD
    subgraph CoreLifecycle["Core SDD Lifecycle Hooks (.specify/extensions.yml)"]
        H1["before_constitution"]
        H2["before_specify"]
        H3["before/after_clarify, plan, tasks"]
        H4["before_implement"]
        H5["after_implement"]
    end

    subgraph SupportingExtensions["Supporting Workflow Extensions"]
        GIT["git Extension<br/>(Branching & Auto-Commit)"]
        GYM["gym Extension<br/>(Operator Forging & Gate)"]
        GH["gh-triage Extension<br/>(Issue Fetch, Classify & Label)"]
        BUG["bug Extension<br/>(.specify/bugs/&lt;slug&gt;/)"]
        CHORE["chore Extension<br/>(.specify/chores/&lt;slug&gt;/)"]
        STATS["spec-stats Extension<br/>(.specify/stats/)"]
    end

    subgraph Engines["Execution Engines & Artifacts"]
        GS["Bash / PowerShell / Python Scripts<br/>(create-new-feature-branch, auto-commit)"]
        GYMS["Node.js Runner & Drop Recorder<br/>(gym-runner.mjs, drop.mjs)"]
        GHS["Bash + gh + jq Engine<br/>(gh-triage.sh)"]
        SPROCS["Specs Root<br/>(specs/&lt;n&gt;-&lt;slug&gt;/)"]
        SSTATS["Dashboard & Run History<br/>(SPEC-STATS.md, stats.json, runs.json)"]
    end

    H1 -->|Mandatory| GIT
    H2 -->|Mandatory| GIT
    H3 -->|Optional Auto-Commit| GIT
    H4 -->|Optional Gate Check| GYM
    H5 -->|Optional Auto-Commit| GIT

    GIT --> GS
    GYM --> GYMS
    GH --> GHS
    GH -->|Classified 'bug'| BUG
    GH -->|Classified 'chore'| CHORE
    GH -->|Classified 'feature'| SPROCS

    BUG --> STATS
    CHORE --> STATS
    SPROCS --> STATS
    STATS --> SSTATS
```

The table below summarizes the core metadata, required tools, artifact roots, and primary hook bindings across all six extensions as declared in their respective `extension.yml` manifests.

| Extension ID | Display Name | Version | Required Tools | Artifact Root / Output | Registered Hooks |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`git`** | Git Branching Workflow | `1.0.0` | `git` (optional) | Git branches & commits | `before_constitution` (init), `before_specify` (feature), `before_*` & `after_*` (`speckit.git.commit`) |
| **`gh-triage`** | GitHub Issue Triage | `1.2.0` | `gh`, `jq` (required) | Delegates to `bug`, `chore`, `specify` | None (explicit `/speckit.gh-triage.*`) |
| **`bug`** | Bug Triage Workflow | `1.0.0` | `gh` (optional) | `.specify/bugs/<slug>/` | None (explicit or routed by `gh-triage`) |
| **`chore`** | Chore Workflow | `1.0.0` | `gh` (optional) | `.specify/chores/<slug>/` | None (explicit or routed by `gh-triage`) |
| **`gym`** | GYM — Operator Forging | `1.0.0` | `node` (required) | `gym/`, `exercises/`, `gym/.gate` | `before_implement` (`speckit.gym.gate`, optional) |
| **`spec-stats`** | Spec Stats Dashboard | `1.2.0` | `node` (required), `git` (opt) | `.specify/stats/SPEC-STATS.md`, `stats.json`, `runs.json` | None (explicit `/speckit.spec-stats.*`) |

Sources: [extension.yml](.specify/extensions/git/extension.yml#L1-L40), [extension.yml](.specify/extensions/gh-triage/extension.yml#L1-L40), [extension.yml](.specify/extensions/bug/extension.yml#L1-L43), [extension.yml](.specify/extensions/chore/extension.yml#L1-L41), [extension.yml](.specify/extensions/gym/extension.yml#L1-L47), [extension.yml](.specify/extensions/spec-stats/extension.yml#L1-L43)

## The `git` Extension: Branching Lifecycle and Checkpoint Commits

The **`git`** extension acts as the foundational state-management layer for the Spec Kit workflow, ensuring that every repository starts under version control, every specification is authored on an isolated feature branch, and intermediate workflow transitions can be checkpointed with clean commits. It provides five commands—`speckit.git.initialize`, `speckit.git.feature`, `speckit.git.validate`, `speckit.git.remote`, and `speckit.git.commit`—backed by cross-platform Bash, PowerShell, and Python scripts. Two of its hooks are **mandatory (`optional: false`)**: `before_constitution` executes `speckit.git.initialize` so a fresh project has an initial commit before governance rules are written, and `before_specify` executes `speckit.git.feature` so `spec.md` is created on a dedicated branch rather than `main`/`master`.
Sources: [extension.yml](.specify/extensions/git/extension.yml#L18-L50), [extensions.yml](.specify/extensions.yml#L76-L93)

Branch creation in `create-new-feature-branch.sh` supports two numbering strategies configured in `.specify/extensions/git/git-config.yml`: **`sequential`** (scanning `specs/` for the highest 3+ digit prefix and incrementing, e.g., `001-portable-browser-sessions`) and **`timestamp`** (`YYYYMMDD-HHMMSS-slug`). Advanced monorepo and multi-author workflows are supported through `branch_template` tokens (`{author}`, `{app}`, `{number}`, `{slug}`) or the shorthand `branch_prefix`, provided that `{slug}` never precedes `{number}` and the final path segment starts with `{number}-` so `check_feature_branch` in `git-common.sh` can validate it. If Git is unavailable or the directory is not a Git repository, the extension degrades gracefully by skipping branch creation and validation with a warning while allowing `specs/` directory creation to proceed.
Sources: [git-config.yml](.specify/extensions/git/git-config.yml#L1-L25), [git-common.sh](.specify/extensions/git/scripts/bash/git-common.sh#L25-L56), [create-new-feature-branch.sh](.specify/extensions/git/scripts/bash/create-new-feature-branch.sh#L60-L120)

Auto-commit hooks (`speckit.git.commit`) are registered across eight pre-command events (`before_clarify`, `before_plan`, `before_tasks`, `before_implement`, `before_checklist`, `before_analyze`, `before_taskstoissues`) and nine post-command events (`after_constitution`, `after_specify`, `after_clarify`, `after_plan`, `after_tasks`, `after_implement`, `after_checklist`, `after_analyze`, `after_taskstoissues`). When invoked, `auto-commit.sh` looks up the triggering `<event_name>` in `git-config.yml` (falling back to `auto_commit.default`), inspects `commit_style` (`fixed` vs `conventional`), and executes `git add .` followed by `git commit`. When `commit_style: conventional` is used, the agent generates a Conventional Commit message from the diff and passes it via `--message-file` to prevent shell interpolation vulnerabilities before the temporary file is deleted.
Sources: [extensions.yml](.specify/extensions.yml#L32-L39), [speckit.git.commit.md](.specify/extensions/git/commands/speckit.git.commit.md#L9-L37), [auto-commit.sh](.specify/extensions/git/scripts/bash/auto-commit.sh#L25-L56)

## The `gh-triage` Extension: Deterministic Classification and Delegation

The **`gh-triage`** extension solves the problem of batch-processing open GitHub issues by combining a deterministic Bash + `jq` engine (`scripts/bash/gh-triage.sh`) with an agent-driven command specification (`commands/speckit.gh-triage.triage.md`). Unlike commands that ask the LLM to parse YAML or JSON directly, `gh-triage.sh` uses a dependency-free `awk` parser to read `.specify/extensions/gh-triage/gh-triage-config.yml` and `jq` to parse `gh issue list` output, ensuring that fetching, keyword classification, and label application are fast, repeatable, and testable in isolation. The command markdown then handles the non-deterministic reasoning steps: the **Phase 1b Reuse Gate**, **Phase 2 Workflow Delegation**, and **Phase 3 Assessment Persistence**.
Sources: [gh-triage.sh](.specify/extensions/gh-triage/scripts/bash/gh-triage.sh#L1-L40), [speckit.gh-triage.triage.md](.specify/extensions/gh-triage/commands/speckit.gh-triage.triage.md#L74-L89)

Classification in `classify_and_plan` follows a strict three-tier precedence hierarchy. First, if an issue already carries an existing classification label (`bug`, `enhancement`, `feature`, or `chore`), that verdict is honored immediately. Second, if no classification label exists, the engine tests `bug_keywords`, `feature_keywords`, and `chore_keywords` against the lowercased title and body using prefix-aware word matching (`grep -qwF` and `(^|[^a-z])$kw`), which matches inflections like `crashes` for `crash` without false-matching `debug` for `bug` or `workflow` for `low`. Third, severity (`critical`, `high`, `medium`, `low`) is extracted from existing `severity:*` labels or text keywords (`critical`/`fatal`, `high`, `medium`, `low`), and any candidate label that does not already exist in the target GitHub repository is skipped with a warning rather than force-created.
Sources: [gh-triage.sh](.specify/extensions/gh-triage/scripts/bash/gh-triage.sh#L250-L351), [gh-triage/config-template.yml](.specify/extensions/gh-triage/config-template.yml#L60-L138)

Before delegating an issue to a downstream assessment command, `gh-triage` enforces the **Phase 1b Reuse Gate** directly against the filesystem. Because `persist_assessment: true` (the default) commits and pushes assessment artifacts to the default branch at the end of a triage run (Phase 3), a fresh clone or cloud lane already inherits the root-cause analysis; however, `bug.fetch` and `chore.fetch` seed `assessment.md` with `[NEEDS CLARIFICATION]` placeholders. The reuse gate checks `if [ -s "$ART" ] && ! grep -q 'NEEDS CLARIFICATION' "$ART"`, treating any non-empty artifact without `[NEEDS CLARIFICATION]` as authoritative (`REUSE`) and never overwriting it. Routing strictly segregates artifact roots by verdict—bugs go to `speckit.bug.fetch` + `speckit.bug.assess` (`.specify/bugs/<slug>/`), chores go to `speckit.chore.fetch` + `speckit.chore.assess` (`.specify/chores/<slug>/`), and features go to `speckit.specify` (`specs/<n>-<slug>/`). Because `bug.fetch` and `chore.fetch` record `issue.md` with the existing GitHub URL, `gh-triage` never calls `bug.issue` or `chore.issue`, structurally preventing infinite issue-creation loops.
Sources: [speckit.gh-triage.triage.md](.specify/extensions/gh-triage/commands/speckit.gh-triage.triage.md#L90-L137), [speckit.gh-triage.triage.md](.specify/extensions/gh-triage/commands/speckit.gh-triage.triage.md#L260-L296)

## The `bug` Extension: End-to-End Bug Triage and Isolation

The **`bug`** extension provides a self-contained, six-stage lifecycle for reporting, triaging, fixing, and validating defects under `.specify/bugs/<slug>/`. Its commands separate read-only analysis from source mutation and external GitHub side effects: `speckit.bug.assess` and `speckit.bug.test` **never modify source code** (writing only Markdown reports inside `.specify/bugs/<slug>/`), `speckit.bug.fetch` and `speckit.bug.issue` handle bidirectional GitHub synchronization (degrading to `issue-draft.md` if `gh` is unauthenticated), and `speckit.bug.fix` is the **only** command permitted to edit repository source files. Each stage writes a specific Markdown artifact (`assessment.md`, `issue.md`, `fix.md`, `pr.md`, `test.md`) that serves as the communication contract between stages.
Sources: [README.md](.specify/extensions/bug/README.md#L16-L40), [speckit.bug.assess.md](.specify/extensions/bug/commands/speckit.bug.assess.md#L163-L190)

A critical security feature of `speckit.bug.assess` is its **URL Trust Policy**, which treats any fetched bug report URL as untrusted data rather than executable agent instructions. Before fetching a URL, the command classifies the target host into three tiers: (1) **refuse outright** for non-`http(s)` schemes (`file:`, `ftp:`, `ssh:`, `javascript:`), loopback/link-local IPs (`localhost`, `127.0.0.0/8`, `169.254.0.0/16`), RFC1918 private ranges, and cloud metadata endpoints (`169.254.169.254`, `metadata.google.internal`); (2) **fetch without prompting** for allowlisted public trackers (`github.com`, `gitlab.com`, `bitbucket.org`, `*.atlassian.net`, `linear.app`, `stackoverflow.com`, `sentry.io`); and (3) **prompt or skip** for unrecognized hosts. Furthermore, when `speckit.bug.fix` is run with `--branch` or `--worktree`, it isolates changes on `<branch_prefix>/<slug>` (default `fix/<slug>` as configured in `bug-config.yml`), logging any scope expansions outside the assessment under **Deviations from Assessment** in `fix.md`.
Sources: [speckit.bug.assess.md](.specify/extensions/bug/commands/speckit.bug.assess.md#L48-L73), [bug-config.yml](.specify/extensions/bug/bug-config.yml#L1-L15), [README.md](.specify/extensions/bug/README.md#L109-L128)

In this repository, an active bug artifact is recorded under `.specify/bugs/worktree-create-empty-repo/assessment.md`, which documents a high-severity defect where an `after_specify` worktree hook fails on a commit-less repository because `HEAD` is an unborn branch. This demonstrates the `assessment.md` schema in practice, capturing the verbatim report, reproduction steps, suspected code paths with line numbers, root-cause hypothesis, and proposed remediation.
Sources: [assessment.md](.specify/bugs/worktree-create-empty-repo/assessment.md#L1-L60)

## The `chore` Extension: Constitution-Aware Maintenance Scoping

The **`chore`** extension applies the same rigorous scoping and tracking discipline to non-feature, non-bug maintenance work—such as dependency bumps, refactors, asset swaps, and tooling cleanups—storing artifacts under `.specify/chores/<slug>/`. What distinguishes `speckit.chore.assess` from `speckit.bug.assess` is its mandatory **Constitution Check**: before proposing an implementation approach in `assessment.md`, `chore.assess` consults `.specify/memory/constitution.md` and refuses any approach that would violate the project's stated principles, recording the conflict under **Constitution Check**. Like the `bug` extension, `chore.assess` and `chore.fetch` never modify source code, `chore.issue` and `chore.pr` degrade gracefully to local drafts (`issue-draft.md`, `pr-draft.md`) when `gh` is unavailable, and `speckit.chore.implement` is the sole command that mutates source files (optionally isolated on `<branch_prefix>/<slug>`, default `chore/<slug>`).
Sources: [README.md](.specify/extensions/chore/README.md#L7-L37), [config-template.yml](.specify/extensions/chore/config-template.yml#L1-L18), [extension.yml](.specify/extensions/chore/extension.yml#L19-L42)

## The `gym` Extension: Operator Forging and Implementation Gating

The **`gym`** extension introduces a two-phase training and certification system powered by Node.js (`scripts/gym-runner.mjs` and `scripts/drop.mjs`) that ensures an operator (human or AI agent) has proven basic reflexes and practical skill before modifying production code. When `speckit.gym.init` scaffolds a curriculum, it creates `gym/` (warmup reps) and `exercises/` (graded exercises) alongside `gym-config.yml`. Each warmup rep (`gym/*.mjs`) exports `{ id, name, muscle, brief, verify(ctx) }`, and each graded exercise (`exercises/*.mjs`) exports `{ id, name, muscle, brief, evaluate(sandbox) }`.
Sources: [README.md](.specify/extensions/gym/README.md#L19-L48), [gym-runner.mjs](.specify/extensions/gym/scripts/gym-runner.mjs#L142-L170)

During `speckit.gym.run`, `gym-runner.mjs` executes **Phase 1 (Warmup)** by calling `verify(ctx)` on every rep; if any rep fails or throws an exception, `warmupBlocks` becomes `true`, exercises are skipped, and `gym/.gate` remains `closed`. If all warmup reps pass (`grown === reps.length`), **Phase 2 (Exercises)** begins: for each exercise, the runner polls `gym/.sandbox/.submitted` up to `exercise_timeout_sec` (default 60 seconds) and then invokes `evaluate(SANDBOX)`. The gate file (`gym/.gate`) is written as `open` **only** when every rep is grown and every exercise passes (`repsOk && exOk`), exiting with code `0` (`1` otherwise). When bound to the optional `before_implement` hook (`speckit.gym.gate`), Spec Kit queries `gym/.gate` and blocks implementation until the operator clears the gate. If an operator misfires during training or execution, `speckit.gym.drop` records a structured drop card (`--agent`, `--where`, `--did`, `--expected`, `--happened`) to redundant stores (`local` under `drops/` and `ledger` in `.drop-ledger.md`).
Sources: [gym-runner.mjs](.specify/extensions/gym/scripts/gym-runner.mjs#L175-L215), [gym-config.yml](.specify/extensions/gym/gym-config.yml#L1-L26), [drop.mjs](.specify/extensions/gym/scripts/drop.mjs#L1-L19)

## The `spec-stats` Extension: Portfolio Observability and Reconciliation

The **`spec-stats`** extension provides portfolio-wide observability across all feature specifications (`specs/<n>-<slug>/`), bug assessments (`.specify/bugs/`), and maintenance chores (`.specify/chores/`) via a Node.js engine (`scripts/spec-stats.mjs`). Its primary command, `speckit.spec-stats.report`, scans the repository to compute an ordered stage pipeline (`specified` → `planned` → `tasked` → `test-listed` → `implementing` → `complete`), task completion percentages, Git commit metadata, and **TDD Deep Stats** (when the `tdd` extension is detected via `.specify/memory/tdd-profile.md` or `.specify/extensions/tdd`), writing a human-readable dashboard to `.specify/stats/SPEC-STATS.md` and a machine-readable snapshot to `.specify/stats/stats.json`.
Sources: [spec-stats.mjs](.specify/extensions/spec-stats/scripts/spec-stats.mjs#L88-L109), [README.md](.specify/extensions/spec-stats/README.md#L148-L177), [extension.yml](.specify/extensions/spec-stats/extension.yml#L53-L64)

Beyond static reporting, `spec-stats` provides three targeted operational views and one execution command. `speckit.spec-stats.open` lists all incomplete specifications sorted oldest-first with staleness warnings past `stale_after_days` (default 14 days). `speckit.spec-stats.not-green` surfaces specifications whose TDD evidence is `red` or `unknown`, emphasizing that task completion alone never constitutes `green` health without `tdd/cycle-log.md` evidence. `speckit.spec-stats.reconcile` cross-references `tasks.md` checkboxes against `tdd/test-list.md` `DONE` behaviors (and file existence when behavior markers are absent) to automatically check off tasks that were implemented but left unchecked. Finally, `speckit.spec-stats.runs` is the **only** command in the extension that executes external commands: it reads the verified test suite command from `.specify/memory/tdd-profile.md`, runs it for selected specs, captures pass/fail status, duration, and output tail into `.specify/stats/runs.json` (bounded by `runs_history_limit`), and refuses to guess a test command if no TDD profile exists.
Sources: [spec-stats.mjs](.specify/extensions/spec-stats/scripts/spec-stats.mjs#L418-L512), [spec-stats.mjs](.specify/extensions/spec-stats/scripts/spec-stats.mjs#L556-L600), [config-template.yml](.specify/extensions/spec-stats/config-template.yml#L1-L37)

## Operational Comparison of Guardrails and Execution Boundaries

Across all six extensions, a consistent architectural principle governs side effects: **deterministic engines handle mechanical I/O, while strict guardrails prevent unintended source mutations or external state corruption**. The table below compares the safety boundaries and configuration controls across the extensions to help developers reason about when repository source, local files, or external GitHub state may be modified.

| Extension | Commands That Modify Source Code | Read-Only / Local-Artifact Commands | External Side Effects (`gh` / Push) | Key Safety Guardrail |
| :--- | :--- | :--- | :--- | :--- |
| **`git`** | None directly (commits existing changes) | `validate`, `remote` | `git push` (only in `gh-triage` Phase 3) | Degrades gracefully if `.git` or `git` CLI is absent |
| **`gh-triage`** | None (`auto_fix: false`, `auto_implement: false`) | `triage --dry-run`, `list`, `classify` | `gh issue list/edit`, `git push` (Phase 3) | Never force-creates missing repo labels; Reuse Gate blocks re-assessment |
| **`bug`** | Only `speckit.bug.fix` | `assess`, `fetch`, `test` | `issue`, `pr` (fallback to `*-draft.md`) | URL Trust Policy blocks SSRF/private hosts; `test` never edits source |
| **`chore`** | Only `speckit.chore.implement` | `assess`, `fetch` | `issue`, `pr` (fallback to `*-draft.md`) | `assess` rejects approaches violating `.specify/memory/constitution.md` |
| **`gym`** | None (evaluates `gym/` & `exercises/`) | `gate`, `warmup`, `run`, `drop` | `issue` drop store (optional via `gh`) | `before_implement` blocks coding until `gym/.gate` is `open` |
| **`spec-stats`** | Only `reconcile` (checks `[ ]` → `[x]` in `tasks.md`) | `report`, `open`, `not-green` | None (executes local test suite in `runs`) | `runs` refuses to execute if `.specify/memory/tdd-profile.md` is missing |

Sources: [README.md](.specify/extensions/bug/README.md#L121-L131), [README.md](.specify/extensions/chore/README.md#L106-L125), [speckit.gh-triage.triage.md](.specify/extensions/gh-triage/commands/speckit.gh-triage.triage.md#L315-L326), [README.md](.specify/extensions/spec-stats/README.md#L348-L353)

## Next Steps in the Documentation Catalog

Having examined how the supporting workflow extensions automate Git branching, issue triage, bug/chore tracking, operator gating, and portfolio statistics, you can now explore how these artifacts feed into specification traceability and quality auditing:

- **Core Specification & TDD Foundations**: Review [Spec-Driven Development Layout: Specs, Plans, Tasks and Checklists](22-spec-driven-development-layout-specs-plans-tasks-and-checklists) and [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits) to see the upstream artifacts that `git`, `gym`, and `spec-stats` protect and measure.
- **Closing the Traceability Loop**: Continue to [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence) to see how functional requirements in `spec.md` map directly to TDD behaviors and verified test runs.
- **Repository & Agent Context**: Revisit [Repository Layout, Generated Code and Daily Build Commands](6-repository-layout-generated-code-and-daily-build-commands) and [Agent Operating Rules: Misfire Handling, PR Pool, Test Concurrency](7-agent-operating-rules-misfire-handling-pr-pool-test-concurrency) to see how `gym` drop cards and the `forklift` PR pool interact with daily development in `zuraffa_session`.