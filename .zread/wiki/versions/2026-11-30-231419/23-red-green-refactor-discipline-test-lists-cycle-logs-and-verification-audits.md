Spec-driven development produces a specification and then hands it to an agent that writes code and tests in the same breath. That is where the guarantee leaks: tests authored beside the code they check tend to pass while proving very little, and a green suite reads as done. This page documents the countermeasure installed in this repository — the `tdd` spec-kit extension, its two evidence artifacts, the double loop it drives, and the audit that grades the result — and then audits this repository's own compliance against that standard, because the discipline is only worth documenting if it is actually being kept. The scope is the loop mechanics and its evidence trail; the mapping of individual test files to behaviors belongs to [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down), the artifact layout to [Spec-Driven Development Layout: Specs, Plans, Tasks and Checklists](22-spec-driven-development-layout-specs-plans-tasks-and-checklists), and requirement-to-test linkage to [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence).

Sources: [README.md](.specify/extensions/tdd/README.md#L1-L22), [extension.yml](.specify/extensions/tdd/extension.yml#L1-L18)

## The Two-Artifact Contract

The whole discipline rests on a separation that is easy to collapse and expensive to lose. The **test list** is the plan: every behavior the feature must exhibit, each traced to the acceptance criterion or functional requirement it serves. The **cycle log** is the evidence: what actually failed, what made it pass, what the refactor changed, cycle by cycle. They are separate files on purpose — the list is rewritten as understanding evolves, the log is append-only and is the thing the audit reads. The template states the failure modes with unusual economy: a list without a log is a wish, and a log without a list is a diary.

Two ideas carry the loop. First, **the test list is the plan** — TDD does not begin by writing a test, it begins by enumerating behaviors, so discovery is absorbed as new list lines rather than mutating into scope creep. Second, **a test only counts if it can fail** — a test written after its implementation, or one that passes the moment it is written, proves nothing, so the loop records the failure before the fix and the audit re-checks that record against git history rather than trusting the log.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L1-L10), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L8-L17)

The artifacts live inside the resolved feature directory, and the audit report is a third file written by a different command than the one that produced the other two. The data flow below is the contract; every arrow is a command boundary, not a phase an agent may improvise through.

```mermaid
flowchart LR
    SPEC["spec.md<br/>FR / SC / US"] --> PLAN["`/speckit.tdd.plan`"]
    PLAN --> TL["tdd/test-list.md<br/>the plan"]
    PLAN --> TASKS["tasks.md<br/>test task before impl task"]
    TL --> RUN["`/speckit.tdd.run`"]
    RUN --> CL["tdd/cycle-log.md<br/>append-only evidence"]
    RUN --> SRC["test/ + lib/<br/>one commit per cycle"]
    CL --> VER["`/speckit.tdd.verify`"]
    SRC --> VER
    TL --> VER
    VER --> VR["tdd/verification.md<br/>verdict, fails closed"]
    VR -->|surviving mutant| TASKS
```

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L12-L25), [README.md](.specify/extensions/tdd/README.md#L45-L59)

## Double Loop: Outer Acceptance, Inner Units

The loop is explicitly two nested loops, and the nesting is what keeps unit work honest. The **outer loop** is measured in hours and is derived one-for-one from the acceptance criteria in `spec.md`: one user-visible behavior per criterion, exercised through the real entry point, staying red until the feature works end to end. The **inner loop** is measured in minutes and is derived from the components in `plan.md`: one unit behavior per line, red → green → refactor. The playbook's rule for interpreting a conflict is unambiguous — passing units beneath a red acceptance test means the units are wrong, not the acceptance test. Every feature starts outside-in: the acceptance test is written first and its red is an expected state, recorded as the outer-loop state rather than treated as a loop failure.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L19-L47)

```mermaid
flowchart TD
    A["pick next acceptance behavior"] --> B["write acceptance test → RED<br/>(expected, recorded)"]
    B --> C["pick next unit behavior"]
    C --> D["write ONE unit test"]
    D --> E{"red for the right reason?"}
    E -->|no: broken test / already green| D
    E -->|yes, evidence recorded| F["smallest change → GREEN"]
    F --> G["full suite green?"]
    G -->|no| F
    G -->|yes| H["refactor while green<br/>re-run suite per step"]
    H --> I["commit: test + impl, nothing else"]
    I -->|units done| J["acceptance test → GREEN"]
    I -->|more units| C
    J --> K["refactor across units → commit"]
    K --> L["mark behavior DONE in test-list"]
```

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L94-L126), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L128-L175)

Granularity is a first-class constraint, not advice. A cycle should complete in minutes; a red that has been red longer than that means the step was too big, and the prescribed response is to revert to the last green, split the behavior into two list items, and take the smaller one. The signals are concrete: more than one new production file needed to go green, more than a few lines of test setup, or an implementation branch the test does not exercise. The inverse signal — a test asserting a getter returns what the constructor was handed, with no rule in between — means the step was too small.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L177-L191)

## Anatomy of the Test List

The list opens with YAML frontmatter that functions as the feature's TDD status record: the feature and its directory, the loop direction (`outside-in` by default, `inside-out` for work with no user-visible surface such as a pure library or internal algorithm), the path to the stack profile, the count of spec criteria, the short SHA the list was derived from (`planned_at`), and `suite_baseline` — whether the suite was green when the list was written. A red baseline does not block planning, but the loop must not start on top of one, and the audit needs to know which reds predate the feature.

Behavior ids are stable and never reused or renumbered, because the cycle log and `tasks.md` both reference them: `A1, A2, …` for outer-loop acceptance behaviors, `U1, U2, …` for inner-loop unit behaviors, with mid-loop discoveries appended at the end of their series and gaps left intact when something is dropped. Each behavior carries exactly one state, and the states are the vocabulary the audit reports in.

| State | Meaning |
| --- | --- |
| `PENDING` | On the list, no test written yet |
| `RED` | Test written, failing for the right reason, evidence recorded in the cycle log |
| `GREEN` | Test passing, full suite passing, refactor step not finished |
| `DONE` | Passing, suite green, refactor completed or explicitly judged unnecessary |
| `BASELINE` | Characterization test capturing existing behavior, green against untouched code |
| `BLOCKED` | Cannot proceed, with a one-line reason next to the state |
| `DROPPED` | Removed from scope, with a one-line reason; kept in the table as the record |

`RED` is a working state, not a resting one: a list left holding a `RED` behavior at the end of a session is reported as an unfinished cycle. A `kind` column records the test shape — `example` by default, plus `property`, `contract`, `approval`, `characterization` — and anything other than `example` requires the matching tool to exist in the stack profile.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L42-L96)

The list's quality bar is checked mechanically before the list is considered finished, and the checks are the ones an auditor will apply later: every acceptance criterion has at least one `A` behavior; every `traces` value resolves to a real criterion, requirement, or recorded invariant id; each line is one behavior phrased as an observable result rather than a call to make; boundaries appear on both sides of every threshold; error paths name the specific expected failure rather than "handles errors"; and anything a reader would expect but not find is named in "Out of scope" with a reason. The duplicate rule is subtle and worth stating precisely: two lines that a single bug would fail together are one behavior and must be merged, but an `A` behavior and the `U` behaviors beneath it are **not** duplicates, because the outer loop is exactly what fails when the units are individually right and collectively wrong.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L226-L249)

## Anatomy of the Cycle Log

The cycle log is append-only, newest last, and a past entry is never edited — a correction is a new entry that says what it corrects. Each entry records the four facts the audit cannot reconstruct afterwards: the command that produced the red, the failure output, what made it green, and what the refactor changed. The baseline entry is cycle 0 and captures the suite state and commit before any change. A "Notes and deviations" section carries what does not fit a cycle: reverted cycles and why, pre-existing reds that the feature did not cause, and any behavior marked test-after with the reason.

Sources: [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L161-L224)

## What Counts as a Valid Red

The red phase is where the discipline is most often faked, so the playbook enumerates both the valid forms and the invalid ones with a required response for each. A valid red fails **because the behavior is missing**: an assertion failure showing expected and actual, a deliberate not-implemented signal from a stub, or — only where the language requires the symbol to exist before the test can run — an unresolved-symbol error, in which case the minimal declaration is added, the test re-run, and the resulting assertion failure recorded as the evidence.

| Symptom | Meaning | Required response |
| --- | --- | --- |
| Test-file syntax error, wrong import, bad fixture setup | The test is broken, not the code | Fix the test, re-run for a real red |
| Test passes on first run | Behavior already exists, or the test asserts nothing | Deliberate-mutant check; if it exists, mark covered and move on |
| Suite cannot start (missing dep, broken config) | The stack profile is wrong or stale | Fix the profile first; a loop cannot run without a runner |
| Error from an unrelated failing test | Pre-existing breakage | Record the baseline, report it, do not attribute it to this cycle |

When a test passes on first run and the behavior is supposed to be new, the **deliberate mutant** check applies: break the implementation in the smallest way that should violate the behavior — invert a condition, return a constant, drop a call — confirm the test now fails, then restore the code exactly. A test that still passes with the mutant in place is worthless and must be rewritten. Green is then defined as the new test passing **and** nothing else breaking, achieved by the smallest sufficient transformation in a fixed preference order: obvious implementation, fake it, triangulate; constant before variable, variable before conditional, conditional before loop, loop before recursion.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L94-L152)

Refactoring happens only on green and only as behavior-preserving change. The litmus test is stated as a rule: if a refactor needs a test changed to stay green, it is not a refactor but a behavior change, and it needs its own list item and its own red. Structural and behavioral commits are kept separate so a reviewer can read one for shape and the other for correctness, and refactoring the tests themselves counts as real work — duplicated setup and unclear names in the suite are debt in the safety net. Commit cadence is one commit per completed cycle at green, containing the test and its implementation and nothing else; never commit on red, never commit with the suite unrun, and whether the loop commits at all is the user's call, checked against the repository's existing convention.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L154-L175), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L297-L309)

## The Verification Audit

`/speckit.tdd.verify` grades the feature from cold context against a fixed rubric, and its premise is that a green suite is not evidence. The audit answers five questions in order, and a failure in an earlier question makes the later ones less meaningful, so the report names the stage that failed: did the tests come first, do they assert behavior, would they catch a bug, is every requirement covered, and are the tests worth keeping.

Three independent evidence sources are read, and agreement between them is what makes a verdict trustworthy — disagreement is itself a finding. The cycle log says what the loop claims happened; git history says what order test and source files actually changed; the files as they stand say what the tests assert today. Each source has a characteristic failure mode: the log is self-reported, squashed or amended commits lose ordering, and the current files cannot show what came first. When the log claims a red the history contradicts, history wins and the discrepancy is reported; when history is squashed and cannot show ordering, the audit says so rather than inferring compliance.

| Source | Answers | Can be wrong because |
| --- | --- | --- |
| `specs/<feature>/tdd/cycle-log.md` | What the loop claims happened, with red output | It is self-reported |
| Git history for the feature branch | What order test and source files actually changed | Squashed or amended commits lose the order |
| The test and source files as they stand | What the tests actually assert today | It cannot show what came first |

Per behavior, test-first evidence is classified into one of five classes, and the classification is what the verdict is computed from.

| Class | Criteria |
| --- | --- |
| `PROVEN` | Cycle log records the red command and its failure output, **and** git history shows the test file changing in the same commit as, or before, the source change |
| `LIKELY` | Cycle log records a red, but history cannot corroborate the order (squashed or amended commits) |
| `TEST_AFTER` | No red recorded, or history shows the source change landing in an earlier commit than its test |
| `NO_TEST` | The behavior has no test at all |
| `NOT_APPLICABLE` | Characterization baseline, green by definition against untouched code |

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L14-L56)

The smell catalogue is graded with fixed severity: `HIGH` means the test proves nothing or actively misleads, `MED` means it will decay, `LOW` is readability. The `HIGH` band is where generated tests fail — assertion-free bodies, tautological assertions against a configured double, re-implemented expectations that are wrong in the same way as the code, a doubled subject, over-mocked collaborators, vacuous truthiness checks, self-approving snapshots, conditional logic that makes some runs assert nothing, and empty or always-skipped tests. Two items are explicitly relative to the repository: `Foreign style` and `Bypassed test utility` are graded against the stack profile's conventions, exemplars per test kind, and recorded helpers, on the reasoning that a test in a foreign style is the next author's licence to invent a third way. The audit reports findings with `file:line` and does not rewrite tests — the report is the product, and fixing is a separate explicit step.

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L81-L123)

Test strength is measured, not assumed. With a mutation tool the run is scoped to the files the feature changed, the **surviving mutants** matter more than the score, and a survivor inside a behavior marked `DONE` is a `HIGH` finding because that test does not test what it claims. Equivalent mutants are judged rather than reported raw. Without a tool, deliberate mutants are applied to a sample of the highest-risk behaviors, the sample is disclosed so the report does not read as exhaustive, and no mutant is ever left in the tree. Traceability is then built mechanically in both directions: criteria with no test are untested requirements, tests that trace to nothing are either an undocumented requirement or a test of the framework, and a `traces` value pointing at a test that does not exist is a `HIGH` finding because the list is lying about coverage.

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L131-L187)

The verdict is per feature and **fails closed** — missing evidence is not a pass by default.

| Verdict | Conditions |
| --- | --- |
| `PASS` | Every behavior `PROVEN` or `LIKELY`; no `HIGH` smells; every acceptance criterion has an end-to-end test; mutation survivors triaged with none inside a `DONE` behavior |
| `PASS_WITH_GAPS` | No `HIGH` smells and no untested criteria, but evidence is weak: `LIKELY` instead of `PROVEN`, mutation unmeasured, or coverage unavailable |
| `FAIL` | Any `HIGH` smell, any `TEST_AFTER` or `NO_TEST` behavior, any weakened or skipped existing test, any criterion without a test, or any survivor inside a `DONE` behavior |
| `BLOCKED` | The audit could not run: no runner, suite red at baseline for unrelated reasons, or the feature has no test list |

Sources: [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L189-L199)

## Forbidden Shortcuts and Escape Hatches

Eight shortcuts are hard stops, and the audit looks for each one: implementation first with the test after; weakening a test to make it pass; deleting, skipping, commenting out or filtering a failing test; assertion-free tests; tautological tests; testing internals instead of behavior; changing the test to match the code when the specification decides otherwise; and broadening the run by lowering thresholds, narrowing mutation scope, or filtering the suite so reds hide. Any of these found in existing work is reported, not silently corrected. The escape hatches are the complement: the loop stops and reports when profile commands do not work, when the suite is red before the first cycle, when a criterion is ambiguous enough that two reasonable tests would contradict each other, when going green would require changing a test written in an earlier cycle, when the suite is too slow for per-cycle runs, or when the work needs unavailable credentials or services. Reporting a blocked loop with evidence is defined as a successful outcome.

Sources: [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L265-L295), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L311-L331)

## How the Loop Is Wired Into This Repository

The extension is installed and its hooks are live, which is what makes the discipline structural rather than advisory. `before_implement` runs `speckit.tdd.run` with `optional: false` — the one hook that blocks — on the explicit reasoning that an optional pre-hook merely prints its offer while `/speckit.implement` writes the whole feature in the same run, which is the exact failure the hook exists to prevent. `after_tasks` offers `speckit.tdd.plan`, `after_implement` offers `speckit.tdd.verify`, and `auto_execute_hooks` is on.

| Hook | Command | Optional | Effect |
| --- | --- | --- | --- |
| `after_tasks` | `speckit.tdd.plan` | yes | Derives `tdd/test-list.md`, makes test tasks mandatory and ordered |
| `before_implement` | `speckit.tdd.run` | **no** | Blocks until every listed behavior is driven to done |
| `after_implement` | `speckit.tdd.verify` | yes | Writes `tdd/verification.md`, appends remediation tasks on `FAIL` |

Sources: [extension.yml](.specify/extensions/tdd/extension.yml#L20-L54), [extensions.yml](.specify/extensions.yml#L8-L66)

Each command is a thin dispatcher over a deterministic engine. The commands detect whether the project is zuraffa-wired (`zfa --version` plus a `.zfa.json` marker) and, when it is, delegate rather than re-derive; the LLM's role narrows to interpreting exit codes, fixing genuine compile errors without touching assertions, implementing the minimal change at an honest red, and re-dispatching — never continuing by hand past a gate. Setup is the exception in that it must **prove** every command by running it, because a single-test command that exits successfully while running nothing turns every red into a false green.

| Exit | Meaning | Required action |
| --- | --- | --- |
| 0 | Plan written / gate passed | Read the artifact, report counts, sync `tasks.md` |
| 1 | Honest stop / mutation survived | Report the finding verbatim; remediate, do not paper over |
| 2 | Grammar or parse error in the spec | Report the offending line; suggest a spec fix |
| 3 | Template version drift | Report the fix line; suggest extension upgrade |

Sources: [speckit.tdd.plan.md](.specify/extensions/tdd/commands/speckit.tdd.plan.md#L17-L53), [speckit.tdd.run.md](.specify/extensions/tdd/commands/speckit.tdd.run.md#L20-L76), [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L18-L60), [speckit.tdd.setup.md](.specify/extensions/tdd/commands/speckit.tdd.setup.md#L27-L48)

The verify command owns a bounded remediation loop rather than an open-ended one: append one remediation task per finding, drive them through `/speckit.tdd.run` where they pick up as new behaviors, re-run the audit, and cap the whole thing at three passes with the verdict reported each time. A `preflight_red` gate refuses to audit a red suite at all, which is the correct behaviour — an audit of a failing suite measures the wrong thing.

Sources: [speckit.tdd.verify.md](.specify/extensions/tdd/commands/speckit.tdd.verify.md#L37-L67)

## Audit of This Repository's Actual State

Feature `001-portable-browser-sessions` has both evidence artifacts, and their shape is faithful to the template: frontmatter records `suite_baseline: green`, `planned_at: f8812aa`, and the runner commands; the outer loop carries six acceptance behaviors A1–A6, one per success criterion; the inner loop groups unit behaviors by owning component with `traces`, `kind`, and `state` columns; and the cycle log records a baseline with per-file test counts and an explicit statement that the loop was complete at baseline with no red history because this was a greenfield implementation with full coverage.

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L1-L34), [cycle-log.md](specs/001-portable-browser-sessions/tdd/cycle-log.md#L1-L26)

That said, a cold-context audit of this repository against the rubric surfaces real drift. The findings below are static-check results from reading the artifacts and the suite; the suite was not executed as part of this analysis, so counts are static counts of `test(` declarations rather than runner output.

| # | Finding | Evidence | Rubric class |
| --- | --- | --- | --- |
| 1 | No stack profile exists. Every command reads `.specify/memory/tdd-profile.md`; only `constitution.md` and its template are present. The 001 list compensates by inlining a "Stack profile" section, which the template does not sanction | `.specify/memory/` holds two files; commands inline at list L20–L23 | Loop cannot prove commands were proven |
| 2 | No `verification.md` for any feature — the audit has never been run or never committed | only `test-list.md` and `cycle-log.md` exist under `specs/001-.../tdd/` | `BLOCKED` on the audit stage |
| 3 | `planned_at: f8812aa` is not resolvable in this checkout; the feature landed as the single squashed commit `6c5a48a` | `git log --all` has no `f8812aa`; `spec.md`, `tasks.md` and `tdd/` all first appear in `6c5a48a` | Evidence capped at `LIKELY`, never `PROVEN` |
| 4 | Behavior-to-test references are not mechanically checkable. Four inner-loop rows name tests that do not exist under that name: `U8 rejects_bad_cookie` (the file has two tests, `rejects_empty_cookie_name` and `rejects_missing_cookie_domain`), `U10 persists_format_version` (actual: `persists_session_file`), `U17 checksum_mismatch` (actual: `checksum_mismatch_throws`), `U18 version_rejected` (actual: `version_rejected_throws`) | list L57–L67, L80–L81 vs validator L48–L91, version L49–L60, transport L111–L150 | `HIGH` — the list misstates coverage |
| 5 | Outer-loop rows cite group labels rather than test names (`US1 persist and restore`, `CRUD through the port`, `FR-009/SC-005`), so A1–A6 cannot be resolved to a test id without reading the file | list L29–L34; groups at portable L66, L106, L152 | Traceability not mechanically verifiable |
| 6 | Test counts disagree. The log records 36 tests with 4 in the validator file; static count is 37 with 5 in the validator file | cycle-log L10–L19 vs five `test(` in validator L35–L93 | Baseline record inaccurate |
| 7 | Several tests exist that no list line claims, including `save_normalizes_missing_cookie_path`, `an empty store reports zero sessions without error`, `a session file missing its id is treated as corrupt`, `overwriting a session keeps a single copy`, and the `.tmp`-leftover case | transport L172–L200; portable L99, L206, L225, L254 | Undocumented behaviors; the list is not the plan |
| 8 | `traces` values do not resolve to the spec text they cite. The list attributes checksum and version behavior to FR-010/FR-011, but spec FR-010 is the browser-only scope constraint and FR-011 is deletion; A6 cites SC-006 for session isolation, while SC-006 is standalone deliverability and isolation is SC-002 | list L49–L51, L66–L67, L34 vs spec L91–L101, L114–L119 | `HIGH` — trace values point at the wrong requirements |
| 9 | The constitution is still the unfilled template, so the non-negotiable TDD principle that `/speckit.plan`, `/speckit.tasks` and `/speckit.implement` all read has never been ratified | `constitution.md` L1–L19 are placeholders | No constitutional backstop |
| 10 | `tasks.md` carries no `[behavior: <id>]` markers. Phase 6 uses a compact `[U5]` form and Phases 1–5 (T001–T014) carry no behavior linkage and remain unticked despite the code existing | tasks L1–L36 unticked, L38–L53 ticked with `[U…]` | Step 3 of `tdd.plan` not applied |
| 11 | The list's verification commands omit the fleet concurrency cap. The suite command is bare `dart test`, while the repo's agent rules require `dart test -j 2` on this shared host | list L103–L109 vs AGENTS.md L153–L173 | Profile diverges from repo convention |
| 12 | The repo's hard misfire rule permits "skip the failing test" as a workaround, which is forbidden shortcut #3 in the loop | AGENTS.md L19–L36 vs playbook L265–L295 | Direct rule conflict to resolve explicitly |
| 13 | Feature `zikzak-session-impl` has no `tdd/` directory at all — no test list, no cycle log | `specs/zikzak-session-impl/` holds only `plan.md`, `spec.md`, `tasks.md` | `BLOCKED` — no test list |

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L20-L109), [tdd-test-quality-rubric.md](.specify/extensions/tdd/templates/tdd-test-quality-rubric.md#L46-L56), [tdd-loop-playbook.md](.specify/extensions/tdd/templates/tdd-loop-playbook.md#L265-L280)

The pattern behind findings 3, 4, 5 and 8 is a single root cause worth naming: the artifacts were written to be read by a human rather than resolved by a machine. Ids are stable, but the columns that make the list auditable — an exact test reference per row and a `traces` value that resolves against the current `spec.md` — were filled loosely, and the spec's FR numbering moved underneath them. The remediation is mechanical and cheap: re-derive the list with `/speckit.tdd.plan` against the current `spec.md`, replace group labels with `file::test name` references, split `U8` into two ids, correct the four renamed tests, reconcile the baseline count, and add list lines for the seven unclaimed tests or drop them with a reason.

Sources: [speckit.tdd.plan.md](.specify/extensions/tdd/commands/speckit.tdd.plan.md#L55-L66), [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L226-L238)

## Running the Loop Here in Practice

The prerequisite sequence is fixed and short: run `/speckit.tdd.setup` once to write a proven `.specify/memory/tdd-profile.md` (for this stack the single-test command is `dart test -n "<name>"`, the suite is `dart test -j 2`, coverage is `--coverage`, and the mutation tool is `mutation_test`), ratify the TDD principle into the constitution, then `/speckit.tdd.plan` → `/speckit.tdd.run` → `/speckit.tdd.verify` per feature. The profile must record the concurrency flag and the repository's test helpers, because a test that hand-rolls a fixture the project already ships reads as an import from another codebase and the loop cannot reuse what the profile never named.

Sources: [tdd-stack-profile.md](.specify/extensions/tdd/templates/tdd-stack-profile.md#L11-L31), [tdd-stack-profile.md](.specify/extensions/tdd/templates/tdd-stack-profile.md#L95-L131), [speckit.tdd.setup.md](.specify/extensions/tdd/commands/speckit.tdd.setup.md#L50-L87)

Two repo-specific rules constrain the loop and should be read before driving it. The fleet concurrency guard caps test concurrency at 2 with no config-file substitute for `flutter test`, and the flag must be passed every time — which means the loop's suite command is `dart test -j 2`, not the bare `dart test` currently recorded in the 001 list. The misfire rule is the harder conflict: it is declared the hardcoded top rule and it explicitly sanctions skipping a failing test as a workaround, while the loop classifies that as a `HIGH` finding and the audit fails closed on it. The reconciliation that preserves both intents is to keep the misfire rule's stop-report-annotate behaviour and route the workaround through a recorded list item — a `DROPPED` or `BLOCKED` behavior with a one-line reason and a linked issue — rather than a silent skip, since the rule's own purpose is that no misfire is ever rationalized away.

Sources: [AGENTS.md](AGENTS.md#L19-L40), [AGENTS.md](AGENTS.md#L153-L173), [tdd-test-list-template.md](.specify/extensions/tdd/templates/tdd-test-list-template.md#L78-L91)

## Where to Go Next

The loop's inputs and outputs each have their own page. For the per-file behavior inventory that the audit's traceability stage consumes, read [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down). For where `spec.md`, `plan.md`, `tasks.md` and the `tdd/` directory sit relative to one another, read [Spec-Driven Development Layout: Specs, Plans, Tasks and Checklists](22-spec-driven-development-layout-specs-plans-tasks-and-checklists). For the formal FR-to-test matrix and its coverage gaps, read [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence). The sibling extensions that share the `before_implement` hook — GYM's gate and the git commit hooks — are covered in [Supporting Workflow Extensions: Bug, Chore, Triage, Git, GYM and Spec Stats](24-supporting-workflow-extensions-bug-chore-triage-git-gym-and-spec-stats), the fleet rules that constrain the runner in [Agent Operating Rules: Misfire Handling, PR Pool, Test Concurrency](7-agent-operating-rules-misfire-handling-pr-pool-test-concurrency), and the unresolved items surfaced by this audit — no profile, no verification report, unratified constitution, stub remote datasource — in [Known Constraints and Gaps: Unencrypted Storage, Stub Remote Datasource, Stale Example](26-known-constraints-and-gaps-unencrypted-storage-stub-remote-datasource-stale-example).