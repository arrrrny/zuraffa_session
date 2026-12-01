A session store that crashes when one file is malformed is a store that can lose every session to a single bad write. This page dissects how `FileSessionStore` converts that catastrophic failure mode into a **recoverable, observable, non-throwing** read path: corrupt files are skipped rather than propagated, every skip is reported through a side channel the API never raises, and a `formatVersion` gate rejects files written by a future schema while tolerating legacy ones. The scope is strictly the read-side resilience of the file-backed store — the atomic *write* mechanics that make corruption rare in the first place are covered in [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes), and the transport-layer version/checksum gate is covered in [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums).

## The Three Failure Modes and the Two Non-Errors

The store's read path is engineered around a precise taxonomy of what can go wrong when it opens a file. Getting this taxonomy right is the whole design: each category maps to a distinct control-flow branch, and — critically — two categories that *look* like failures are deliberately treated as normal. The corrupt-data cases (`FormatException` from malformed JSON, `SessionFileException` from a structurally invalid or forward-versioned file) and the I/O case (`FileSystemException`) are all caught and reported; the absent-file case (`null` return) and the leftover `.tmp` case (silently filtered) are not errors at all. This separation is what lets a mid-write crash leave a truncated `.tmp` behind without ever surfacing as corruption, satisfying the spec's edge-case mandate that the system "fail safe: report that session unreadable, leave other sessions intact, never apply half-loaded state."

| Category | Trigger | Read outcome | Reported in `lastReadErrors`? |
|----------|---------|--------------|-------------------------------|
| Malformed JSON | `jsonDecode` throws `FormatException` | `null` / skipped | Yes — "is corrupt and was skipped" |
| Structurally invalid | Not a JSON object, or missing/empty `id` | `null` / skipped | Yes — via `SessionFileException` |
| Future schema | `formatVersion` > current | `null` / skipped | Yes — via `SessionFileException` |
| Unreadable file | `FileSystemException` (permissions, races) | `null` / skipped | Yes — "could not be read" |
| Absent session | File does not exist | `null` | No |
| Atomic-write leftover | Path ends in `.tmp` (list only) | ignored | No |

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L92), [spec.md](specs/001-portable-browser-sessions/spec.md#L81-L81)

## The Decode Gate: A Single Choke Point

Every byte the store trusts passes through one private method, `_decode`, which functions as a validation pipeline. This is the architectural keystone: both `load` and `list` funnel through it, so the corruption-detection rules cannot drift between the single-session and bulk paths. The pipeline runs four ordered checks — JSON parse (implicit in `jsonDecode`), object-shape, version gate, then id presence — before delegating to `PortableSession.fromJson`. Each check throws a typed `SessionFileException` with a human-readable message, and the ordering matters: the version gate runs *before* the id check and before entity construction, so a forward-versioned file is rejected on version grounds alone without risking a partial deserialize.

```mermaid
flowchart TD
    A[readAsString] --> B{jsonDecode}
    B -- FormatException --> X[throw / caught upstream]
    B --> C{is Map String dynamic?}
    C -- no --> D[SessionFileException: not a JSON object]
    C -- yes --> E{formatVersion > current?}
    E -- yes --> F[SessionFileException: unsupported version]
    E -- no / absent --> G{id is non-empty String?}
    G -- no --> H[SessionFileException: no valid id]
    G -- yes --> I[PortableSession.fromJson]
    D --> X
    F --> X
    H --> X
    I --> J[return PortableSession]
```

The `formatVersion` comparison is the subtle part of the gate: it rejects only when `version is int && version > PortableSessionArtifact.version`. A file with **no** `formatVersion` (legacy) or a version **equal to or below** the current one passes through untouched. That "reject only the strictly-greater" rule is a forward-compatibility contract — the store refuses data it cannot possibly understand while remaining readable by older writers — and it is deliberately asymmetric with the import path, which demands exact equality.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L106-L123), [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L10-L11)

## Error Reporting Without Throwing: the `lastReadErrors` Contract

The port's contract is absolute: `load` returns `null` for "absent or unreadable (corrupt sessions report as not-found, never crash — FR-009)" and `list` skips corrupt entries "without affecting the rest." Because the API surface cannot throw, the store needs an out-of-band channel to make skips *observable* to operators — that channel is the public `lastReadErrors` list. Its lifecycle is disciplined: both `load` and `list` call `lastReadErrors.clear()` at their very start, so the list always reflects exactly the most recent read call and never accumulates stale entries across invocations. This makes it a per-call diagnostic, not a running log, which is the correct shape for a value the caller inspects immediately after a read.

The two read paths differ in message wording, and the difference is intentional. `load` reports against the caller-supplied `id` (`Session "old" is corrupt and was skipped.`), while `list` reports against the discovered file path (`Session file "<path>" is corrupt and was skipped.`) because it has no id until decode succeeds. Both catch the identical trio of exception types — `SessionFileException`, `FormatException`, `FileSystemException` — guaranteeing that a file which fails in bulk also fails identically in isolation, a property the tests exploit by asserting `list` skips a file *and* `load` of that same id returns `null`.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L21-L24), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L92), [session_port.dart](lib/src/domain/session/session_port.dart#L18-L26)

## Why the `.tmp` Filter Is a Read-Side Concern

The atomic-write scheme guarantees a crash leaves either the old file or an ignored `.tmp`, never a half-written `.json`. The read side completes that guarantee by filtering before decoding: `list` skips any path ending in `.tmp` and any path not ending in `.json` *before* the `try` block, so a truncated temp file never reaches `_decode` and therefore never registers as corruption. The test suite pins this precisely — a leftover `pending.json.tmp` yields a clean `lastReadErrors` (empty), whereas a truncated `.json` yields a reported skip. The extension filter is thus the read-side half of the atomicity contract, and the two halves are only correct together.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L65-L89), [portable_session_store_test.dart](test/portable_session_store_test.dart#L206-L223)

## Format Version Gating: Store vs Import Asymmetry

The package enforces version compatibility at two boundaries with two different policies, and understanding the contrast is essential to reasoning about forward migration. The **store** uses a *forward-tolerant* gate (`>` current → reject; absent/older → accept), because on-disk files must remain readable across package upgrades and by older writers. The **import** use case uses a *strict-equality* gate (`!= current → throw SessionUnsupportedVersionException`), because an artifact crossing a trust boundary must match the reader's schema exactly. The table below makes the divergence explicit.

| Dimension | Store read gate (`_decode`) | Import gate (`ImportSessionUseCase`) |
|-----------|-----------------------------|--------------------------------------|
| Comparison | `version > current` → reject | `version != current` → reject |
| Absent `formatVersion` | Tolerated (legacy) | N/A — artifact always carries it |
| Older version | Tolerated | Rejected |
| Newer version | Rejected (skipped, reported) | Rejected (throws) |
| Failure surface | `null` + `lastReadErrors` entry | `SessionUnsupportedVersionException` |
| Rationale | Cross-upgrade readability | Trust-boundary exactness |

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L39-L41), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L112-L117), [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L23-L25)

## Test Evidence Locking the Behavior

The fail-safe read contract is not aspirational — it is pinned by executable examples mapped to spec requirements. The store-level corruption test writes garbage bytes into one of three files and asserts the two good sessions survive while `lastReadErrors` names the bad one; the version test writes a `formatVersion: 999` file and asserts it is skipped, reported, and returns `null` on direct load; the atomicity test truncates a file mid-write and asserts the prior good save is untouched. Traceability from these behaviors back to FR-009 and SC-005 is recorded in the TDD test list.

| Behavior | Requirement | Test location |
|----------|-------------|---------------|
| Corrupt file skipped, others intact, error reported | FR-009 / SC-005 | `portable_session_store_test.dart::FR-009/SC-005` |
| `.tmp` leftover ignored, not reported | SC-005 | `portable_session_store_test.dart` (tmp test) |
| Missing `id` treated as corrupt | FR-009 | `portable_session_store_test.dart` (no-id test) |
| Unsupported `formatVersion` skipped + reported | FR-009 / U11 | `session_store_version_test.dart::U11` |
| Legacy file without version still loads | FR-009 / U12 | covered by U10/U11 load paths |
| Truncated file never read as half-session | SC-005 / A5 | `session_store_version_test.dart::A5` |

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L178-L235), [session_store_version_test.dart](test/session_store_version_test.dart#L60-L99), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L33-L33), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L66-L68)

## Where to Go Next

Having traced how the store survives bad data, the natural next steps are the write-side guarantee that makes corruption rare — [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) — and the transport-layer integrity model that applies the strict version gate plus SHA-256 checksums, covered in [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums). For the end-to-end behavior of moving sessions between stores, continue to [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution), and for the full mapping of which test file locks which behavior, see [Test Suite Map: Which Behaviors Each Test File Locks Down](21-test-suite-map-which-behaviors-each-test-file-locks-down).