The `FileSessionStore` is the concrete implementation of the technology-agnostic `SessionPort`, and it is the only place in the package that touches the filesystem. Its design rests on three commitments: **one session equals one JSON file**, **every write commits through a temporary file plus a rename**, and **a bad file degrades only itself**. This page dissects the on-disk layout, the write protocol, the read-side filtering rules and the format-version gate, then shows how the store is constructed and injected. Failure semantics and version gating are covered only to the extent needed to explain the file layout; the deeper treatment lives in [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating).

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L8-L30), [session_port.dart](lib/src/domain/session/session_port.dart#L3-L31)

## Layout: a Store Directory, a `sessions/` Subdirectory, One File per Id
The store is constructed from a single `Directory storeDir`, and derives everything else from it. The public getter `sessionsDirectory` resolves to `<storeDir>/sessions`, while the private `_fileFor(id)` maps a session id to `<storeDir>/sessions/<id>.json`. That one-line mapping is the whole addressing scheme: there is no index, no manifest and no database — the directory listing *is* the index, and the filename *is* the primary key. Because a session is nothing more than a plain file under a relocatable directory, the entire store can be moved or shared by pointing another consumer at the same path, which is precisely the portability requirement the spec calls out (FR-006/FR-008).

```mermaid
graph TD
    A["storeDir (any path)"] --> B["sessions/"]
    B --> C["s1.json — a complete session"]
    B --> D["browser-a.json"]
    B --> E["pending.json.tmp — ignored leftover"]
    C --> F["{ id, name, origin, createdAt, updatedAt, cookies[], storage[], formatVersion }"]
```

The file body is the JSON encoding of `PortableSession.toJson()` with one extra key injected at save time: `formatVersion`. The entity itself is Zorphy-generated and exposes `id`, `name`, `origin`, `createdAt`, `updatedAt`, `cookies` and `storage`, so the persisted object is fully self-describing and has no external dependencies.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L18-L30), [portable_session.dart](lib/src/domain/entities/portable_session/portable_session.dart#L12-L22)

## The Write Protocol: Temp File, Flush, Rename
`save` is where the atomicity guarantee is manufactured, and it is worth reading line by line because the ordering is the contract. First the `sessions/` directory is created recursively, so a first-ever save into a non-existent path just works. Then the target path and a sibling temp path (`<target>.tmp`) are computed. The session is serialized, `formatVersion` is stamped in from `PortableSessionArtifact.version`, and the JSON string is written to the temp file with `flush: true` so bytes are pushed out before the rename. Finally `tmp.rename(target.path)` performs the commit — the rename is the single atomic step that makes the new session visible.

| Step | Call | Why it matters |
| --- | --- | --- |
| 1 | `sessionsDirectory.create(recursive: true)` | Bootstraps the store path on first save |
| 2 | `tmp = File('${target.path}.tmp')` | Writes never touch the live file directly |
| 3 | `map['formatVersion'] = ...version` | Embeds the schema version for future readers (FR-011) |
| 4 | `tmp.writeAsString(json, flush: true)` | Flushes bytes before the commit point |
| 5 | `tmp.rename(target.path)` | The atomic commit: old-or-new, never half |

The consequence of this ordering is the crash story: a process killed between steps 4 and 5 leaves either the previous session untouched or a stray `.tmp` file — never a truncated `.json`. Overwriting an existing id is just a save against the same target, so a re-save keeps exactly one copy while replacing its contents.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L44), [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L9-L11)

## Reading and Listing: Filter First, Decode Second
`load(id)` clears `lastReadErrors`, returns `null` immediately when the file is absent, and otherwise delegates to `_decode`, converting any `SessionFileException`, `FormatException` or `FileSystemException` into an entry on `lastReadErrors` plus a `null` result — the port never throws on bad data. `list()` applies the same philosophy to the whole directory: it walks `sessionsDirectory.list()`, ignores anything that is not a `File`, skips every path ending in `.tmp` (the atomic-write leftovers) and every path that is not `.json`, decodes each survivor, and records-and-skips the ones that fail. Survivors are returned sorted by `updatedAt` ascending, giving callers a deterministic, oldest-first ordering.

```mermaid
flowchart LR
    A["list()"] --> B{"entity is File?"}
    B -- no --> Z["skip"]
    B -- yes --> C{"ends with .tmp?"}
    C -- yes --> Z
    C -- no --> D{"ends with .json?"}
    D -- no --> Z
    D -- yes --> E["_decode(readAsString)"]
    E -- ok --> F["add to results"]
    E -- SessionFileException / FormatException / FileSystemException --> G["record in lastReadErrors, skip"]
    F --> H["sort by updatedAt asc"]
```

Two filters are doing real work here rather than being defensive decoration. The `.tmp` skip is what makes an interrupted save invisible and, importantly, *not* reported as corruption — the leftover is expected noise, not an error. The `.json` gate keeps unrelated files that happen to live in the directory from being treated as sessions.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L92)

## `_decode` and the Format-Version Gate
All decoding funnels through the private `_decode`, which is the single choke point for structural validation. It rejects a body that is not a JSON object, then reads `formatVersion`: if it is an `int` strictly greater than `PortableSessionArtifact.version` the file is rejected as an unsupported future format, while an absent version is tolerated as legacy. It then requires a non-empty string `id` before handing the map to `PortableSession.fromJson`. Each of these rejections raises `SessionFileException`, which the callers above translate into a skip plus a reported error — this is the mechanism that keeps a single bad or future-versioned file from taking down a listing.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L106-L133), [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L10-L15)

## Wiring: One Store, Two Surfaces
The store is registered as a lazy singleton in `registerSessionDependencies`, and the same instance is exposed through three registrations: the concrete `FileSessionStore`, the `SessionPort` it satisfies, and the `PortableSessionFileDataSource` adapter that lets the generated repository/usecase stack speak to the very same files. That is why both the hand-written port surface and the generated CRUD surface stay consistent — they are two views over one `FileSessionStore` rooted at one `storeDir`. The adapter itself is a thin translation layer (`create` calls `store.save`, `update` loads-then-saves, `delete` calls `store.delete`), and its shape previews how the future generic Zuraffa Session interface will be bridged.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L7-L68)

## Behavior Locked Down by Tests
The guarantees above are not aspirational; they are pinned by executable specs. Restart portability, cross-consumer and cross-path portability, and the CRUD-through-the-port contract are exercised in the store test, including the two atomicity cases: a leftover `pending.json.tmp` is ignored *without* being reported as corruption, and a session file missing its `id` is treated as corrupt. The version test adds the round-trip, the `formatVersion: 999` skip, and an `atomic_under_crash` case where a truncated `half.json` never surfaces as a half-session while the prior good session survives.

| Behavior | Test evidence |
| --- | --- |
| Save → fresh store instance → exact restore | `US1 — persist and restore across restarts` |
| Second consumer / relocated path sees same sessions | `US3 — portability across consumers and paths` |
| `.tmp` leftover ignored, not reported | `a half-written temp file ... is ignored` |
| Missing `id` treated as corrupt | `a session file missing its id ...` |
| Future `formatVersion` skipped | `U11 — unsupported formatVersion is skipped` |
| Truncated file never read as half-session | `A5 — atomicity under crash` |

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L66-L261), [session_store_version_test.dart](test/session_store_version_test.dart#L49-L99)

## Where to Go Next
The read-side error channel and the full version-gating rationale are expanded in [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating). For the shape of the data being written, see [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry). To see how the generated datasource contract is satisfied by this store, continue to [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store), and for the registration path that constructs it, see [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring).