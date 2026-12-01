The `zuraffa_session` package contains two code populations that never mix: files stamped `// GENERATED - DO NOT EDIT` produced by the `zfa` CLI, and hand-written adapters that plug into them. This page documents the generated population — the repository contract, the datasource interface and its stub implementation, the five CRUD use cases, and the DI registrations that bind them together. Understanding this spine matters because every hand-written component in the package (the file store, the session port, the transport use cases) attaches to it at exactly one seam, and because the generated files are regenerated rather than edited, so their shape is a constraint rather than a suggestion.

Sources: [portable_session_repository.dart](lib/src/domain/repositories/portable_session_repository.dart#L1-L20), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L10-L13)

## One Command, Four Symmetric Layers

The entire stack descends from a single generator invocation recorded in the task plan: `zfa make PortableSession datasource repository usecase di --methods=get,getList,create,update,delete --id-field id`. That command's `--methods` list is the reason the same five operations — `get`, `getList`, `create`, `update`, `delete` — appear with identical names and identical parameter types at four different architectural layers. The symmetry is not stylistic; it is what allows each layer to be a transparent pass-through of the one below it, and it is what lets a hand-written datasource be substituted without any change to the repository or the use cases.

```mermaid
graph TD
    subgraph Domain
        UC["CRUD Use Cases<br/>UseCase&lt;O, I&gt;"]
        RP["PortableSessionRepository<br/>(abstract contract)"]
    end
    subgraph Data
        DR["DataPortableSessionRepository<br/>(delegates only)"]
        DS["PortableSessionDataSource<br/>(abstract contract)"]
        RDS["PortableSessionRemoteDataSource<br/>STUB — throws"]
        FDS["PortableSessionFileDataSource<br/>(hand-written)"]
    end
    subgraph DI
        G["GetIt registrations<br/>registerLazySingleton"]
    end
    UC -->|"holds _repository"| RP
    DR -.->|"implements"| RP
    DR -->|"holds _dataSource"| DS
    RDS -.->|"implements"| DS
    FDS -.->|"implements"| DS
    G -.->|"binds"| UC
    G -.->|"binds"| RP
    G -.->|"binds"| RDS
```

The diagram's dashed arrows mark `implements` relationships and DI bindings; solid arrows mark constructor-held dependencies. Note that the domain layer depends only on the abstract `PortableSessionRepository` — the concrete `DataPortableSessionRepository` lives in the data layer and is never imported by a use case.

| Layer | File | Generated? | Responsibility |
|---|---|---|---|
| Domain contract | `portable_session_repository.dart` | Yes | Abstract CRUD signature only |
| Data implementation | `data_portable_session_repository.dart` | Yes | Forwards each call to the datasource |
| Data contract | `portable_session_datasource.dart` | Yes | Abstract CRUD signature + `Loggable`, `FailureHandler` |
| Data stub | `portable_session_remote_datasource.dart` | Yes | Every method throws `UnimplementedError` |
| Domain use cases | `usecases/portable_session/*.dart` (5 files) | Yes | Cancellation check, then repository call |
| DI | `di/{datasources,repositories,usecases}/*.dart` | Yes | Lazy-singleton registrations |

Sources: [portable_session_datasource.dart](lib/src/data/datasources/portable_session/portable_session_datasource.dart#L1-L18), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L1-L41), [index.dart](lib/src/di/index.dart#L1-L19)

## The Two Contracts and the Parameter Types That Carry Them

`PortableSessionRepository` and `PortableSessionDataSource` declare the same five methods with the same signatures, and both are `abstract class` declarations meant to be implemented elsewhere. The signatures are worth reading literally, because the parameter types — all imported from `package:zuraffa/zuraffa.dart` rather than declared locally — encode the framework's query and mutation conventions.

| Method | Parameter type | Return type |
|---|---|---|
| `get` | `QueryParams<PortableSession>` | `Future<PortableSession>` |
| `getList` | `ListQueryParams<PortableSession>` | `Future<List<PortableSession>>` |
| `create` | `PortableSession` | `Future<PortableSession>` |
| `update` | `UpdateParams<String, PortableSessionPatch>` | `Future<PortableSession>` |
| `delete` | `DeleteParams<String>` | `Future<void>` |

Two of these deserve attention. `UpdateParams<String, PortableSessionPatch>` pairs the **id type** (`String`, fixed by the generator's `--id-field id` argument) with a **patch payload** rather than a full entity, so updates are expressed as partial mutations. `DeleteParams<String>` confirms the same id typing on the destructive path. The single asymmetry between the two contracts is the `with Loggable, FailureHandler` mixin clause on the datasource: the interface itself carries the framework's logging and error-mapping facilities, which is why the hand-written file adapter can raise a domain failure through `notFoundFailure` while still satisfying the generated interface.

Sources: [portable_session_repository.dart](lib/src/domain/repositories/portable_session_repository.dart#L4-L18), [portable_session_datasource.dart](lib/src/data/datasources/portable_session/portable_session_datasource.dart#L6-L16)

## The Repository Is Pure Delegation

`DataPortableSessionRepository` is the clearest expression of the generated philosophy: five methods, five one-line bodies, zero logic. It holds a single `PortableSessionDataSource _dataSource` supplied through the constructor and returns each call verbatim, preserving the `Future` rather than awaiting it. It also mixes in `Loggable, FailureHandler` to mirror the datasource, keeping the two data-layer types behaviourally aligned.

```dart
class DataPortableSessionRepository
    with Loggable, FailureHandler
    implements PortableSessionRepository {
  DataPortableSessionRepository(this._dataSource);

  final PortableSessionDataSource _dataSource;

  @override
  Future<PortableSession> get(QueryParams<PortableSession> params) {
    return _dataSource.get(params);
  }
  // getList / create / update / delete follow the identical shape
}
```

The consequence is architectural: because the repository contributes no behaviour, **swapping the datasource swaps the entire persistence backend**. The generated DI binds the repository to the throwing remote stub; the hand-written session DI binds the same repository type to the file-backed adapter instead, and nothing inside `data_portable_session_repository.dart` changes. That substitution is documented separately in [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store).

Sources: [data_portable_session_repository.dart](lib/src/data/repositories/data_portable_session_repository.dart#L10-L45), [session_di.dart](lib/src/di/session/session_di.dart#L40-L43)

## Use Cases: A Uniform Cancellation-Gated Wrapper

Each of the five use cases extends a framework base type parameterized by output and input, holds a `PortableSessionRepository`, and implements a single `execute` method whose first statement is `cancelToken?.throwIfCancelled()`. That line is the only logic the generator emits, and it appears identically in all five files — cooperative cancellation is checked before any repository work begins, and the optional token means callers that do not care about cancellation pay nothing.

| Use case class | Base type | Input | Output | Repository call |
|---|---|---|---|---|
| `CreatePortableSessionUseCase` | `UseCase<PortableSession, PortableSession>` | `PortableSession` | `PortableSession` | `create` |
| `GetPortableSessionUseCase` | `UseCase<PortableSession, QueryParams<PortableSession>>` | `QueryParams<PortableSession>` | `PortableSession` | `get` |
| `GetPortableSessionListUseCase` | `UseCase<List<PortableSession>, ListQueryParams<PortableSession>>` | `ListQueryParams<PortableSession>` | `List<PortableSession>` | `getList` |
| `UpdatePortableSessionUseCase` | `UseCase<PortableSession, UpdateParams<String, PortableSessionPatch>>` | `UpdateParams<...>` | `PortableSession` | `update` |
| `DeletePortableSessionUseCase` | `CompletableUseCase<DeleteParams<String>>` | `DeleteParams<String>` | `void` | `delete` |

`DeletePortableSessionUseCase` is the only one that extends `CompletableUseCase` instead of `UseCase`, which is the generator's encoding of "no meaningful return value" — its `execute` returns `Future<void>` and simply returns the repository's `Future<void>`. Note also that `DeletePortableSessionUseCase` does not import the entity file at all, since `DeleteParams<String>` needs no entity type.

Sources: [create_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/create_portable_session_usecase.dart#L8-L22), [get_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/get_portable_session_usecase.dart#L8-L22), [get_portable_session_list_usecase.dart](lib/src/domain/usecases/portable_session/get_portable_session_list_usecase.dart#L8-L22), [update_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/update_portable_session_usecase.dart#L8-L23), [delete_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/delete_portable_session_usecase.dart#L7-L21)

## The Patch Type Behind `update`

Because `update` accepts `UpdateParams<String, PortableSessionPatch>`, the generated entity file supplies the mutation vocabulary. `PortableSessionPatch` extends `PatchBase<PortableSession, PortableSession$>` and accumulates changes in a `patchMap` keyed by the `PortableSession$` enum, whose members are the entity's field names — with `name` deliberately emitted as `name_` to avoid colliding with the Dart keyword-adjacent identifier. Each field gets a chainable `withX` setter that writes into the map and returns `this`, so patches compose fluently.

```dart
final patch = PortableSessionPatch()
  ..withName('browser-a')
  ..withUpdatedAt(1735689600000);
final updated = await updateUseCase(
  UpdateParams(id: 'browser-a', data: patch),
);
```

Beyond scalar setters, the generator emits **positional list patchers**: `updateCookiesAt(int index, CookieEntryPatch Function(CookieEntryPatch) patch)` and `updateStorageAt(...)` store a function in the patch map that rebuilds the list with one element patched, bounds-checking the index. Application of a patch happens in `patchWithPortableSession`, which for each field checks whether the map contains the key and, if so, resolves the entry as a function, a `Patch`, or a raw value before casting to the field type — otherwise it falls back to the current value.

The same generated file also exposes `PortableSessionFields`, a set of `Field<PortableSession, T>` descriptors (`id`, `name`, `origin`, `createdAt`, `updatedAt`, `cookies`, `storage`) paired with extractor functions. These are the query-construction surface intended to be used when building `QueryParams` and `ListQueryParams` for `get` and `getList`, so callers reference typed field descriptors rather than raw string keys.

Sources: [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L258-L340), [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L80-L145), [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L342-L397)

## DI: Lazy Singletons and a Deliberate Override Point

Registration is split one function per type, each wrapping a single `getIt.registerLazySingleton<T>` call. The repository registration is the only one that resolves a dependency at construction time — `DataPortableSessionRepository(getIt<PortableSessionRemoteDataSource>())` — while use case registrations resolve `PortableSessionRepository` the same way. Two aggregator functions fan these out: `registerAllDataSources`, `registerAllRepositories`, and `registerAllUseCases`, each imported and re-exported through `di/index.dart`, where `setupDependencies` calls them in the order **use cases → datasources → repositories**.

That ordering is safe, and the reason is precise: `registerLazySingleton` defers construction until the first resolution, so the use case registrations can reference a repository type that has not been registered yet at the moment `setupDependencies` runs. Resolution order at call time is what matters, not registration order.

| Registration | Type bound | Constructor dependency | Used by the real stack? |
|---|---|---|---|
| `registerPortableSessionRemoteDataSource` | `PortableSessionRemoteDataSource` | none | No |
| `registerPortableSessionRepository` | `PortableSessionRepository` | `PortableSessionRemoteDataSource` (stub) | No |
| `registerCreate/Get/GetList/Update/Delete...UseCase` | each use case | `PortableSessionRepository` | Yes |
| `registerSessionDependencies` (hand-written) | `FileSessionStore`, `SessionPort`, `PortableSessionFileDataSource`, `PortableSessionRepository`, `SessionManager` | store dir | Yes |

The hand-written `registerSessionDependencies` reuses `usecases.registerAllUseCases(getIt)` verbatim and rebinds `PortableSessionRepository` to `DataPortableSessionRepository(getIt<PortableSessionFileDataSource>())`. It never calls the generated datasource or repository registration functions, so the throwing remote stub is simply never constructed in an application that boots through the session entry point. `service_locator.dart` exposes the shared `final GetIt getIt = GetIt.instance`, while `registerSessionDependencies` accepts a `GetIt` parameter — which is what lets tests spin an isolated container with `GetIt.asNewInstance()`.

Sources: [portable_session_repository_di.dart](lib/src/di/repositories/portable_session_repository_di.dart#L8-L13), [create_portable_session_usecase_di.dart](lib/src/di/usecases/create_portable_session_usecase_di.dart#L7-L11), [index.dart](lib/src/di/index.dart#L12-L16), [service_locator.dart](lib/src/di/service_locator.dart#L4-L8), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49), [session_transport_test.dart](test/session_transport_test.dart#L201-L214)

## What Is Real and What Is Scaffold

The generated stack ships complete in structure and hollow in behaviour at exactly one point. Everything above the datasource is fully functional; the datasource implementation that the generated DI wires in is a placeholder whose five bodies each `throw UnimplementedError('Implement remote <method>')`. The package's actual persistence lives in the hand-written adapter registered by `registerSessionDependencies`.

| Component | State | Consequence |
|---|---|---|
| Use cases (5) | Functional | Cancellation gate + delegation work as written |
| `PortableSessionRepository` contract | Functional | Stable seam for substitution |
| `DataPortableSessionRepository` | Functional | Transparent forwarder |
| `PortableSessionDataSource` contract | Functional | Implemented by the file adapter |
| `PortableSessionRemoteDataSource` | **Stub** | Any call throws; registered only by generated DI |
| Generated `setupDependencies` | Compiles, unusable for persistence | Bypasses in favour of `registerSessionDependencies` |

This is also the package's clearest example of the generated-versus-hand-written boundary rule: the stub is not a bug to patch in place, because the next `zfa make` run would overwrite it. The project's operating rule for generator misfires is to file an issue upstream and adapt only with non-architectural workarounds, a discipline covered in [Agent Operating Rules: Misfire Handling, PR Pool, Test Concurrency](7-agent-operating-rules-misfire-handling-pr-pool-test-concurrency).

Sources: [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L10-L37), [session_di.dart](lib/src/di/session/session_di.dart#L13-L20), [plan.md](specs/zikzak-session-impl/plan.md#L5-L12)

## Where the Public Surface Draws the Line

The package barrel exports the repository **contract** but none of the generated concrete classes, use cases, or DI registration functions — with the single exception of `src/di/session/session_di.dart`, the hand-written composition entry point. Consumers therefore program against `SessionPort` and `SessionManager` and never touch `DataPortableSessionRepository` or `CreatePortableSessionUseCase` directly, even though those types are registered in the container and resolvable by any consumer that imports the DI internals.

| Exported from the barrel | Kind |
|---|---|
| `PortableSessionRepository` | Generated abstract contract |
| `PortableSession`, `CookieEntry`, `StorageEntry`, `PortableSessionArtifact` | Generated entities |
| `SessionPort`, `SessionManager` | Hand-written facade |
| `FileSessionStore`, `PortableSessionFileDataSource` | Hand-written adapter |
| `registerSessionDependencies` | Hand-written composition root |

The generated CRUD use cases remain reachable through the service locator for internal or advanced use, which is precisely what the DI test group locks down when it resolves `SessionManager` from a fresh container and round-trips a session through it.

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L20-L46), [session_transport_test.dart](test/session_transport_test.dart#L201-L214)

## Reading Next

The generated contracts on this page are abstract by design; the concrete implementation that satisfies `PortableSessionDataSource` is the subject of [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store). For why the entity files carry a `.zorphy.dart` part file and how `zfa entity create` produces them, see [Zorphy Entity Code Generation and the Part-File Convention](18-zorphy-entity-code-generation-and-the-part-file-convention). The registration surface summarized here is expanded into a full composition-root walkthrough in [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring), and the boundary rule that governs when a generated file may be touched is established in [Clean Architecture Layers and the Generated vs Hand-Written Boundary](9-clean-architecture-layers-and-the-generated-vs-hand-written-boundary).