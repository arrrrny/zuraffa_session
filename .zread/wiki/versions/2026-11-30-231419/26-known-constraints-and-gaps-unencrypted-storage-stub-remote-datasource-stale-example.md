This page is the honest ledger of the package's current limitations. It documents three deliberate or accidental gaps that an intermediate developer must understand before trusting the library in production: **session files are stored in plaintext**, the **generated remote datasource is an unimplemented stub**, and the **bundled example no longer compiles against the real API**. None of these are hidden defects — each is either an explicit deferral recorded in the spec or a scaffold artifact — but each carries a concrete consequence for how you integrate the package today.

## The Three Gaps at a Glance

The gaps are independent of one another and live in different layers of the architecture. The table below anchors each gap to its location, its root cause, and its practical impact, so you can decide which ones block your use case.

| Gap | Layer | Root Cause | Impact |
|-----|-------|-----------|--------|
| Unencrypted storage | Data / persistence | v1 scope deferral | Cookies & auth tokens readable on disk |
| Stub remote datasource | Generated data layer | `zfa` scaffold output | Remote methods throw `UnimplementedError` |
| Stale example | `example/` docs | API drift after refactor | Copy-paste example fails to compile |

The diagram below shows where each gap sits relative to the layers that *do* work, so the boundaries are unambiguous.

```mermaid
graph TD
    subgraph Works["Working Path (file-backed)"]
        SM["SessionManager facade"]
        SP["SessionPort"]
        FSS["FileSessionStore<br/>(plaintext JSON)"]
        FDS["PortableSessionFileDataSource"]
        REPO["DataPortableSessionRepository"]
        SM --> SP --> FSS
        REPO --> FDS --> FSS
    end
    subgraph Gap2["Gap: Stub Remote Datasource"]
        RDS["PortableSessionRemoteDataSource<br/>throws UnimplementedError"]
    end
    subgraph Gap3["Gap: Stale Example"]
        EX["example/README.md<br/>outdated API calls"]
    end
    FSS -.->|"Gap 1: no encryption"| ATREST["on-disk plaintext"]
    EX -.->|"references old API"| SM
```

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L44), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L1-L41), [example/README.md](example/README.md#L1-L28)

## Gap 1: Unencrypted Storage at Rest

The file-backed store serializes each session with `jsonEncode` and writes the resulting string directly to disk with no encryption, hashing, or key derivation step. The `save` method builds a plain map, embeds a `formatVersion`, encodes it, and renames the temp file into place — the commit point is a plaintext file. Any process or user with read access to the store directory can read every cookie value and DOM storage entry in the clear. This is not an oversight; the specification records it as an explicit v1 deferral, stating that at-rest encryption of sensitive auth cookies is postponed to avoid premature scope. The practical consequence is that the store must be treated as a **secret-bearing artifact**: it inherits whatever filesystem permissions and OS-level protection you place around its directory.

It is important to separate **integrity** from **confidentiality** here. The transport artifact layer does carry a SHA-256 `checksum` over the canonical session JSON, but that hash protects against tampering and corruption during export/import — it provides no confidentiality whatsoever. A checksum lets a reader *detect* modification; it never *hides* the contents. Do not mistake the presence of a checksum for encryption.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L44), [spec.md](specs/001-portable-browser-sessions/spec.md#L128-L128), [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L20-L24)

## Gap 2: The Stub Remote Datasource

The generated `PortableSessionRemoteDataSource` is a scaffold stub: every one of its five CRUD methods — `get`, `getList`, `create`, `update`, and `delete` — throws `UnimplementedError` with a "Implement remote ..." message. It is marked `GENERATED - DO NOT EDIT`, meaning it is emitted verbatim by the `zfa` CLI and is not intended to be filled in by hand. The generated DI registration wires this stub as a lazy singleton, so if an application relies on the default `setupDependencies` path, any repository call routed through the remote datasource will throw at runtime.

The working alternative already exists and is the one the package actually uses. `PortableSessionFileDataSource` implements the same generated `PortableSessionDataSource` interface but delegates to the `FileSessionStore`, translating query, pagination, create, update, and delete onto the file store. The `registerSessionDependencies` composition root deliberately bypasses the stub: it registers the file-backed datasource and points the generated `DataPortableSessionRepository` at it, so both the `SessionPort` surface and the generated repository/usecase surface share one store. The stub therefore remains as an inert scaffold artifact — present, registered by the *generated* setup, but never on the path taken by the intended entry point.

Sources: [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L1-L41), [portable_session_remote_datasource_di.dart](lib/src/di/datasources/portable_session_remote_datasource_di.dart#L6-L10), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L15-L69), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49)

## Gap 3: The Stale Example

The bundled `example/README.md` has drifted out of sync with the actual API and will not compile if copied verbatim. The mismatches are concrete and multiple, as the comparison table shows.

| Example call (stale) | Real API (current) | Why it breaks |
|----------------------|--------------------|---------------|
| `FileSessionStore('session.json')` | `FileSessionStore(Directory(...))` | Constructor takes a `Directory storeDir`, not a `String` file path |
| `SessionManager(store: store)` | `SessionManager(port: ...)` | Named parameter is `port:`, not `store:` |
| `manager.addCookie(CookieEntry(...))` | `manager.save(PortableSession(...))` | `SessionManager` exposes no `addCookie` method |
| `ExportSessionUseCase(manager)()` | `ExportSessionUseCase(port).call(id)` | Use case takes a `SessionPort` and requires a session `id` |
| `ImportSessionUseCase(manager)(artifact)` | `ImportSessionUseCase(port, validator)(artifact)` | Constructor needs both a port and a validator |
| `SessionValidator.validate(cookie: myCookie)` | `SessionValidator().validate(session)` | `validate` takes a `PortableSession`, not a `cookie:` named arg |

The authoritative, compiling usage lives in the package's own documentation and DI barrel, which correctly show `registerSessionDependencies(getIt, storeDir: Directory(...))` followed by resolving `SessionManager` from the service locator. When you need a working snippet, prefer those over the example file. The example should be treated as illustrative intent, not as a runnable reference, until it is regenerated against the current signatures.

Sources: [example/README.md](example/README.md#L8-L28), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L26-L26), [session_manager.dart](lib/src/domain/session/session_manager.dart#L20-L27), [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L18-L27), [session_validator.dart](lib/src/domain/validation/session_validator.dart#L37-L37), [session_di.dart](lib/src/di/session/session_di.dart#L22-L29)

## Working Safely Within These Constraints

None of these gaps block the core save/restore/export/import flows, because the file-backed path is complete and tested. The mitigation strategy is straightforward: rely on `registerSessionDependencies` (never the generated remote setup), guard the store directory with OS-level permissions since its contents are plaintext, and copy usage patterns from the DI barrel and README rather than the stale example. The following diagram summarizes the decision an integrator should make.

```mermaid
flowchart TD
    START["Integrating zuraffa_session"] --> Q1{"Using remote<br/>datasource?"}
    Q1 -->|"Yes"| STOP1["Will throw<br/>UnimplementedError"]
    Q1 -->|"No, use registerSessionDependencies"| OK1["File-backed path works"]
    OK1 --> Q2{"Store dir<br/>protected?"}
    Q2 -->|"No"| RISK["Cookies readable<br/>in plaintext"]
    Q2 -->|"Yes, OS permissions set"| SAFE["Acceptable for v1"]
    SAFE --> Q3{"Copying example<br/>verbatim?"}
    Q3 -->|"Yes"| STOP2["Compile errors<br/>(stale API)"]
    Q3 -->|"No, use README/DI barrel"| DONE["Working integration"]
```

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49), [spec.md](specs/001-portable-browser-sessions/spec.md#L128-L128), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L11-L37)

## Where to Go Next

To understand the parts of the system these gaps do *not* affect, continue with the pages that document the working surfaces. For the persistence mechanics that make the file store robust despite being unencrypted, read [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating). For how the generated stub is bypassed in favor of the real adapter, see [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store) and [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring). For a correct, runnable usage sequence to substitute for the stale example, follow [Quick Start: Installing the Package and Running Your First Session](2-quick-start-installing-the-package-and-running-your-first-session) and [Saving, Restoring, Listing and Deleting Sessions Across Restarts](3-saving-restoring-listing-and-deleting-sessions-across-restarts).