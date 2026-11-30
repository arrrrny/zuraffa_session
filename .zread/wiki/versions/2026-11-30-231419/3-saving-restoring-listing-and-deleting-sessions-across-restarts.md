This page is your first hands-on loop with `zuraffa_session`: create a session, save it to a relocatable store, restart your app (or create a fresh store instance), then load, list, and delete it. By the end you will understand why sessions survive restarts and what happens when files are missing, corrupt, or partially written.

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L1-L17) [README.md](README.md#L14-L18)

## What You Need Before Starting
You need Dart SDK `^3.11.0` and the package dependencies already declared by `zuraffa_session` (`zuraffa`, `zorphy_annotation`, `json_annotation`, and `crypto`). For a quick script or test, you can instantiate `FileSessionStore` directly; for app-style wiring, register the stack with `registerSessionDependencies` and resolve `SessionPort` or `SessionManager` from GetIt. The store directory is just a path you choose: if two consumers point at the same directory, they see the same sessions.

Sources: [pubspec.yaml](pubspec.yaml#L6-L13) [session_di.dart](lib/src/di/session/session_di.dart#L13-L33)

## The Restart-Safe Lifecycle at a Glance
The mental model is simple: `save` writes one JSON file per session under `<storeDir>/sessions/`, and every later `load`, `list`, or `delete` reads from that same directory. A “restart” in the tests is simulated by constructing a brand-new `FileSessionStore` (or `SessionManager`) over the same directory, which proves persistence is file-based rather than memory-based.

```mermaid
flowchart TD
    A[Create PortableSession] --> B[save: validate + normalize]
    B --> C[Write sessions/id.json atomically]
    C --> D[Restart or new consumer]
    D --> E[load by id]
    D --> F[list all readable sessions]
    D --> G[delete by id]
    E --> H[PortableSession or null]
    F --> I[Sorted by updatedAt ascending]
    G --> J[true if removed, false if absent]
```

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L8-L44) [portable_session_store_test.dart](test/portable_session_store_test.dart#L66-L103)

## Step 1: Build a Session Value
A `PortableSession` is a self-contained bundle of metadata (`id`, `name`, `origin`, timestamps), cookies, and DOM storage entries. In beginner terms: `id` is the filename key, `origin` is the site this session belongs to, `cookies` carry cookie name/value/domain/path/flags, and `storage` carries key/value/area/origin pairs for `localStorage` or `sessionStorage`.

| Field | Meaning | Example |
|---|---|---|
| `id` | Stable key used for the file name and later `load`/`delete` | `browser-a` |
| `name` | Human label shown in listings | `Account A` |
| `origin` | Target site origin | `https://app.example.com` |
| `createdAt` / `updatedAt` | Epoch milliseconds used for metadata and list ordering | `1000` / `2000` |
| `cookies` | Cookie entries with `secure` / `httpOnly` flags | `CookieEntry(...)` |
| `storage` | DOM storage entries constrained to known areas | `StorageEntry(...)` |

Sources: [portable_session.dart](lib/src/domain/entities/portable_session/portable_session.dart#L11-L21) [cookie_entry.dart](lib/src/domain/entities/cookie_entry/cookie_entry.dart#L9-L19) [storage_entry.dart](lib/src/domain/entities/storage_entry/storage_entry.dart#L9-L16)

## Step 2: Save and Restart
When you call `manager.save(session)`, the manager first validates and normalizes the session, then the store writes atomically: it creates the `sessions/` directory if needed, writes to `id.json.tmp`, flushes, and renames to `id.json`. The rename is the commit point, so an interrupted save leaves either the old file or an ignored `.tmp`, never a half-written session. Saving again with the same `id` overwrites the previous file, so there is only one copy per id.

```dart
final manager = SessionManager(port: FileSessionStore(storeDir));
await manager.save(session);

// Simulated restart: new manager + new store over the same directory.
final revived = SessionManager(port: FileSessionStore(storeDir));
final restored = await revived.load('browser-a');
```

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L29-L35) [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L44) [session_manager_test.dart](test/session_manager_test.dart#L62-L71)

## Step 3: Restore One Session
`load(id)` returns the saved `PortableSession`, or `null` when the id is absent or unreadable. Corrupt sessions never throw from the public API: decode failures, unsupported format versions, and filesystem read errors are recorded in `lastReadErrors` and surfaced as `null`. This is the fail-safe behavior that keeps one bad file from taking down your whole session list.

| Situation | `load` result | What to do |
|---|---|---|
| File exists and is valid | `PortableSession` | Use it to rehydrate your webview |
| File does not exist | `null` | Treat as “no session yet” |
| File is corrupt JSON or missing id | `null` + `lastReadErrors` entry | Log/report and continue |
| File has newer `formatVersion` | `null` + `lastReadErrors` entry | Upgrade package or migrate file |

Sources: [session_port.dart](lib/src/domain/session/session_port.dart#L17-L21) [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L63) [portable_session_store_test.dart](test/portable_session_store_test.dart#L178-L204)

## Step 4: List Sessions and Read Metadata
`list()` returns every readable saved session and sorts them by `updatedAt` ascending. The store ignores `.tmp` leftovers and non-JSON files, and it skips corrupt files while recording them in `lastReadErrors`. An empty or missing `sessions/` directory returns an empty list, not an error, so first-run behavior is predictable.

| Operation | Empty store behavior | Corrupt-file behavior |
|---|---|---|
| `list()` | `[]` | Skips bad file, returns the rest |
| `load(id)` | `null` | `null` + error recorded |
| `delete(id)` | `false` | Not applicable |

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L65-L92) [portable_session_store_test.dart](test/portable_session_store_test.dart#L99-L103) [session_manager_test.dart](test/session_manager_test.dart#L74-L85)

## Step 5: Delete and Verify Removal
`delete(id)` removes the session file and returns `true` only if a file was actually deleted. If the id is already gone, or deletion fails with a filesystem error, it returns `false`. After deletion, `load(id)` returns `null` and `list()` no longer includes that session.

| Before delete | Call | After delete |
|---|---|---|
| `browser-a` exists | `delete('browser-a')` → `true` | `load('browser-a')` → `null` |
| `browser-a` already absent | `delete('browser-a')` → `false` | No change |

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L94-L104) [portable_session_store_test.dart](test/portable_session_store_test.dart#L237-L260)

## Before and After: What Changes Across a Restart
| Aspect | Before restart | After restart |
|---|---|---|
| In-memory store object | Original `FileSessionStore` | Brand-new `FileSessionStore` at same path |
| Session data | Saved to `sessions/id.json` | Loaded from that same file |
| Listing order | Sorted by `updatedAt` | Same sort order |
| Error reporting | `lastReadErrors` from last read | Fresh `lastReadErrors` per read call |

Sources: [portable_session_store_test.dart](test/portable_session_store_test.dart#L66-L97) [file_session_store.dart](lib/src/data/session/file_session_store.dart#L21-L24)

## Troubleshooting This Workflow
| Symptom | Likely cause | Resolution |
|---|---|---|
| `load` returns `null` right after save | Wrong `storeDir` or id mismatch | Confirm same directory and exact id |
| `list()` is empty after restart | Store path changed or directory moved | Point consumer at same path, or relocate whole directory |
| One session missing from `list()` | Corrupt or unsupported file | Check `store.lastReadErrors` |
| `delete` returns `false` | Already deleted or filesystem error | Verify file existence and permissions |
| Save throws `SessionValidationException` | Empty id/name/origin or invalid storage area | Fix fields; validator lists all errors |

Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L36-L94) [file_session_store.dart](lib/src/data/session/file_session_store.dart#L106-L123) [portable_session_store_test.dart](test/portable_session_store_test.dart#L164-L175)

## Where to Go Next
If you want the full constructor-level DI setup and generated-vs-hand-written boundary, continue with [Registering the Session Stack with Dependency Injection](5-registering-the-session-stack-with-dependency-injection). For moving sessions between machines as checksummed artifacts, read [Exporting and Importing Transportable Session Artifacts](4-exporting-and-importing-transportable-session-artifacts). To understand why one JSON file per session matters, see [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating).