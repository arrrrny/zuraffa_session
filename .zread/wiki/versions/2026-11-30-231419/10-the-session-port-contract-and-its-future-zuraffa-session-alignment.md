This page explains the single most important architectural decision in `zuraffa_session`: the **`SessionPort`** abstraction. It is the technology-agnostic contract that every consumer programs against, and it is deliberately shaped to become *one adapter* of a future generic Zuraffa Session interface rather than a fork that must be rewritten. We will examine the contract's exact surface, who depends on it, how the file store satisfies it today, and the design constraints that keep the future alignment path open. This is a conceptual deep dive; for the concrete file layout see [Repository Layout, Generated Code and Daily Build Commands](6-repository-layout-generated-code-and-daily-build-commands), and for the runtime wiring see [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring).

## The Port as the Only Consumer Surface

The `SessionPort` is an `abstract class` declaring exactly four operations — `save`, `load`, `list`, and `delete` — over the `PortableSession` entity. Its doc comment states the intent precisely: consumers program *exclusively* against this port with no browser or filesystem internals exposed, and "when Zuraffa ships its own generic Session interface, this port becomes one adapter of it rather than a rewrite." This is the concrete realization of functional requirement **FR-007** and success criterion **SC-004**, which together mandate that 100% of save/load/list/delete operations are reachable through a general Session abstraction independent of browser internals.

Sources: [session_port.dart](lib/src/domain/session/session_port.dart#L1-L10), [spec.md](specs/001-portable-browser-sessions/spec.md#L97-L97)

The contract's smallness is intentional. Each method carries a precise behavioral contract that the implementation must honor, and these semantics — not the storage mechanism — are what a future Zuraffa interface would need to mirror. The table below summarizes the four operations and the guarantees attached to each.

| Method | Signature | Contract guarantee | Spec anchor |
|--------|-----------|--------------------|-------------|
| `save` | `Future<void> save(PortableSession session)` | Self-contained, relocatable unit; atomic write (crash leaves old session or ignored `.tmp`, never half-written) | FR-007 |
| `load` | `Future<PortableSession?> load(String id)` | Returns `null` when absent **or** unreadable; corrupt sessions report as not-found, never crash | FR-009 |
| `list` | `Future<List<PortableSession>> list()` | Every readable session (id, name, origin, updatedAt); corrupt sessions skipped without affecting the rest | FR-005 |
| `delete` | `Future<bool> delete(String id)` | Frees persisted data; returns whether a session was removed | FR-011 |

Sources: [session_port.dart](lib/src/domain/session/session_port.dart#L11-L31), [spec.md](specs/001-portable-browser-sessions/spec.md#L95-L101)

## Who Depends on the Port

The port sits at the center of a small dependency graph. Three consumer-facing components hold a `SessionPort` reference, and none of them know whether the backing store is a file, a database, or a future Zuraffa implementation. The `SessionManager` is the high-level facade; the `ExportSessionUseCase` and `ImportSessionUseCase` are the transport use cases. The diagram below shows the direction of dependency — everything points *toward* the abstraction, never toward a concrete store.

```mermaid
classDiagram
    class SessionPort {
        <<abstract contract>>
        +save(PortableSession) Future~void~
        +load(String) Future~PortableSession~
        +list() Future~List~PortableSession~~
        +delete(String) Future~bool~
    }
    class SessionManager {
        -SessionPort _port
        -SessionValidator _validator
        +save() +load() +list() +delete()
        +export() +import()
    }
    class ExportSessionUseCase {
        -SessionPort _port
        +call(String)
    }
    class ImportSessionUseCase {
        -SessionPort _port
        +call(PortableSessionArtifact)
    }
    class FileSessionStore {
        +storeDir
        +lastReadErrors
    }
    SessionManager --> SessionPort : delegates
    ExportSessionUseCase --> SessionPort : load
    ImportSessionUseCase --> SessionPort : load / save
    FileSessionStore ..|> SessionPort : implements today
```

The `SessionManager` wraps the port and the two transport use cases behind a single object reachable from one initialization call, adding validation/normalization on `save` and integrity re-verification on `import` while delegating the raw persistence to the port. Crucially, the transport use cases are constructed *from* the port itself (`ExportSessionUseCase(port)`, `ImportSessionUseCase(port, validator)`), so they inherit whatever implementation the composition root supplies — the file store today, a Zuraffa adapter tomorrow, with no change to their code.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L27), [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L15-L27), [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L14-L18)

## The Current Adapter: FileSessionStore

Today the port is satisfied by exactly one implementation: `FileSessionStore implements SessionPort`. It persists each session as one JSON file under `<storeDir>/sessions/<id>.json`, making every session a self-contained, copyable, relocatable unit that any consumer sharing the package and store path can read. The class doc comment reinforces the design intent — it is *a* file-backed `SessionPort`, not *the* definition of session behavior. This separation is what makes the future swap a drop-in rather than a rewrite.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L8-L30)

The store also demonstrates that the port's fail-safe semantics are honored at the implementation boundary, not pushed onto consumers. `load` clears and populates `lastReadErrors` and returns `null` on any `SessionFileException`, `FormatException`, or `FileSystemException`; `list` skips corrupt files while continuing to enumerate the rest and sorts by `updatedAt`. Because these guarantees live behind the port, a future Zuraffa-backed adapter must reproduce the *same observable behavior* — corrupt-as-not-found, skip-and-report — to remain a faithful implementation of the contract.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L92)

## The Alignment Thesis: Adapter, Not Rewrite

The alignment with a future Zuraffa Session package is not aspirational prose — it is a first-class user story (**US4**, priority P3) with its own acceptance scenarios. The spec states that Zuraffa will eventually ship its own generic, non-browser Session package, and that this package "defines its browser-session capabilities behind a Session abstraction that maps onto that future interface, so when it lands, `zuraffa_session` becomes one adapter rather than a rewrite." The independent test is that a consumer coding against the general Session port can drive the browser-session implementation without referencing browser internals.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L64-L75)

The acceptance scenarios make the future migration concrete and testable. The table below contrasts the two scenarios and their implications for the port's design.

| Acceptance scenario | What it requires of the port today | Why it matters for alignment |
|---------------------|-------------------------------------|------------------------------|
| Given the general Session port, when the browser-session implementation is registered, then save/load/list/delete work through the port only | The port must be the sole surface; no browser internals leak (SC-004) | Proves the abstraction is already the seam a Zuraffa interface would target |
| Given a future Zuraffa Session package exists, then `zuraffa_session` can satisfy that interface via an adapter **without changing its persistence format** | Persistence format must be stable and independent of the interface | Guarantees the migration touches only the adapter layer, not stored data |

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L72-L75)

The second scenario is the load-bearing constraint: the **persistence format must remain stable** across the interface change. This is why the on-disk schema carries an explicit `formatVersion` (embedded at save time and gated at read time) and why the transport artifact is hand-written to keep the wire format independent of the generated entity stack. When a generic Zuraffa Session interface lands, only the thin adapter changes; the JSON files already written stay readable.

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L38-L43), [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L3-L11)

## A Preview of the Future Adapter Shape

The repository already contains a working demonstration of how thin the future adapter will be. `PortableSessionFileDataSource` bridges the *generated* `PortableSessionDataSource` contract onto a `FileSessionStore`, translating generated repository/usecase calls into port operations (`store.list()`, `store.save()`, `store.load()`, `store.delete()`). Its class comment explicitly frames it as a preview: "when Zuraffa ships its generic Session interface, the bridge is exactly this thin." The generated CRUD stack and the port surface therefore share one store, and the same pattern would let a Zuraffa Session interface share it too.

Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L7-L20)

This is reinforced by the composition root, which registers a single `FileSessionStore` and exposes it through *both* the `SessionPort` token and the generated datasource/repository/usecase stack. Because both surfaces resolve to the same underlying store instance, a future Zuraffa adapter can be introduced by re-pointing the `SessionPort` registration without disturbing the generated stack or the persisted data.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L33-L48)

## The Scope Boundary That Keeps Alignment Clean

The alignment only works because the package's responsibility is deliberately narrow. **FR-010** mandates that the system scope itself to browser/webview sessions only, and that general (non-browser) session concepts belong to the future Zuraffa Session package. This boundary is what prevents `zuraffa_session` from prematurely implementing a generic session model that would later conflict with Zuraffa's own. The `SessionPort` is browser-session-shaped *by contract* but interface-compatible *by design* — it satisfies this package's needs now while leaving the general abstraction to its rightful future owner.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L100-L100), [spec.md](specs/001-portable-browser-sessions/spec.md#L127-L127)

The plan documents that this future-proofing shaped the core from day one: the `SessionPort` is layered over the generated usecases as the only consumer surface, and the package stays standalone with zero runtime dependencies beyond `meta`, mirroring the "session data format is platform-agnostic" assumption. The `Session`-shaped API is what keeps the future adapter path open (US4) without adding a dependency on a Zuraffa session package that does not yet exist.

Sources: [plan.md](specs/001-portable-browser-sessions/plan.md#L7-L7), [plan.md](specs/001-portable-browser-sessions/plan.md#L23-L23)

## Where to Go Next

Having understood the port contract and its alignment strategy, continue with the surrounding architecture and data model:

- See how the port and generated stack are wired at runtime in [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring).
- Understand the entity the port moves in [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry).
- Read how the current adapter persists data in [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes).
- Explore the generated interface the bridge targets in [Generated Repository, Datasource Interfaces and CRUD Use Cases](19-generated-repository-datasource-interfaces-and-crud-use-cases).