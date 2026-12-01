This page explains the structural spine of `zuraffa_session`: how the package is divided into **domain**, **data**, and **di** layers, and — crucially — where the machine-generated code stops and human-written code begins. Understanding this boundary is the single most important thing to internalize before touching the codebase, because editing a generated file is futile (it is overwritten on the next `build_runner` run) while the hand-written files are where all real behavior lives. The package is built with the `zfa` clean-architecture CLI and the `zorphy` code generator, so a large fraction of the tree is scaffold that you are expected to *implement against*, not *modify*.

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L1-L18), [pubspec.yaml](pubspec.yaml#L9-L21)

## The Three Layers at a Glance

The `lib/src` tree maps directly onto the classic Clean Architecture triad. The **domain** layer holds the business contract and the generated entity/use-case scaffolding; the **data** layer holds the concrete persistence and transport machinery; the **di** layer is the composition root that wires everything onto a `GetIt` service locator. The public barrel file re-exports a curated slice of each layer so consumers see a single, coherent API surface rather than the internal folder structure.

```mermaid
graph TD
    subgraph DI["di — Composition Root"]
        SL["service_locator.dart<br/>(generated)"]
        IDX["index.dart → setupDependencies<br/>(generated)"]
        SDI["session_di.dart → registerSessionDependencies<br/>(hand-written)"]
    end
    subgraph DATA["data — Implementation"]
        DS["datasources/ (generated iface + stub)"]
        REPO["repositories/ (generated impl)"]
        STORE["session/ FileSessionStore + FileDataSource<br/>(hand-written)"]
        TRANS["transport/ SessionArtifactCodec<br/>(hand-written)"]
    end
    subgraph DOMAIN["domain — Business Contract"]
        ENT["entities/ (Zorphy-generated)"]
        UCASE["usecases/ (generated CRUD + hand-written transport)"]
        PORT["session/ SessionPort + SessionManager<br/>(hand-written)"]
        VAL["validation/ SessionValidator<br/>(hand-written)"]
        IREPO["repositories/ (generated interface)"]
    end
    DI --> DATA
    DI --> DOMAIN
    DATA --> DOMAIN
    DOMAIN -.->|no outward deps| DOMAIN
```

The table below summarizes what each layer owns and which parts are generated versus hand-written. The distinction is not cosmetic — it determines whether a file is safe to edit.

| Layer | Responsibility | Generated (`zfa`/`zorphy`) | Hand-Written |
|-------|---------------|----------------------------|--------------|
| **domain** | Business contract, entities, use cases | Entity classes (`.zorphy.dart`/`.g.dart`), repository interface, CRUD use cases | `SessionPort`, `SessionManager`, transport use cases, `SessionValidator`, `PortableSessionArtifact` |
| **data** | Persistence & transport implementation | Datasource interface, remote stub, `DataPortableSessionRepository` | `FileSessionStore`, `PortableSessionFileDataSource`, `SessionArtifactCodec` |
| **di** | Composition / wiring | `service_locator.dart`, all `*_di.dart`, `index.dart` | `session_di.dart` (`registerSessionDependencies`) |

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L20-L45), [di/index.dart](lib/src/di/index.dart#L1-L18), [domain/repositories/portable_session_repository.dart](lib/src/domain/repositories/portable_session_repository.dart#L1-L20)

## The Dependency Rule

Clean Architecture's defining constraint is that **dependencies point inward**: the domain layer must not import the data or di layers. In this codebase the rule holds with one pragmatic nuance. Domain entities import only `zorphy_annotation` and sibling entities; the domain repository interface and use cases import the `zuraffa` package solely for framework primitives (`QueryParams`, `UseCase`, `CancelToken`), not for any concrete persistence. The data layer imports domain freely, and the di layer imports both. The one deliberate exception is that the hand-written transport use cases and `SessionManager` reach into `data/transport/SessionArtifactCodec` — a small, contained leak that keeps the artifact wire format co-located with the codec that produces it.

| Importer | Imports | Direction | Verdict |
|----------|---------|-----------|---------|
| `domain/entities/*` | `zorphy_annotation`, sibling entities | inward only | clean |
| `domain/repositories/*` | `zuraffa` (framework types) | framework, not data | clean |
| `domain/usecases/*` | `zuraffa`, domain entities/repo | inward | clean |
| `domain/session/session_manager` | `data/transport` codec (via transport use cases) | outward | pragmatic exception |
| `data/*` | `domain/*`, `zuraffa` | inward | clean |
| `di/*` | `data/*`, `domain/*` | inward | clean |

Sources: [domain/entities/portable_session/portable_session.dart](lib/src/domain/entities/portable_session/portable_session.dart#L4-L9), [domain/usecases/portable_session/create_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/create_portable_session_usecase.dart#L3-L6), [data/repositories/data_portable_session_repository.dart](lib/src/data/repositories/data_portable_session_repository.dart#L4-L8)

## The Generated vs Hand-Written Boundary

Every generated file announces itself with a header — either `// GENERATED - DO NOT EDIT` (zfa CLI output) or `// Auto-generated by Zorphy` (entity scaffolding). A repository-wide scan shows the boundary is drawn cleanly: **all** of `di/`, the repository/datasource interfaces and implementations, the CRUD use cases, and the entity classes are generated; the session port, manager, file store, bridge datasource, transport codec, validator, artifact, and `session_di.dart` are hand-written. The generated remote datasource is a *stub* that throws `UnimplementedError` on every method — it exists only so the generated repository has something to compile against.

```mermaid
graph LR
    subgraph GEN["GENERATED — never edit"]
        G1["Entities<br/>.zorphy.dart + .g.dart"]
        G2["Repository + Datasource<br/>interfaces"]
        G3["DataPortableSessionRepository"]
        G4["CRUD UseCases"]
        G5["RemoteDataSource (stub)"]
        G6["DI registrations + setupDependencies"]
    end
    subgraph HAND["HAND-WRITTEN — edit here"]
        H1["SessionPort"]
        H2["SessionManager"]
        H3["FileSessionStore"]
        H4["PortableSessionFileDataSource<br/>(the bridge)"]
        H5["Transport UseCases + Codec"]
        H6["SessionValidator + Artifact"]
        H7["registerSessionDependencies"]
    end
    G6 -.->|wires stub| G5
    H7 -.->|re-wires onto store| H4
    H4 -.->|implements| G2
    G3 -.->|delegates to| G2
    H2 -.->|wraps| H1
    H3 -.->|implements| H1
```

| Concern | Generated file | Hand-Written counterpart | Boundary role |
|---------|---------------|--------------------------|---------------|
| Entity shape | `portable_session.zorphy.dart` / `.g.dart` | — | data model is generated; behavior is not |
| Repository contract | `portable_session_repository.dart` | — | interface only |
| Repository impl | `data_portable_session_repository.dart` | — | pure delegation to datasource |
| Datasource contract | `portable_session_datasource.dart` | — | interface only |
| Datasource impl | `portable_session_remote_datasource.dart` (stub) | `portable_session_file_datasource.dart` | **the bridge** swaps stub for real store |
| CRUD use cases | `create/get/getList/update/delete_*_usecase.dart` | transport `export`/`import` use cases | generated CRUD vs hand-written transport |
| Composition | `setupDependencies` + `*_di.dart` | `registerSessionDependencies` | two roots, one real path |

Sources: [data/datasources/portable_session/portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L1-L40), [data/session/portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L1-L20), [di/session/session_di.dart](lib/src/di/session/session_di.dart#L1-L49)

## The Bridge: How Generated and Hand-Written Meet

The single most important file at the boundary is `PortableSessionFileDataSource`. The generated repository (`DataPortableSessionRepository`) only knows how to talk to the generated `PortableSessionDataSource` interface. The hand-written `PortableSessionFileDataSource` *implements that generated interface* but delegates every call to the hand-written `FileSessionStore`. This one adapter is what allows the generated CRUD stack and the hand-written `SessionPort` to share a single underlying store — and, as its own doc comment notes, it previews how thin the future Zuraffa `Session` adapter will be.

```mermaid
classDiagram
    class PortableSessionDataSource {
        <<generated interface>>
        +get(QueryParams) PortableSession
        +getList(ListQueryParams) List~PortableSession~
        +create(PortableSession) PortableSession
        +update(UpdateParams) PortableSession
        +delete(DeleteParams) void
    }
    class PortableSessionFileDataSource {
        <<hand-written bridge>>
        -FileSessionStore store
        +get(params) PortableSession
        +getList(params) List~PortableSession~
        +create(session) PortableSession
        +update(params) PortableSession
        +delete(params) void
    }
    class FileSessionStore {
        <<hand-written>>
        +save(PortableSession) void
        +load(String) PortableSession?
        +list() List~PortableSession~
        +delete(String) bool
    }
    class SessionPort {
        <<hand-written contract>>
    }
    class DataPortableSessionRepository {
        <<generated>>
        -PortableSessionDataSource _dataSource
    }
    PortableSessionDataSource <|.. PortableSessionFileDataSource
    PortableSessionFileDataSource --> FileSessionStore
    FileSessionStore ..|> SessionPort
    DataPortableSessionRepository --> PortableSessionDataSource
```

Note the query semantics: `get` runs an in-memory `items.query(params)` over the store listing, `getList` applies `offset`/`limit` manually, and `update` loads-then-applies the `PortableSessionPatch` before re-saving. These are hand-written translations of the generated query contract onto a flat file store, and they are the exact seam where generated expectations meet hand-written reality.

Sources: [data/session/portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L22-L68), [data/session/file_session_store.dart](lib/src/data/session/file_session_store.dart#L17-L30), [domain/session/session_port.dart](lib/src/domain/session/session_port.dart#L10-L31)

## Two Composition Roots, One Real Path

Because the generated `setupDependencies` wires the repository onto the throwing remote stub, the package ships a *second*, hand-written composition root: `registerSessionDependencies` in `session_di.dart`. It registers the `FileSessionStore`, binds it to `SessionPort`, constructs the `PortableSessionFileDataSource` bridge, points `PortableSessionRepository` at that bridge instead of the stub, and then reuses the generated `registerAllUseCases` so the CRUD use cases resolve the same repository. The generated `service_locator.dart` merely exposes the `GetIt.instance` singleton and re-exports `setupDependencies`; the real wiring decision is the hand-written function.

| Registration | Generated `setupDependencies` | Hand-written `registerSessionDependencies` |
|--------------|-------------------------------|--------------------------------------------|
| `FileSessionStore` | not registered | registered (lazy singleton) |
| `SessionPort` | not registered | bound to `FileSessionStore` |
| `PortableSessionRepository` | → `DataPortableSessionRepository(RemoteDataSource)` | → `DataPortableSessionRepository(FileDataSource)` |
| CRUD use cases | registered | registered (reused via `registerAllUseCases`) |
| `SessionManager` | not registered | registered over `SessionPort` |
| Net effect | stub that throws | fully functional file-backed stack |

Sources: [di/service_locator.dart](lib/src/di/service_locator.dart#L1-L10), [di/index.dart](lib/src/di/index.dart#L12-L16), [di/repositories/portable_session_repository_di.dart](lib/src/di/repositories/portable_session_repository_di.dart#L8-L13), [di/session/session_di.dart](lib/src/di/session/session_di.dart#L33-L49)

## What This Means for Your Next Step

The boundary rule of thumb is simple: **if a file carries a `GENERATED` or `Auto-generated` header, change the generator input or the spec, never the file** — your edit will be erased. All durable behavior belongs in the hand-written set: the port, the manager, the store, the bridge, the transport use cases, the validator, and `session_di.dart`. To see how the generated CRUD use cases are individually registered and resolved, continue to [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring). For the contract that the hand-written layer exists to satisfy, read [The Session Port Contract and Its Future Zuraffa Session Alignment](10-the-session-port-contract-and-its-future-zuraffa-session-alignment). To understand how the generated entity files are produced in the first place, see [Zorphy Entity Code Generation and the Part-File Convention](18-zorphy-entity-code-generation-and-the-part-file-convention) and [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store).