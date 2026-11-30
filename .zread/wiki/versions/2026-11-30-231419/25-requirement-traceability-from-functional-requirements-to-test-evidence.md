This page explains how a claim in `spec.md` becomes a verifiable green test in this repository — the four artifacts that carry the chain, the identifier conventions that make it machine-checkable, and the places where the chain currently drifts. It is an explanation page: after reading it you should be able to take any functional requirement, walk forward to the exact test that proves it, and walk backward from any test to the requirement it defends. The mechanics of the individual artifacts live in [Spec-Driven Development Layout: Specs, Plans, Tasks and Checklists](22-spec-driven-development-layout-specs-plans-tasks-and-checklists) and [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits); which behaviors each file locks down is catalogued in [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down).

## The Four-Link Chain

Traceability in this package is not a separate document — it is a **naming convention enforced across four artifacts that already exist**. The specification issues opaque requirement identifiers (`FR-001`…`FR-011`, `SC-001`…`SC-006`), the task list cites those identifiers when it creates code, the TDD test list assigns each requirement to a short behavior identifier (`A1`–`A6` for acceptance, `U1`–`U23` for units), and the test files embed those behavior identifiers directly in their `group(...)` names. Because the last link is executable, the chain terminates in something a machine can verify rather than in prose.

```mermaid
flowchart LR
    subgraph SPEC["spec.md"]
        FR["FR-001 … FR-011"]
        SC["SC-001 … SC-006"]
        US["US1 … US4"]
    end
    subgraph TASKS["tasks.md"]
        T["T005 … T023<br/>each cites FR + U ids"]
    end
    subgraph LIST["tdd/test-list.md"]
        A["Outer loop A1–A6<br/>one per SC"]
        U["Inner loop U1–U23<br/>one per component behavior"]
    end
    subgraph CODE["test/*.dart"]
        G["group('U19 — …')<br/>group('A1 — …')"]
    end
    RUN["dart test → 36 green<br/>cycle-log.md"]
    FR --> T
    SC --> A
    US --> A
    T --> U
    A --> G
    U --> G
    G --> RUN
```

Read the diagram left to right for **forward traceability** (does every requirement have evidence?) and right to left for **backward traceability** (is every test justified by a requirement?). Both directions are needed: the first proves completeness, the second proves the suite is not padded with unrequested behavior.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L89-L101), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L25-L34), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L45-L53), [cycle-log.md](specs/001-portable-browser-sessions/tdd/cycle-log.md#L3-L8)

## Link 1 — Functional Requirements as the Trace Root

The specification deliberately separates three identifier families with different jobs. **User stories** (`US1`–`US4`) express priority-ordered value and carry independent-test descriptions; **functional requirements** (`FR-001`–`FR-011`) are the normative MUST statements that everything downstream cites; **success criteria** (`SC-001`–`SC-006`) are the measurable outcomes that become acceptance tests. Only the middle family is used as the citation target in `tasks.md`, which is what keeps the chain from branching into untestable prose — an FR is by construction a single verifiable obligation, while a user story bundles several.

The eleven functional requirements span the whole surface: persistence and restore of cookie plus DOM-storage state (`FR-001`, `FR-002`), named per-site loading (`FR-003`), independent coexistence of multiple sessions (`FR-004`), listing with metadata (`FR-005`), a cross-process store location (`FR-006`), the general `SessionPort` abstraction (`FR-007`), self-contained relocatable units (`FR-008`), fail-safe corruption handling (`FR-009`), scope limitation to browser sessions (`FR-010`), and deletion (`FR-011`). Edge cases are recorded separately in the spec and are not given identifiers; they re-enter the chain through `FR-009` and `SC-005`, which is why the mid-write-kill scenario has exactly one trace root rather than two competing ones.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L19-L85), [spec.md](specs/001-portable-browser-sessions/spec.md#L89-L119)

## Link 2 — Tasks as the Requirement-to-Work Bridge

Phase 6 of the task list is where the convention becomes explicit. Each task line names the component it creates, cites the FRs it satisfies in parentheses, and cites the behavior identifiers it expects to be proven by in square brackets — so `T017` is simultaneously a work item, a requirement claim, and a prediction about which tests will exist. This makes the task file the only artifact that carries the **component → requirement → behavior** triple in one line, which is why it is the most efficient starting point for an audit.

| Task | Component | Requirements cited | Behaviors predicted |
|------|-----------|--------------------|---------------------|
| T015 | `PortableSessionArtifact` | FR-007/008/010/011 | U5 |
| T016 | `SessionArtifactCodec` | FR-007/010/011 | U1, U2, U3, U4 |
| T017 | `SessionValidator` | FR-010 | U6, U7, U8, U9 |
| T018 | `FileSessionStore` version gate | FR-006/009 | U10, U11, U12 |
| T019 | `SessionManager` + export/import | FR-001/007/008 | U13, U14, U16, U19, U21, U22 |
| T020 | `ImportSessionUseCase` | FR-010/011 | U17, U18, U20 |
| T021 | `registerSessionDependencies` | FR-006/007 | U23, US4 |
| T022 | Acceptance gate | SC-001…SC-006 | A1–A6 |

Earlier phases use the same convention more loosely: `T005` names `SessionPort` against `FR-007`/`US4`, `T006` names the file store against `FR-006`/`FR-008`/`FR-009`/`SC-005`, and the Phase 4 test tasks (`T008`–`T012`) are written as behavior descriptions with requirement citations rather than as component work. The verifier command is uniform across the whole file — `dart analyze` plus `dart test` — so the evidence type never varies by phase.

Sources: [tasks.md](specs/001-portable-browser-sessions/tasks.md#L15-L27), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L38-L53)

## Link 3 — The Test List as a Bidirectional Index

`tdd/test-list.md` is the join table of the chain, and it is organized as two loops with different granularity. The **outer loop** holds exactly one row per success criterion, so `SC-001`…`SC-006` map one-to-one onto `A1`…`A6`; each row names the observable behavior, the runner, the concrete test path with its group name, and a state. The **inner loop** groups rows by the component file that implements them, so the same document answers "which requirement does this behavior defend" and "which behaviors does this component owe" without a second artifact.

| id | Behavior in one line | Traces | Test evidence |
|----|----------------------|--------|---------------|
| A1 | Reload into a fresh store restores cookies/storage/metadata exactly | SC-001 | `session_manager_test.dart::A1 persist_and_restore` + `portable_session_store_test.dart::US1` |
| A2 | Exported artifact JSON decoded by an independent store imports identically | SC-002 | `session_transport_test.dart::A2 export_serialize_import_on_different_store` |
| A3 | A session saved by one store is listed/loaded by a second at a relocated path | SC-003 | `portable_session_store_test.dart::US3 portability across consumers` |
| A4 | All operations reachable through `SessionPort` and DI-exposed `SessionManager` | SC-004 | `portable_session_store_test.dart::CRUD through the port` + `::U23` |
| A5 | Corrupt/partial file skipped; other sessions and a prior good save survive | SC-005 | `portable_session_store_test.dart::FR-009/SC-005` + `session_store_version_test.dart::A5` |
| A6 | Named sessions load independently; `list()` surfaces metadata; no cross-leak | SC-006 | `session_manager_test.dart::U22 no_cross_leak` + `::U21` |

Two structural properties make this table trustworthy as an index rather than as a wish list. First, the front matter pins the evidence to a **specific commit and a green baseline** (`planned_at: f8812aa`, `suite_baseline: green`, `suite_command: dart test`), so a claim of coverage is falsifiable at any later commit. Second, the document explicitly enumerates what is **not** tested — at-rest encryption, generic non-browser sessions, management UI, remote sync, cross-engine cookie parity — which prevents the chain from silently accruing requirements that no test was ever meant to cover.

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L1-L34), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L91-L101)

## Link 4 — Test Evidence: Identifiers Embedded in Executable Code

The final link is what makes the chain more than documentation: behavior identifiers appear in the test source itself, as `group('U19 — manager is a usable CRUD facade', ...)`. The identifier is therefore adjacent to the assertions it justifies, survives refactors of the surrounding markdown, and can be grepped in either direction. File-level doc comments extend the same convention upward, stating which spec and which requirements the whole file defends before the first `group` appears.

```dart
// test/portable_session_store_test.dart
/// Spec `001-portable-browser-sessions` — the port surface (SC-004) drives
/// everything: CRUD, restart portability (US1), named-session isolation
/// (US2), cross-consumer/cross-path portability (US3), and corruption
/// fail-safety (FR-009/SC-005).
```

Three anchor styles coexist, and knowing which is which matters when auditing. **Behavior anchors** (`U19`, `A1`) are the canonical join keys and appear in both the test list and the code. **Requirement anchors** (`FR-009/SC-005`, `CRUD through the port (SC-004)`) appear where a test defends a requirement directly without an intermediate behavior row. **Story anchors** (`US1`, `US2`, `US3`) survive from the earlier Phase 4 suite and are cited by the outer loop as evidence, which is why several acceptance rows point at two test locations rather than one.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L6-L9), [session_manager_test.dart](test/session_manager_test.dart#L49-L59), [session_transport_test.dart](test/session_transport_test.dart#L48-L49), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L29-L34)

## The Forward Coverage Matrix

Collapsing the inner-loop `traces` column produces the requirement-level view. Every functional requirement has at least one behavior identifier attached, and the distribution shows where the suite is dense (transport integrity, `FR-007`/`FR-010`) and where it is thin (`FR-002` and `FR-003`, which are covered behaviorally by the `US1` and `US2` groups but never tagged with their FR identifier).

| Requirement | Covered by behaviors | Evidence file(s) |
|-------------|----------------------|------------------|
| FR-001 persist state | U19 | `session_manager_test.dart` |
| FR-002 restore state | A1 / US1 group (no FR tag) | `session_manager_test.dart`, `portable_session_store_test.dart` |
| FR-003 named load per site | US2 group (no FR tag) | `portable_session_store_test.dart` |
| FR-004 multiple independent sessions | U21, U22 | `session_manager_test.dart` |
| FR-005 list with metadata | U21 | `session_manager_test.dart` |
| FR-006 shared store location | U10, US4/U23 | `session_store_version_test.dart`, `session_transport_test.dart` |
| FR-007 general Session port | U1, U13, U16, U23, A4 | `session_artifact_test.dart`, `session_transport_test.dart`, `portable_session_store_test.dart` |
| FR-008 self-contained unit | U5, U14, U20, A2 | `session_artifact_test.dart`, `session_transport_test.dart` |
| FR-009 fail safe on corruption | U11, A5, FR-009/SC-005 group | `session_store_version_test.dart`, `portable_session_store_test.dart` |
| FR-010 browser scope + validation | U2, U3, U6–U9, U17 | `session_artifact_test.dart`, `session_validator_test.dart`, `session_transport_test.dart` |
| FR-011 delete + version rejection | U4, U18, U19, U20 | `session_artifact_test.dart`, `session_transport_test.dart`, `session_manager_test.dart` |

The acceptance layer sits above this matrix and is complete by construction: six success criteria, six outer-loop rows, all marked `DONE`, with the cycle log recording the same set as green at baseline. The log also carries the per-file test counts that let you reconcile the matrix against the actual suite without running anything.

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L36-L89), [cycle-log.md](specs/001-portable-browser-sessions/tdd/cycle-log.md#L10-L26)

## Auditing the Chain in Reverse

The practical use of the convention is a two-minute falsification check you can run against any requirement claim. Start at the requirement, find its behavior identifiers in the inner loop, grep those identifiers in `test/`, and confirm the group exists and the runner is the one the front matter declares.

```mermaid
flowchart TD
    S["Pick an FR or SC"] --> T["Find its row in test-list.md<br/>(traces column)"]
    T --> B["Extract A / U identifiers"]
    B --> G["grep identifiers in test/*.dart"]
    G --> Q{"group exists?"}
    Q -- no --> GAP["Traceability gap:<br/>claim has no evidence"]
    Q -- yes --> R{"runner matches<br/>front matter?"}
    R -- no --> DRIFT["Declared evidence drift"]
    R -- yes --> OK["Verified:<br/>requirement → green test"]
```

The reverse direction is equally cheap and catches a different failure mode: pick a `group(...)` in the suite, take its identifier, and look it up in the test list. If the identifier is absent, the suite contains behavior nobody asked for; if the identifier is present but its `traces` cell is empty, the behavior is unjustified. Neither situation exists in the current tree, and the test list closes the question explicitly rather than leaving it implicit.

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L91-L93), [cycle-log.md](specs/001-portable-browser-sessions/tdd/cycle-log.md#L21-L26)

## Where the Chain Currently Drifts

The convention is sound but the artifacts are not perfectly synchronized. These are verifiable discrepancies in the current tree, not criticisms of the design — each is a small reconciliation task, and knowing them prevents a false audit result.

| Observation | Recorded | Actual in tree | Effect on traceability |
|-------------|----------|----------------|------------------------|
| Suite size | 36 tests green | 37 `test(...)` declarations across 6 files | Baseline count is stale by one |
| U8 granularity | 4 validator tests | 5 (`rejects_empty_cookie_name` and `rejects_missing_cookie_domain` are separate) | Explains the count drift |
| U10 test name | `U10 persists_format_version` | group `U10 — persists a session file…`, test `persists_session_file` | Identifier resolves via group, not test name |
| U12 evidence | "covered by U10/U11 load paths (no dedicated file)" | No dedicated test | Back-compat claim is inferred, not directly asserted |
| A6 → SC-006 | Named sessions load independently, no cross-leak | `SC-006` is standalone-package deliverability | A6 actually evidences `SC-002`/FR-005 |
| A2 → SC-002 | Export/import across an independent store | `SC-002` is deterministic per-site loading | Closer to `SC-003`; transport criterion has no SC of its own |
| FR-002 / FR-003 | No behavior row cites them | Covered by `US1`/`US2` groups | Forward matrix has two untagged rows |
| Phase 1–5 tasks | `T001`–`T014` unchecked | Implementation present, suite green | Task status lags the code it describes |

The specification-quality checklist is the one artifact that requires no reconciliation: it asserts that all functional requirements have clear acceptance criteria and that success criteria are measurable, and the outer loop is the artifact that discharges that assertion. Treat the checklist as the *policy* statement and the test list as the *evidence*, and read disagreements between them as drift to fix rather than as ambiguity to interpret.

Sources: [cycle-log.md](specs/001-portable-browser-sessions/tdd/cycle-log.md#L10-L19), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L66-L68), [session_validator_test.dart](test/session_validator_test.dart#L48-L71), [session_store_version_test.dart](test/session_store_version_test.dart#L49-L57), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L5-L32), [checklists/requirements.md](specs/001-portable-browser-sessions/checklists/requirements.md#L25-L30)

## The Second Pattern: Gate-Based Traceability

A second specification in the repository shows what traceability looks like when the deliverable is packaging and cross-repo wiring rather than new runtime behavior. `specs/zikzak-session-impl` states its requirements as `FR-1`…`FR-7` but names **commands** instead of test identifiers as its evidence: `dart analyze && dart test` with all existing tests green, `dart pub publish --dry-run` clean, and `flutter analyze` in the consuming repository. Its task `T104` restates the contract as "11/11 green … no test edits", which is the key property — the existing suite is treated as a **frozen regression baseline** that the change must not weaken.

| Dimension | `001-portable-browser-sessions` | `zikzak-session-impl` |
|-----------|--------------------------------|------------------------|
| Evidence type | Named test behaviors (`A`/`U` ids) | Verification commands (analyze, test, dry-run) |
| Trace artifact | `tdd/test-list.md` join table | "Test plan (acceptance)" section in the spec |
| Suite role | Grows with each requirement | Frozen; must stay green and unedited |
| Consumer of evidence | `cycle-log.md` counts and states | Task checkboxes citing pass/fail gates |

The two patterns are complementary rather than competing. Use behavior identifiers when the requirement produces runtime behavior that a unit test can pin; use a named command gate when the requirement is a property of the build or of another repository, where a test would only mock the thing being verified.

Sources: [zikzak-session-impl/spec.md](specs/zikzak-session-impl/spec.md#L24-L53), [zikzak-session-impl/tasks.md](specs/zikzak-session-impl/tasks.md#L18-L18), [zikzak-session-impl/plan.md](specs/zikzak-session-impl/plan.md#L12-L12)

## Maintaining the Chain

Three habits keep the chain intact as the package evolves. Add the behavior identifier to the `group(...)` name at the moment you write the test, not afterwards, because retrofitting identifiers is the step that gets skipped. When a requirement changes, append a row to the inner loop and a cycle entry to the log rather than editing history, so the baseline commit remains a valid reference point. And when you add a requirement, decide immediately whether its evidence is a behavior identifier or a command gate — the ambiguity that produces untagged rows like `FR-002` comes from deferring that decision.

For the mechanics behind each artifact, continue to [Spec-Driven Development Layout: Specs, Plans, Tasks and Checklists](22-spec-driven-development-layout-specs-plans-tasks-and-checklists) and [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits). To see the behaviors the chain currently defends, read [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down), and for the requirements that intentionally have no evidence, read [Known Constraints and Gaps: Unencrypted Storage, Stub Remote Datasource, Stale Example](26-known-constraints-and-gaps-unencrypted-storage-stub-remote-datasource-stale-example).