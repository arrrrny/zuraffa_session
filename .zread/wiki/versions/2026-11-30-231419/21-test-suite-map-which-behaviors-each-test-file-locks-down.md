The `zuraffa_session` package ships six test files that together form a **behavioral contract** for the entire session subsystem. Rather than testing implementation details, each file pins down a slice of observable behavior — persistence, transport integrity, validation, and the consumer-facing facade — and tags every case with a traceable identifier (`U*`, `A*`, `US*`, `SC-*`, `FR-*`) that links back to the specification. This page is a navigable map: for any behavior you need to change or verify, it tells you which file owns the regression guard and exactly what that guard asserts. It is the companion to [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence) and [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits).

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L1-L46), [session_manager_test.dart](test/session_manager_test.dart#L1-L99)

## How the Suite Maps onto the Architecture

Every test imports the single public barrel `package:zuraffa_session/zuraffa_session.dart`, so the suite exercises only the exported surface — never private internals. That design choice is itself a locked-down behavior: the tests double as a **compile-time contract** that the public API stays coherent. The diagram below shows which production component each file drives.

```mermaid
graph TD
    subgraph Tests["Test Files"]
        PS["portable_session_store_test.dart"]
        SA["session_artifact_test.dart"]
        SV["session_store_version_test.dart"]
        SM["session_manager_test.dart"]
        ST["session_transport_test.dart"]
        VA["session_validator_test.dart"]
    end
    PS --> FS["FileSessionStore (SessionPort)"]
    SV --> FS
    SA --> CODEC["SessionArtifactCodec + PortableSessionArtifact"]
    VA --> VAL["SessionValidator"]
    SM --> MGR["SessionManager (facade)"]
    ST --> MGR
    ST --> CODEC
    MGR --> FS
    MGR --> VAL
    MGR --> CODEC
```

The `SessionManager` sits at the center as a **consumer-facing facade** that wraps the `SessionPort`, the `SessionValidator`, and the export/import use cases behind one object; the store, artifact, and validator tests each target one of those wrapped collaborators in isolation, while the manager and transport tests exercise them composed together. This layering means a failure in `session_transport_test.dart` narrows quickly to either the facade wiring or the codec, whereas a failure in `session_artifact_test.dart` isolates the wire format itself.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L8-L57), [session_transport_test.dart](test/session_transport_test.dart#L1-L215)

## Suite at a Glance

| Test File | Component Under Test | Groups (trace IDs) | Behaviors Locked Down |
|---|---|---|---|
| `portable_session_store_test.dart` | `FileSessionStore` via `SessionPort` | US1, US2, US3, FR-009/SC-005, SC-004 | Restart persistence, named-session isolation, cross-consumer/path portability, corruption fail-safety, CRUD |
| `session_artifact_test.dart` | `SessionArtifactCodec`, `PortableSessionArtifact` | U1–U5 | Round-trips, checksum stability, tamper rejection, version gating |
| `session_store_version_test.dart` | `FileSessionStore` format gate | U10, U11, A5 | File round-trip, unsupported-version skip, atomicity under crash |
| `session_manager_test.dart` | `SessionManager` CRUD facade | U19, A1, U21, U22 | Facade CRUD, restart restore, list metadata, no cross-leak |
| `session_transport_test.dart` | `SessionManager` export/import + DI | U13, U14, U16, U17, U18, U20, US4, A2, U23 | Export/import round-trip, fail-fast, integrity/version rejection, collision resolution, save normalization, DI resolution |
| `session_validator_test.dart` | `SessionValidator` | U6, U7, U8, U9 | Accept valid, reject empty id, reject bad cookies, normalize path |

The `U*` identifiers are unit-level checks, `A*` are acceptance-style checks, and `US*`/`SC-*`/`FR-*` bind directly to spec user stories, success criteria, and functional requirements — a scheme detailed further in [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence).

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L1-L262), [session_artifact_test.dart](test/session_artifact_test.dart#L1-L107)

## File-Store Behavior: `portable_session_store_test.dart`

This is the largest and most behavior-dense file (262 lines). It constructs a real `FileSessionStore` over a temp directory in `setUp` and tears it down afterward, so every test runs against the **actual filesystem** rather than a mock. The `sessionFor` helper builds fully-populated sessions (cookies plus `localStorage`/`sessionStorage` entries) so assertions can verify that nested data survives a round-trip, not just top-level fields.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L10-L64)

The **US1** group locks down restart durability: saving a session, then constructing a *brand-new* store over the same directory, must restore id, name, origin, cookie count, cookie flags, and storage values exactly. A companion test pins the empty-store contract — `list()` returns empty, `load('missing')` returns `null`, and `delete('missing')` returns `false`, all without throwing.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L66-L104)

The **US2** group guards named-session isolation. Four distinct sessions must coexist and load independently (the "forklift" scenario), each returning its own origin and storage/cookie values; a second test re-keys a session's data to a new id/origin via `copyWith` and confirms the other sessions remain uncorrupted and the list count is correct.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L106-L150)

The **US3** group proves portability across consumer and path boundaries: a second store instance at the same path sees saved sessions (a new "process model"), and a wholly relocated directory still lists and loads the same sessions because sessions are plain files.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L152-L176)

The **FR-009/SC-005** group is the corruption fail-safety contract, and it is the most nuanced. It writes garbage bytes into one session file and asserts the corrupt session is *skipped* while good ones survive, that `lastReadErrors` records exactly one entry naming the bad file, and that a direct `load` of the corrupt session returns `null` rather than throwing. Two further cases distinguish **half-written `.tmp` leftovers** (ignored silently, *not* reported as corruption) from a **session file missing its id** (treated as corrupt and reported). This is the precise behavioral line between "atomic-save debris" and "real corruption."

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L178-L235), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L48-L85)

The **SC-004** group asserts CRUD works purely through the `SessionPort` type (`SessionPort port = store;`) with no file internals in the test, and that overwriting a session keeps a single copy (last write wins). Together these lock the store's public contract independent of its file-backed implementation.

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L237-L261), [session_port.dart](lib/src/domain/session/session_port.dart#L10-L10)

## Artifact & Codec Behavior: `session_artifact_test.dart`

This file isolates the **wire format** with no filesystem involvement — it works entirely against `SessionArtifactCodec` and `PortableSessionArtifact` in memory. A recurring subtlety is documented inline: because the generated `PortableSession` uses identity-based list equality, round-trip assertions compare `toJson()` output rather than object equality, which deep-compares correctly.

Sources: [session_artifact_test.dart](test/session_artifact_test.dart#L33-L61)

The five groups map cleanly to the integrity guarantees. **U1/U5** prove artifact and codec round-trips preserve the full session. **U2** locks checksum *stability*: identical content yields identical checksums across instances and calls, while different content yields a different checksum. **U3** asserts a tampered session (mutated via `copyWith`) throws `SessionChecksumException` on decode, and **U4** asserts a `formatVersion` of `999` throws `SessionUnsupportedVersionException`. These are the low-level guards that the higher-level import tests re-verify.

Sources: [session_artifact_test.dart](test/session_artifact_test.dart#L63-L106)

## Store Version Gate: `session_store_version_test.dart`

Where the artifact test checks the codec, this file checks that the **store itself honors the embedded format version** when reading files from disk. **U10** confirms a saved file round-trips through `load`. **U11** writes a file with `formatVersion: 999` and asserts it is skipped as corrupt — excluded from `list()`, recorded in `lastReadErrors` with a message containing `"skipped"`, and returning `null` on direct `load`. **A5** simulates a crash mid-write leaving a truncated `.json` file and asserts the prior good session survives while the truncated file is never read as a half-session.

Sources: [session_store_version_test.dart](test/session_store_version_test.dart#L49-L99), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L67-L85)

The division of labor is deliberate: `session_artifact_test.dart` guards the codec's version/checksum logic in isolation, while this file guards the store's read-path gating against real files on disk. A regression in either layer is caught by exactly one of them.

Sources: [session_store_version_test.dart](test/session_store_version_test.dart#L60-L83), [session_artifact_test.dart](test/session_artifact_test.dart#L92-L106)

## Manager Facade Behavior: `session_manager_test.dart`

This file targets the `SessionManager` as a **CRUD facade** over a real `FileSessionStore`. **U19** verifies the basic save/load/list/delete cycle through the manager. **A1** proves restart durability by reviving a new `SessionManager` over the same directory and comparing full `toJson()` output. **U21** locks that `list()` surfaces metadata (id, name, origin, `updatedAt`). **U22** is the isolation guard: loading session `a` must never leak session `b`'s storage values, in either direction.

Sources: [session_manager_test.dart](test/session_manager_test.dart#L49-L98)

A key architectural fact this file encodes is that the manager's `save` runs `validateAndNormalize` before delegating to the port, so manager-level tests implicitly exercise validation too — a point made explicit in the transport file's `US4` group. The manager exposes `save`/`load`/`list`/`delete`/`export`/`import` as its entire surface, matching the facade contract.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L29-L56), [session_manager_test.dart](test/session_manager_test.dart#L62-L72)

## Transport & Composition Behavior: `session_transport_test.dart`

The transport file is the **integration layer** of the suite: it drives `SessionManager.export`/`import` across independent stores and even resolves the full stack from GetIt. **U13** asserts export yields a self-contained artifact carrying the exact session; **U16** asserts exporting an unknown id fails fast with `SessionNotFoundException`. **U14** round-trips an export into a fresh target store that never held the id, confirming both the returned session and a subsequent `load`.

Sources: [session_transport_test.dart](test/session_transport_test.dart#L48-L88)

The **A2** group is the cross-consumer acceptance test: consumer 1 exports and serializes to wire bytes via the codec, and consumer 2 — an independent store that only ever receives those bytes — decodes, imports, and reloads an identical session. The rejection guards follow: **U17** (tampered checksum → `SessionChecksumException`) and **U18** (unsupported version → `SessionUnsupportedVersionException`) re-verify integrity at the import boundary, mirroring the codec-level tests but through the facade.

Sources: [session_transport_test.dart](test/session_transport_test.dart#L90-L149)

Two distinctive behaviors round out the file. **U20** locks **non-destructive collision resolution**: importing an artifact whose id already exists must register it under a *new* id, leaving the original untouched — both sessions remain independently loadable. **US4** confirms the manager normalizes a missing cookie path to `"/"` on save. Finally, **U23** resolves `SessionManager` from a fresh `GetIt` instance via `registerSessionDependencies` and round-trips a session, proving the DI composition root wires a working stack.

Sources: [session_transport_test.dart](test/session_transport_test.dart#L151-L214), [session_di.dart](lib/src/di/session/session_di.dart#L1-L1)

## Validation Behavior: `session_validator_test.dart`

The validator file is a pure, synchronous unit test of `SessionValidator` with no I/O. **U6** accepts a fully valid session (empty error list). **U7** rejects an empty id, asserting the joined error text mentions `"id"`. The two **U8** cases reject a cookie with an empty name and a cookie with a missing domain, each asserting the error text mentions `"cookie"`. **U9** locks normalization: an absent (empty) cookie path defaults to `"/"`, while an explicit path like `/foo` is preserved unchanged.

Sources: [session_validator_test.dart](test/session_validator_test.dart#L31-L124)

These validator behaviors are the foundation the manager relies on — the `US4` save-normalization test in the transport file is essentially an integration-level echo of `U9`, confirming the same normalization rule holds when routed through `SessionManager.save`.

Sources: [session_validator_test.dart](test/session_validator_test.dart#L92-L124), [session_transport_test.dart](test/session_transport_test.dart#L172-L199)

## Reading the Trace IDs

The identifiers embedded in each `group`/`test` are the fastest way to move between a behavior and its specification source. The table below decodes the prefixes so you can grep the suite by requirement.

| Prefix | Meaning | Example location |
|---|---|---|
| `U<n>` | Unit-level behavior check | `U11 — unsupported formatVersion is skipped` |
| `A<n>` | Acceptance-style / cross-boundary check | `A2 — transport across a consumer boundary` |
| `US<n>` | User-story binding from the spec | `US2 — named sessions load onto specific sites` |
| `SC-<n>` | Success criterion | `SC-004` CRUD-through-the-port |
| `FR-<n>` | Functional requirement | `FR-009/SC-005` corruption fail-safety |

Because store and transport tests bind to `US`/`SC`/`FR` while codec/validator/manager tests use `U`/`A`, you can locate the *specification-level* guarantee (store/transport) versus the *component-level* guarantee (codec/validator/manager) purely from the tag. The full requirement-to-evidence chain is expanded in [Requirement Traceability from Functional Requirements to Test Evidence](25-requirement-traceability-from-functional-requirements-to-test-evidence).

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L6-L9), [session_transport_test.dart](test/session_transport_test.dart#L90-L109)

## Where to Go Next

To understand the data shapes these tests construct and assert against, read [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry). For the write/read mechanics that the fail-safety and version-gate tests probe, see [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating). The integrity guarantees behind the artifact tests are detailed in [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums), and the collision-resolution behavior in [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution). Finally, for how these test lists drive the red-green-refactor cycle, continue to [Red-Green-Refactor Discipline: Test Lists, Cycle Logs and Verification Audits](23-red-green-refactor-discipline-test-lists-cycle-logs-and-verification-audits).