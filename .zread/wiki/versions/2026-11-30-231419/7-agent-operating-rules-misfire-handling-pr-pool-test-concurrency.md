This page documents the **operating contract** every agent (and human) working inside this repository must follow — the hard, non-negotiable rules that govern how a misfire is reported, how a pull request reaches merge, how dependencies are declared, where work is cloned, and how test concurrency is capped. These rules are not conventions you may bend for convenience; they are the top-of-file directives in `AGENTS.md`, and they take precedence over every other workflow in the repo. The material here is deliberately narrow: it explains the *rules themselves* and the surfaces that enforce them, while the mechanics of the bug pipeline, TDD loop, and publishing live on their own pages.

## The Rule Stack and Its Precedence

Before any rule in `AGENTS.md` is applied, the agent must load the **fleet-level** rules file at `~/.agents/AGENTS.md` — the single source of truth synced from `arrrrny/skills` three times a day. That file owns the fleet-wide HARD RULES (skills-sync, English-only responses, GitHub account spelling, machine bootstrap). The repository file only *adds* to it, and where the two disagree the fleet file wins **unless the repo file is more restrictive**. This is a strict layering: fleet baseline first, then repo-specific tightening on top.

```mermaid
flowchart TD
    A["~/.agents/AGENTS.md<br/>(fleet baseline, synced 3x/day)"] --> B{"Conflict?"}
    B -->|"fleet wins"| A
    B -->|"repo is MORE restrictive"| C["AGENTS.md (this repo)"]
    C --> D["Misfire Rule (HARD, top priority)"]
    C --> E["Forklift PR Pool"]
    C --> F["Dependency / locked status"]
    C --> G["/tmp clone rule"]
    C --> H["Test concurrency cap = 2"]
    D -->|"takes precedence over all"| E
```

The single most important ordering fact is that the **ZURAFFA Misfire Rule is hardcoded as the top rule** and "takes precedence over all other rules." Everything else in the file is subordinate to it, and the fleet file is subordinate to nothing except its own role as the baseline.

Sources: [AGENTS.md](AGENTS.md#L1-L37)

## Misfire Handling: Stop, Report, Work Around, Annotate

A **misfire** is any test failure, compilation error, runtime crash, or unexpected output. The rule fires on the *first* misfire and is identical in shape whether the fault is in `zuraffa` or in this repo itself — only the report destination differs. The four steps are fixed: **stop immediately**, **report with full detail**, **continue with a workaround so the task still passes**, and **leave a code comment** explaining the workaround and linking the report. The rule is explicit that you must never skip a misfire or rationalize it away.

| Step | Zuraffa-related misfire | Repo-related misfire |
|------|-------------------------|----------------------|
| 1. Stop | Halt on the first misfire | Halt on the first misfire |
| 2. Report | File to `arrrrny/zuraffa` with command, expected vs actual, root cause | File to this repo's GitHub with full details |
| 3. Work around | Skip the test, use an alternative, or mock the component | Same workaround discipline |
| 4. Annotate | Comment in code linking the zuraffa issue | Comment in code explaining the workaround |

```mermaid
flowchart LR
    M["Misfire detected<br/>(test / compile / runtime / output)"] --> S["STOP immediately"]
    S --> R{"zuraffa or repo?"}
    R -->|"zuraffa"| RZ["Report to arrrrny/zuraffa<br/>cmd + expected/actual + root cause"]
    R -->|"repo"| RR["Report to this repo's GitHub"]
    RZ --> W["Continue with a workaround"]
    RR --> W
    W --> C["Add code comment<br/>+ link to the issue"]
```

The **GYM extension provides the recording surface** for a misfire through *drop cards*. A drop card captures `--agent`, `--where`, `--did`, `--expected`, and `--happened`, and persists to redundant stores (by default `<project>/drops/` plus an append-only `.drop-ledger.md`). The framing is deliberate: "a mis-fire is not a mistake to punish — it is a discovery to keep," and missing fields are flagged rather than silently dropped. This is the local, structured counterpart to the GitHub report the hard rule demands.

Sources: [AGENTS.md](AGENTS.md#L19-L37), [speckit.gym.drop.md](.specify/extensions/gym/commands/speckit.gym.drop.md#L1-L32), [README.md](.specify/extensions/gym/README.md#L68-L76)

For a misfire that is a genuine, reproducible bug, the **bug extension** turns the report into a tracked pipeline: `assess` writes a local `assessment.md`, `issue` files the GitHub issue, `fix` applies the remediation (optionally isolated on a `fix/<slug>` branch or worktree), `pr` opens the pull request, and `test` validates. The assessment phase is strictly read-only and treats any fetched URL as untrusted data — a guardrail that keeps the "report" step honest. The full command-by-command mechanics are covered in [Supporting Workflow Extensions: Bug, Chore, Triage, Git, GYM and Spec Stats](24-supporting-workflow-extensions-bug-chore-triage-git-gym-and-spec-stats).

Sources: [README.md](.specify/extensions/bug/README.md#L1-L40), [speckit.bug.assess.md](.specify/extensions/bug/commands/speckit.bug.assess.md#L39-L72)

## The Forklift Pool Owns the PR — Never Merge by Hand

Every pull request is reviewed by the **forklift pool** (`arrrrny/forklift`), a local PR-review pipeline that mints exactly three tasks in a fixed order. That three-task chain is the *only* sanctioned path from "PR opened" to "PR merged," and the agent's job is to **wait for the pool and read the pool for state** — never to merge or close a PR itself.

```mermaid
flowchart LR
    O["PR opened"] --> T1["1. PR review &lt;repo&gt;#&lt;n&gt;<br/>posts actionable findings"]
    T1 --> T2["2. Apply review fixes &lt;repo&gt;#&lt;n&gt;<br/>one fixes round on the branch"]
    T2 --> T3["3. Merge PR &lt;repo&gt;#&lt;n&gt;<br/>refuses while findings open"]
    T3 --> D(["status = done → PR merged"])
    T1 -.->|"hand merge here"| X["fixes task killed by closed-PR guard<br/>findings dropped, nobody owns them"]
```

The rationale is mechanical, not stylistic. A hand merge lands the code while findings are still open; the pool's fixes task is then killed by its closed-PR guard (the dispatcher logs `…#<n> is closed — cancelled, no agent started`), and every finding the review posted is dropped with no owner. "That is not a review, it is a race the pipeline cannot win." The three task rows are the source of truth — **the PR page is not**.

The agent reads state by polling the pool's board over loopback IPv4 (never `localhost`):

```bash
curl -s http://127.0.0.1:8888/tasks \
  | jq -r '.[] | select(.title | test("PR review|Apply review fixes|Merge PR")) \
          | [.title, .status, .id] | @tsv'
```

| `status` value | Meaning for the agent |
|----------------|-----------------------|
| `queued` / `running` | The stage is pending or in progress — keep waiting |
| `done` | This stage finished; the PR is done only when the **Merge PR** row reads `done` |
| `failed` / `cancelled` | The PR was **not** reviewed-and-fixed — read the row's `errorMessage`, fix the cause, and let the pipeline requeue it |
| `needsInput` / `paused` | The stage is blocked on input or held — resolve the cause, do not force it |

A `failed` or `cancelled` fixes row is recoverable: relabelling a failed task requeues it in the same call via `POST /tasks/<id>/label`. The agent's correct posture throughout is patience — "an agent can simply wait for the whole process," polling the board until the `Merge PR` row is terminal.

Sources: [AGENTS.md](AGENTS.md#L39-L81)

## Waiting Is a Status: `locked`. Declare Dependencies, Fix Once

Some work cannot start until other work lands, and the pool models that wait as a **status**, not a retry loop. A task whose declared dependencies have not departed their last stops sits in **`locked`** — born locked if the hold exists at mint, otherwise locked by the pool's 30-second dependency sweep, which stores the reason (`dependency lock: …`) on the row. The lock is structural: the claim CAS wins `queued` rows only, so no agent decision, force-start marker, or settings row can put a locked row on a lane. Only two things release it — the sweep's release one cycle after the dependency departs, or the operator's `POST /tasks/<id>/dependencies` with an empty list.

The practical consequence is that you **declare the dependency at issue time** rather than busy-waiting. A single body line makes the minted task born locked, closing the window where an agent could claim work whose prerequisite is missing:

```text
Depends on: owner/repo#123
```

This composes with the ecosystem's ownership principle: **fix a defect once, at the package level that owns the behaviour**, not by patching around it in each consumer. When a change spans repos, the `Depends on:` line is exactly the orchestration that keeps the consumer's task `locked` until the package's PR merges. A fix that only lands in one app is, by rule, an incomplete fix.

Sources: [AGENTS.md](AGENTS.md#L83-L133)

## Work in a `/tmp` Clone — Never in `~/Developer`

Every piece of work on a PR or issue happens in its own clone under `/tmp`, and that clone dies with the task: `git clone https://github.com/<owner>/<repo>.git /tmp/<repo>-<pr-or-issue>`. Cloning into `~/Developer` is forbidden because a leftover clone there is indistinguishable from the primary checkout, and cloning into the forklift checkout is how a stray repository ends up nested inside the repo root. The pool's own lanes already mint clones this way (`/tmp/fix-pr-<n>`, `/tmp/review-pr-<n>`, `/tmp/issue-<n>`) and remove them when the task settles — the agent simply mirrors that discipline.

Sources: [AGENTS.md](AGENTS.md#L135-L151)

## Test Concurrency: The Fleet Guard Caps It at 2

Test concurrency is capped at **2** across the fleet. The guard exists because a single un-capped `flutter test` fan once starved the shared host's services (load 260; recorded as `arrrrny/forklift#176`). The critical mechanical detail is that **`flutter test` has no config-file knob** — it ignores `dart_test.yaml` entirely (its only test-config file is `flutter_test_config.dart`, an execution hook), so the command-line flag is the *only* lever and must be passed **every time**.

| Runner | Command | Notes |
|--------|---------|-------|
| Flutter | `flutter test --concurrency=2` | No config knob exists; the flag is mandatory |
| Dart | `dart test -j 2` | A repo `dart_test.yaml` with `concurrency: 2` defaults it, but pass the flag anyway when overriding |
| Any host also running the forklift pool | — | Never raise the number above 2 |

This repository declares `test: ^1.33.0` as its only test runner dependency and ships **no** `dart_test.yaml` and **no** `flutter_test_config.dart` at its root, which means the concurrency cap must be supplied explicitly on the command line rather than inherited from a config file. The suite it guards is six files totalling roughly nine hundred lines — small enough that the cap costs little wall-clock time while protecting the shared host. The behaviours each of those files locks down are mapped in [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down), and CI is expected to carry the same flags in `.github/workflows`.

Sources: [AGENTS.md](AGENTS.md#L153-L173), [pubspec.yaml](pubspec.yaml#L15-L24)

## Rule Ownership, Hooks, and Where to Go Next

Two structural facts tie the operating rules to the repo's automation. First, the **hooks** in `.specify/extensions.yml` place the GYM gate and the TDD loop around implementation: an optional `before_implement` hook bound to `speckit.gym.gate` can block implementation until the operator clears the gate, and a mandatory `speckit.tdd.run` hook drives behavioural tasks through red-green-refactor before `/speckit.implement` writes anything. Second, the **precedence** is fixed: the misfire rule outranks everything, the fleet file outranks the repo file except where the repo is stricter, and the forklift pool is the sole authority over PR merge state.

| Rule | Enforcing surface | Can an agent override it? |
|------|-------------------|---------------------------|
| Misfire handling | `AGENTS.md` top rule + GYM drop cards + bug extension | No — hardcoded top priority |
| PR pool ownership | Forklift board at `127.0.0.1:8888/tasks` | No — hand merge is forbidden |
| Dependency `locked` | Pool dependency sweep + `Depends on:` line | No — structural CAS on `queued` only |
| `/tmp` clone | Agent discipline + pool lane conventions | No |
| Test concurrency = 2 | Command-line flag (no config knob) | No — never raise on a shared host |

To go deeper, the publishing-time obligations that pair with these rules (the lockfile dance and the mandatory upgrade chore issue) are covered in [Publishing to pub.dev and the Fleet Mono-Version Policy](8-publishing-to-pub-dev-and-the-fleet-mono-version-policy). The repository's overall structure and daily build commands live in [Repository Layout, Generated Code and Daily Build Commands](6-repository-layout-generated-code-and-daily-build-commands), and the red-green-refactor discipline that the TDD hook enforces is detailed in [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits).