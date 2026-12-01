This page takes you from an empty Dart project to a persisted, reloadable browser session in a handful of minutes. It covers only the essential path: adding the dependency, registering the session stack, constructing one `PortableSession`, and saving then reloading it. Everything here is verified against the shipped source; deeper mechanics (file layout, artifact integrity, validation rules, dependency-injection wiring) are deferred to their dedicated pages and linked at the end.

`zuraffa_session` is a standalone Dart package that models a browser session as a self-contained unit of **cookies plus DOM storage** that persists to a relocatable directory and reloads into a webview for a specific site. You program against one small contract — `save`, `load`, `list`, `delete` — with no browser or filesystem internals leaking into your code.
Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L1-L18), [session_port.dart](lib/src/domain/session/session_port.dart#L3-L10)

## Prerequisites

The package targets a modern Dart SDK and needs one writable directory to act as the session store. There is no native build step, no code generation required to *consume* the package (the generated files ship pre-built in `lib/`), and no external services.

| Requirement | Value | Notes |
|---|---|---|
| Dart SDK | `^3.11.0` | Declared in the package environment constraint |
| Package name | `zuraffa_session` | Latest version `7.6.1` |
| Core dependency | `zuraffa: ^7.6.1` | Pulled transitively; you rarely declare it yourself |
| Store location | any writable `Directory` | Created on first save if missing |

Sources: [pubspec.yaml](pubspec.yaml#L1-L13)

## Step 1 — Add the dependency

Add `zuraffa_session` to your app's `pubspec.yaml` under `dependencies`, then run `dart pub get`. The package resolves a small, focused dependency set — `crypto` for integrity hashing, `json_annotation`/`zorphy_annotation` for the generated serialization, and `zuraffa` for the shared clean-architecture primitives.

```yaml
dependencies:
  zuraffa_session: ^7.6.1
```

| Transitive dependency | Version | Purpose |
|---|---|---|
| `zuraffa` | `^7.6.1` | Shared ecosystem primitives |
| `crypto` | `^3.0.7` | SHA-256 integrity for transport artifacts |
| `json_annotation` | `^4.12.0` | JSON serialization annotations |
| `zorphy_annotation` | `^2.5.1` | Entity code-generation annotations |

Sources: [pubspec.yaml](pubspec.yaml#L9-L13)

## Step 2 — See the shape of what you'll build

Everything you need is re-exported from a single library entry point, so one import gives you the port, the entities, the facade, the store, and the DI helper. The diagram below shows the minimal first-session flow: register the stack once, resolve the contract, then save and reload.

```mermaid
flowchart TD
    A[Import zuraffa_session.dart] --> B[registerSessionDependencies<br/>getIt, storeDir]
    B --> C[getIt SessionPort]
    C --> D[Build PortableSession<br/>cookies + storage]
    D --> E[port.save session]
    E --> F[port.load id]
    F --> G[PortableSession restored]
```

The public surface is deliberately small. `SessionPort` is the technology-agnostic contract; `SessionManager` is an optional facade that adds validation and export/import on top of the same port; `FileSessionStore` is the concrete file-backed implementation; and `registerSessionDependencies` wires them all onto `GetIt` in one call.

| Export | Role in your first session |
|---|---|
| `SessionPort` | The contract you call: `save` / `load` / `list` / `delete` |
| `SessionManager` | Optional facade adding validation + `export` / `import` |
| `PortableSession`, `CookieEntry`, `StorageEntry` | The data you construct and persist |
| `FileSessionStore` | The default file-backed `SessionPort` |
| `registerSessionDependencies` | One-call DI wiring onto `GetIt` |

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L20-L45)

## Step 3 — Register the session stack

Call `registerSessionDependencies` once at startup, passing your `GetIt` instance and the directory that should hold sessions. The helper registers the store, the port, the repository, the manager, and all generated use cases so both the port surface and the generated surface share one store. It is a synchronous `void` function — no `await` is needed.

```dart
import 'dart:io';
import 'package:get_it/get_it.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

final getIt = GetIt.instance;
registerSessionDependencies(
  getIt,
  storeDir: Directory('/path/to/session-store'),
);
```

The store directory is **relocatable**: point a second consumer at the same path and it sees the same sessions. The directory (and its `sessions/` subdirectory) is created automatically on the first save, so it need not exist beforehand.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49)

## Step 4 — Build your first PortableSession

A session is a plain value object. Every constructor parameter is a named `required` argument except `CookieEntry.expiresAt`, which is nullable. Timestamps are integer **milliseconds since epoch**.

```dart
final session = PortableSession(
  id: 'browser-a',
  name: 'Account A',
  origin: 'https://app.example.com',
  createdAt: DateTime.now().millisecondsSinceEpoch,
  updatedAt: DateTime.now().millisecondsSinceEpoch,
  cookies: [
    CookieEntry(
      name: 'sid', value: 'abc123', domain: '.example.com',
      path: '/', secure: true, httpOnly: false,
    ),
  ],
  storage: [
    StorageEntry(
      key: 'auth', value: 'token',
      area: 'localStorage', origin: 'https://app.example.com',
    ),
  ],
);
```

**`PortableSession` fields**

| Field | Type | Required | Meaning |
|---|---|---|---|
| `id` | `String` | yes | Unique id; also the on-disk filename |
| `name` | `String` | yes | Human-readable label |
| `origin` | `String` | yes | Target site origin, e.g. `https://app.example.com` |
| `createdAt` | `int` | yes | Creation time, epoch milliseconds |
| `updatedAt` | `int` | yes | Last-save time, epoch milliseconds |
| `cookies` | `List<CookieEntry>` | yes | Cookies to persist |
| `storage` | `List<StorageEntry>` | yes | DOM storage entries to persist |

**`CookieEntry` fields**

| Field | Type | Required | Notes |
|---|---|---|---|
| `name` | `String` | yes | Must be non-empty |
| `value` | `String` | yes | Cookie value |
| `domain` | `String` | yes | Must be non-empty |
| `path` | `String` | yes | Empty is normalized to `/` on save |
| `expiresAt` | `int?` | no | Epoch ms; `null` = session cookie |
| `secure` | `bool` | yes | Secure flag |
| `httpOnly` | `bool` | yes | HttpOnly flag |

**`StorageEntry` fields**

| Field | Type | Required | Notes |
|---|---|---|---|
| `key` | `String` | yes | Must be non-empty |
| `value` | `String` | yes | Stored value |
| `area` | `String` | yes | `localStorage` or `sessionStorage` (casing normalized) |
| `origin` | `String` | yes | Must be non-empty |

Sources: [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L12-L21), [cookie_entry.zorphy.dart](lib/src/domain/entities/cookie_entry/cookie_entry.zorphy.dart#L12-L21), [storage_entry.zorphy.dart](lib/src/domain/entities/storage_entry/storage_entry.zorphy.dart#L12-L18)

## Step 5 — Save, then reload

Resolve the port from `GetIt` and call `save`. Reloading is a single `load(id)` that returns the session, or `null` if it is absent or unreadable — a corrupt file never throws. `list()` returns every readable session and `delete(id)` removes one and reports whether anything was removed.

```dart
final sessions = getIt<SessionPort>();

await sessions.save(session);              // persists to <storeDir>/sessions/browser-a.json
final restored = await sessions.load('browser-a');   // PortableSession? (null if absent)
final all = await sessions.list();         // every readable session
await sessions.delete('browser-a');        // true if a session was removed
```

| Call | Returns | Behavior |
|---|---|---|
| `save(session)` | `Future<void>` | Validates + normalizes, then writes atomically |
| `load(id)` | `Future<PortableSession?>` | `null` when absent or corrupt; never throws on bad data |
| `list()` | `Future<List<PortableSession>>` | Readable sessions, sorted by `updatedAt` |
| `delete(id)` | `Future<bool>` | `true` if a session was removed |

Sources: [session_port.dart](lib/src/domain/session/session_port.dart#L10-L31), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L104)

## Alternative — skip GetIt entirely

If you prefer the smallest possible setup with no service locator, construct the facade directly over a file store. This is exactly how the package's own tests bootstrap a manager, and it exposes the same `save`/`load`/`list`/`delete` surface plus `export`/`import`.

```dart
final manager = SessionManager(port: FileSessionStore(Directory('/path/to/store')));
await manager.save(session);
final restored = await manager.load('browser-a');
```

The `SessionManager` constructor takes a required `port` and an optional `validator` (a default `SessionValidator` is created for you). The direct `FileSessionStore(storeDir)` constructor takes the root directory positionally.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L47), [session_manager_test.dart](test/session_manager_test.dart#L11-L15)

## What lands on disk

On your first save, the store creates `<storeDir>/sessions/` and writes one JSON file per session named `<id>.json`. Writes are atomic — a temporary file is written and renamed into place, so an interrupted write never leaves a half-written session. This is why a session folder is copyable and relocatable: each file is a complete, self-contained unit.

```
/path/to/session-store/
└── sessions/
    └── browser-a.json
```

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L26-L44)

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `SessionValidationException` on `save` | Empty `id`/`name`/`origin`, empty cookie `name`/`domain`, empty storage `key`/`origin`, or an unknown `area` | Fill the required fields; use `localStorage`/`sessionStorage` |
| `load(id)` returns `null` right after saving | Wrong `id`, or the file was skipped as corrupt | Confirm the id; inspect the store's read errors |
| `list()` omits a session you expected | That file is corrupt and was skipped (others stay intact) | Check the reported read errors; the file is not loaded |
| `unsupported session format version` | The file was written by a newer package version | Use a package version that matches the file's `formatVersion` |
| Store directory not found | Pointing at a path that cannot be created/written | Use a writable directory; it is created on first save |

Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L19-L94), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L123)

## Next steps

You now have a session saved and reloaded. Continue with the hands-on walkthroughs and the conceptual deep dives:

- [Saving, Restoring, Listing and Deleting Sessions Across Restarts](3-saving-restoring-listing-and-deleting-sessions-across-restarts) — the full CRUD lifecycle in depth.
- [Exporting and Importing Transportable Session Artifacts](4-exporting-and-importing-transportable-session-artifacts) — move sessions across consumers and machines.
- [Registering the Session Stack with Dependency Injection](5-registering-the-session-stack-with-dependency-injection) — what `registerSessionDependencies` wires and why.
- [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry) — every field and its semantics.
- [Validation and Normalization Rules for Saves and Imports](17-validation-and-normalization-rules-for-saves-and-imports) — the exact rules behind the defaults you saw here.
- [Overview: Portable Browser Sessions for the Zuraffa Ecosystem](1-overview-portable-browser-sessions-for-the-zuraffa-ecosystem) — the big picture if you want more context first.