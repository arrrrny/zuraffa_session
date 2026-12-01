The composition root is the single place where the object graph is assembled before any consumer runs. In this package there are **two composition roots that share one use case layer**: a generated scaffold root that wires a stub remote datasource, and a hand-written session root that swaps in a file-backed store. Understanding the split — which registrations are generated, which are hand-written, and where the two diverge — is the key to reasoning about how a `SessionManager` or a bare `SessionPort` comes to life from a single `GetIt` instance. This page traces that wiring end to end, from the service locator singleton down to the individual `registerLazySingleton` calls, and explains why the transport use cases sit outside the container entirely.

Sources: [service_locator.dart](lib/src/di/service_locator.dart#L1-L11), [session_di.dart](lib/src/di/session/session_di.dart#L13-L49)

## The Service Locator: One Global GetIt

The service locator is deliberately minimal. `service_locator.dart` is a generated file that exposes the process-wide `GetIt.instance` as a top-level `getIt`, re-exports `GetIt` for consumers, and surfaces `setupDependencies` as the entry point. There is no wrapper class and no abstraction over the container — the locator *is* `GetIt`, and every registration function in the package takes a `GetIt` parameter so it can be pointed at either the global instance or an isolated test instance. This is the seam that makes the composition root testable: a test can mint a fresh container with `GetIt.asNewInstance()` and register the real stack into it without touching global state.

Sources: [service_locator.dart](lib/src/di/service_locator.dart#L1-L11), [session_transport_test.dart](test/session_transport_test.dart#L201-L214)

## Two Composition Roots, One Use Case Layer

The central architectural fact is that `setupDependencies` and `registerSessionDependencies` are **alternative roots, not layers of one root**. The generated `setupDependencies` wires the scaffold: a stub remote datasource, a repository on top of it, and the use cases on top of that. The hand-written `registerSessionDependencies` reuses the *same* generated use case registrations but re-points the repository at a file-backed datasource. The diagram below shows the divergence — everything above the repository is shared, everything below it differs.

```mermaid
flowchart TD
    subgraph Generated["Generated root — setupDependencies()"]
        direction TB
        G_DS["PortableSessionRemoteDataSource (stub, throws)"]
        G_REPO["DataPortableSessionRepository"]
        G_UC["registerAllUseCases()"]
        G_DS --> G_REPO --> G_UC
    end
    subgraph Session["Hand-written root — registerSessionDependencies()"]
        direction TB
        S_STORE["FileSessionStore"]
        S_PORT["SessionPort = FileSessionStore"]
        S_FDS["PortableSessionFileDataSource"]
        S_REPO["DataPortableSessionRepository"]
        S_MGR["SessionManager(port: SessionPort)"]
        S_UC["registerAllUseCases()"]
        S_STORE --> S_PORT
        S_STORE --> S_FDS --> S_REPO
        S_PORT --> S_MGR
        S_REPO --> S_UC
    end
    G_UC -. "same registrations" .-> S_UC
```

The practical consequence: an application that wants real persistence calls `registerSessionDependencies` and **never** calls `setupDependencies`. The generated root exists to satisfy the `zfa` scaffold and is effectively dead code at runtime for a real consumer, because its remote datasource throws `UnimplementedError` on every method.

Sources: [index.dart](lib/src/di/index.dart#L12-L16), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L10-L37)

## The Generated Root: setupDependencies

`setupDependencies` is the generated orchestrator. It calls three registration functions in a fixed order — use cases first, then datasources, then repositories — and each of those fans out to one file per type. Because every registration is a `registerLazySingleton`, this ordering is not a resolution hazard: nothing is constructed until first `getIt<T>()` access, by which point all registrations are present. The order is a convention of the generator, not a dependency constraint.

| Registration function | File | Registers |
|---|---|---|
| `registerAllUseCases` | `usecases/index.dart` | 5 CRUD use cases |
| `registerAllDataSources` | `datasources/index.dart` | `PortableSessionRemoteDataSource` |
| `registerAllRepositories` | `repositories/index.dart` | `PortableSessionRepository` |

Sources: [index.dart](lib/src/di/index.dart#L12-L16), [usecases/index.dart](lib/src/di/usecases/index.dart#L10-L16), [datasources/index.dart](lib/src/di/datasources/index.dart#L6-L8), [repositories/index.dart](lib/src/di/repositories/index.dart#L6-L8)

## Anatomy of a Generated Registration

Every generated registration file follows one template: a `registerXxx(GetIt getIt)` function that calls `getIt.registerLazySingleton<T>(() => ...)`, resolving its own dependencies by pulling them from the container inside the factory closure. The repository registration is the clearest illustration — it resolves `PortableSessionRemoteDataSource` from `getIt` and injects it into `DataPortableSessionRepository`. The use case registrations are structurally identical, each resolving `PortableSessionRepository`. This uniformity is what lets the hand-written root reuse `registerAllUseCases` verbatim: the use cases only ever ask the container for a `PortableSessionRepository`, so whichever repository was registered last wins.

```mermaid
flowchart LR
    UC["UseCase factory"] -->|getIt| REPO["PortableSessionRepository"]
    REPO -->|getIt| DS["PortableSessionDataSource"]
    DS -->|constructor| IMPL["Remote or File impl"]
```

Sources: [portable_session_repository_di.dart](lib/src/di/repositories/portable_session_repository_di.dart#L8-L13), [create_portable_session_usecase_di.dart](lib/src/di/usecases/create_portable_session_usecase_di.dart#L7-L11), [portable_session_remote_datasource_di.dart](lib/src/di/datasources/portable_session_remote_datasource_di.dart#L6-L10)

## The Hand-Written Root: registerSessionDependencies

`registerSessionDependencies` is the composition root a real application calls. It takes the target `GetIt` plus a required `storeDir`, and registers five objects with a deliberate dependency chain. The registration sequence encodes the dependency graph: the `FileSessionStore` is the single physical store; `SessionPort` is an alias to that same store instance; the file datasource wraps the store; the repository wraps the datasource; and `SessionManager` is built against the `SessionPort`. Only after the object graph is complete does it call the generated `registerAllUseCases`, so the use cases resolve the file-backed repository rather than the stub.

| Order | Type registered | Factory resolves | Role |
|---|---|---|---|
| 1 | `FileSessionStore` | `storeDir` (closure) | The one physical store |
| 2 | `SessionPort` | `getIt<FileSessionStore>()` | Port surface, same instance |
| 3 | `PortableSessionFileDataSource` | `getIt<FileSessionStore>()` | Generated-contract adapter |
| 4 | `PortableSessionRepository` | `getIt<PortableSessionFileDataSource>()` | Repo over file DS |
| 5 | `SessionManager` | `getIt<SessionPort>()` | Consumer facade |
| 6 | 5 use cases | `getIt<PortableSessionRepository>()` | Shared generated layer |

The critical design move is that `SessionPort` and `PortableSessionRepository` are backed by the **same** `FileSessionStore` instance. Because both are lazy singletons resolving the store from the container, the port surface (`save/load/list/delete`) and the generated repository/usecase surface operate on one store, not two. Point a second consumer at the same `storeDir` and it sees the same sessions — the relocatability guarantee.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L33-L49), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L17-L28)

## Bridging the Generated Contract onto the File Store

The `PortableSessionFileDataSource` is the adapter that makes the reuse possible. It implements the generated `PortableSessionDataSource` interface but translates each call onto the `FileSessionStore`: `create` calls `store.save`, `get`/`getList` list-then-filter in memory, `update` loads-merges-saves, and `delete` forwards to `store.delete`. This is the thinnest possible seam between the generated CRUD vocabulary and the file store, and it is exactly the shape the package expects to keep when a future generic Zuraffa `Session` interface ships — the bridge stays this thin, only the interface it implements changes.

Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L7-L68), [data_portable_session_repository.dart](lib/src/data/repositories/data_portable_session_repository.dart#L10-L45)

## What the Container Does Not Wire: Transport Use Cases

A subtle but important boundary: the export and import use cases are **not** registered in the container. A search of the entire `di/` tree finds no `ExportSessionUseCase` or `ImportSessionUseCase` registration. Instead, `SessionManager` constructs them inline in its constructor from the `SessionPort` it receives. This is a deliberate simplification — the transport use cases are pure functions over the port with no further injectable dependencies, so the facade owns them directly. The takeaway for anyone extending the graph: adding a dependency to export/import means either threading it through the `SessionManager` constructor or promoting those use cases into the generated registration layer.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L27), [session_di.dart](lib/src/di/session/session_di.dart#L44-L46)

## Registration and Resolution Lifecycle

Because every registration is lazy, the composition root does no work at call time beyond recording factories. The object graph materializes on first resolution. The test suite exercises this exactly as a consumer would: it creates an isolated container, registers the real stack, resolves `SessionManager`, and round-trips a session — proving that the lazy chain from `SessionManager` down to the file store resolves correctly on demand.

```mermaid
sequenceDiagram
    participant App
    participant GetIt
    participant Mgr as SessionManager
    participant Port as SessionPort
    participant Store as FileSessionStore
    App->>GetIt: registerSessionDependencies(storeDir)
    Note over GetIt: factories recorded, nothing built
    App->>GetIt: getIt<SessionManager>()
    GetIt->>Mgr: construct (lazy)
    Mgr->>GetIt: getIt<SessionPort>()
    GetIt->>Port: construct (lazy)
    Port->>GetIt: getIt<FileSessionStore>()
    GetIt->>Store: construct (lazy)
    Store-->>Port: instance
    Port-->>Mgr: instance
    Mgr-->>App: manager ready
    App->>Mgr: save(session)
    Mgr->>Port: save(normalized)
    Port->>Store: atomic write
```

Sources: [session_transport_test.dart](test/session_transport_test.dart#L201-L214), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49)

## Requirement Traceability

The composition root is the concrete realization of two spec requirements. FR-006 requires persistence to a store accessible across processes sharing the package, satisfied by the relocatable `storeDir` threaded through `registerSessionDependencies`. FR-007 requires save/load/list/delete exposed through a general Session abstraction independent of browser internals, satisfied by registering `SessionPort` (backed by `FileSessionStore`) and building `SessionManager` against it. The zikzak implementation spec names this entry point directly as FR-5: `registerSessionDependencies(getIt, storeDir:)` wires the real file-backed stack.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L96-L97), [spec.md](specs/zikzak-session-impl/spec.md#L36-L36)

## Where to Go Next

Having traced how the object graph is assembled, continue into the layers it wires together. Read [Clean Architecture Layers and the Generated vs Hand-Written Boundary](9-clean-architecture-layers-and-the-generated-vs-hand-written-boundary) for the full layer model, then [The Session Port Contract and Its Future Zuraffa Session Alignment](10-the-session-port-contract-and-its-future-zuraffa-session-alignment) for the port that the container registers. To see the store the composition root points at, follow with [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store). For the hands-on registration walkthrough, see [Registering the Session Stack with Dependency Injection](5-registering-the-session-stack-with-dependency-injection).