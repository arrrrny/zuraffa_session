`PortableSessionFileDataSource` is a 55-line hand-written adapter that satisfies a machine-generated interface (`PortableSessionDataSource`) by delegating to a hand-written persistence port (`FileSessionStore` behind `SessionPort`). Its whole reason to exist is that the package is built with the `zfa` clean-architecture CLI: the entity, datasource contract, repository, and CRUD use cases are generated artifacts that must stay regenerable, while the actual storage is a filesystem of one-JSON-file-per-session. The bridge is the single seam where those two worlds meet, and it is deliberately thin enough that when Zuraffa ships a generic `Session` interface, this file — not the surrounding stack — is what gets rewritten. This page documents the translation contract method by method, the registration path that swaps the generated stub datasource out for the bridge, and the cost/concurrency model that follows from the design.

Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L1-L20), [portable_session_datasource.dart](lib/src/data/datasources/portable_session/portable_session_datasource.dart#L1-L19)

## Two Surfaces, One Store

The architectural point of the bridge is **surface multiplicity over a single persistence unit**. Consumers may program against the technology-agnostic `SessionPort` (save/load/list/delete) or against the generated CRUD stack (`PortableSessionRepository` + five use cases with `QueryParams`/`ListQueryParams`/`UpdateParams` semantics). Both paths terminate in the same `FileSessionStore` instance, so a session written through `CreatePortableSessionUseCase` is immediately visible to `SessionPort.load` and to `SessionManager.export`, with no synchronization layer and no second source of truth.

```mermaid
graph TD
    subgraph Generated["Generated (zfa — DO NOT EDIT)"]
        UC["Create / Get / GetList / Update / Delete<br/>PortableSession UseCases"]
        RP["PortableSessionRepository<br/>(abstract)"]
        DRP["DataPortableSessionRepository"]
        DS["PortableSessionDataSource<br/>(abstract)"]
        RDS["PortableSessionRemoteDataSource<br/>(stub: throws UnimplementedError)"]
    end
    subgraph Hand["Hand-written"]
        BR["PortableSessionFileDataSource<br/>(the bridge)"]
        STORE["FileSessionStore"]
        SM["SessionManager"]
        PORT["SessionPort<br/>(abstract)"]
    end
    UC --> RP
    RP --> DRP
    DRP --> DS
    DS -.->|generated DI default| RDS
    DS -.->|registerSessionDependencies| BR
    BR --> STORE
    STORE -. implements .-> PORT
    SM --> PORT
    STORE --> FS[("storeDir/sessions/&lt;id&gt;.json")]
    PORT -. resolved by consumer .-> SM
```

Note the two DI defaults in that diagram: the generated composition root wires the repository to the *remote* stub, and `registerSessionDependencies` re-registers the same repository type against the bridge. The abstract interfaces are the only coupling points; nothing in the generated subtree references the file store. Sources: [data_portable_session_repository.dart](lib/src/data/repositories/data_portable_session_repository.dart#L10-L45), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L15-L20), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49)

## Why an Adapter Rather Than a Direct Implementation

The original task list asked for the file store itself to implement the generated datasource interface (T006), but the shipped design separates the two: `FileSessionStore` implements `SessionPort` only, and the generated contract is satisfied by a distinct class. That separation is what keeps `dart format`/`zfa make` regeneration safe — every file the generator owns is either untouched or re-registered, never edited.

| Option | Regeneration safety | Store reuse | Cost |
| --- | --- | --- | --- |
| `FileSessionStore implements PortableSessionDataSource` | Store becomes coupled to a generated contract; regenerating the entity changes the store's signature | One class, but the port and the generated contract collapse into one | No adapter, but `SessionPort` becomes vestigial |
| **Adapter class (shipped)** | Generated files stay byte-identical; the adapter lives outside the generated tree | `SessionPort` and the generated repository share one store instance | One thin class + one extra DI registration |
| Fork the generated datasource | Diverges from `zfa` output permanently | Same as above | Highest maintenance cost |

The adapter also has to repeat the `Loggable, FailureHandler` mixins that the generated abstract class declares, because `implements` does not inherit mixin *implementations* — and the bridge genuinely needs both: `notFoundFailure` for the update miss, and `logger` for parity with the rest of the generated stack. Sources: [portable_session_datasource.dart](lib/src/data/datasources/portable_session/portable_session_datasource.dart#L6-L16), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L15-L17), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L17-L19), [failure_handler.dart](../zuraffa/lib/src/core/failure_handler.dart#L163-L176)

## Method-by-Method Translation

Every generated method maps onto at most two store calls, and the mapping is where all the semantic decisions live.

| Generated method | Bridge behavior | Store call(s) | Miss / failure semantics |
| --- | --- | --- | --- |
| `get(QueryParams<T>)` | Lists the whole store, then applies the `query` extension in memory | `store.list()` | `NotFoundFailure` from the extension, naming the filter or params |
| `getList(ListQueryParams<T>)` | Lists the store, then `skip(offset)` / `take(limit)` | `store.list()` | Empty list; no throw |
| `create(PortableSession)` | Persists and echoes the argument | `store.save()` | None — an existing id is overwritten (upsert) |
| `update(UpdateParams<String, Patch>)` | Loads, applies the patch, re-saves | `store.load()` + `store.save()` | `notFoundFailure('PortableSession "…" not found in the session store')` |
| `delete(DeleteParams<String>)` | Deletes by id | `store.delete()` | Silent — the store's `bool` result is discarded |

**`get` inherits filter-first, params-second resolution.** The `query` extension walks the iterable: a non-null `filter` returns the first matching element; otherwise a non-empty `params` map is compared against each entity's JSON view by key/value equality; with neither, the first element is returned; and an empty iterable or an exhausted search throws `NotFoundFailure` rather than a raw `StateError`. Because the store's `list()` sorts ascending by `updatedAt`, "first match" means **oldest-updated match wins** — a behavioral detail the generated contract does not specify but the bridge silently fixes. Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L22-L28), [query_params.dart](../zuraffa/lib/src/core/params/query_params.dart#L30-L70), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L90-L91)

**`getList` honors pagination only.** `ListQueryParams` carries `search`, `filter`, `sort`, `limit`, and `offset`, but the bridge applies just the last two; `filter`, `sort`, and `search` are accepted and ignored. This is not an oversight in the adapter — it is a verbatim reproduction of the generated mock and sqlite datasource bodies, which do exactly the same. The practical consequence for advanced consumers is that a filtered list must be post-filtered client-side, and `sort` cannot be used to override the store's `updatedAt` ordering. Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L30-L42), [list_query_params.dart](../zuraffa/lib/src/core/params/list_query_params.dart#L14-L39), [mock_datasource_builder.dart](../zuraffa/lib/src/plugins/mock/builders/mock_datasource_builder.dart#L1262-L1266)

**`update` is a read-modify-write over a patch object.** The generated `PortableSessionPatch` accumulates field mutations in a `patchMap` and exposes `applyTo(entity)`, which delegates to the generated `patchWithPortableSession`; the bridge loads the current entity, applies the patch, and writes the result back through the same atomic save path. Two failure modes deserve attention: a corrupt or unreadable file makes `store.load` return `null`, so `update` reports *not found* and the real cause survives only in `FileSessionStore.lastReadErrors`; and because the patch may target `id` itself (`withId`), an update can silently relocate the session to a different file, leaving the old path behind. Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L50-L63), [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L268-L302), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L63)

**`create` is an upsert, and `delete` is idempotent-silent.** The generated remote contract implies a conflict on duplicate ids; the bridge does not check, so `create` overwrites — matching `FileSessionStore.save`, whose contract is "overwrites a previously saved session with the same id". Symmetrically, `SessionPort.delete` returns whether a file was removed, but the generated `delete` returns `void`, so the boolean is dropped and deleting an absent id resolves normally. Neither behavior is a bug, but code migrating from a mock or remote datasource should not rely on conflict or missing-row errors here. Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L44-L48), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L65-L68), [session_port.dart](lib/src/domain/session/session_port.dart#L11-L30)

## Fidelity to the Generated Reference Datasources

The bridge is best read as **the sqlite generated datasource with the file store substituted for the table scan**. Zuraffa's sqlite builder emits `return (await _selectAll()).query(params);` for `get` and the same `skip`/`take` pair for `getList`; the bridge emits `(await store.list()).query(params)` and the identical pagination lines. Its `update` body likewise mirrors the generated *local* (cache/box) datasource: locate the existing entity or `throw notFoundFailure(...)`, then `params.data.applyTo(existing)`, then persist.

| Aspect | Generated sqlite DS | Generated local DS | Generated mock DS | Bridge |
| --- | --- | --- | --- | --- |
| `get` | `(await _selectAll()).query(params)` | id lookup in box | static mock list | `(await store.list()).query(params)` |
| `getList` | skip/take over select-all | box values | skip/take over mock list | skip/take over `store.list()` |
| `update` miss | `notFoundFailure` | `notFoundFailure('… not found in cache')` | `notFoundFailure` | `notFoundFailure('… not found in the session store')` |
| Patch application | `params.data.applyTo(existing)` | `params.data.applyTo(existing)` | n/a | `params.data.applyTo(existing)` |
| Durability | engine-managed | box write | none (in-memory) | atomic tmp + rename |

That lineage is the reason the adapter needs no bespoke query engine: the generated stack already assumes an in-memory, list-then-filter datasource shape, and the file store is small enough to be materialized wholesale. Sources: [sqlite_datasource_builder.dart](../zuraffa/lib/src/plugins/sqlite/builders/sqlite_datasource_builder.dart#L150-L200), [local_crud_methods.dart](../zuraffa/lib/src/plugins/datasource/builders/local_crud_methods.dart#L92-L131), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L22-L63)

## Registration: Choosing Which Datasource the Repository Receives

Because the repository depends on the *interface*, the binding is decided entirely at composition time. The generated entry point `setupDependencies` registers use cases, then the remote stub datasource, then the repository bound to that stub — a scaffold that compiles and runs but throws `UnimplementedError` on first use. The hand-written `registerSessionDependencies` is the alternative composition root, and its ordering is load-bearing.

```mermaid
sequenceDiagram
    participant App
    participant GetIt
    participant Store as FileSessionStore
    participant Bridge as PortableSessionFileDataSource
    participant Repo as DataPortableSessionRepository
    participant UC as Generated UseCases
    App->>GetIt: registerSessionDependencies(getIt, storeDir: dir)
    GetIt->>Store: registerLazySingleton (FileSessionStore)
    GetIt->>GetIt: SessionPort -> FileSessionStore
    GetIt->>Bridge: PortableSessionFileDataSource(store)
    GetIt->>Repo: PortableSessionRepository -> Data(bridge)
    GetIt->>GetIt: SessionManager(port: SessionPort)
    GetIt->>UC: registerAllUseCases(getIt)
    App->>UC: getIt<CreatePortableSessionUseCase>()
    UC->>Repo: getIt<PortableSessionRepository>()
    Repo->>Bridge: create(session)
    Bridge->>Store: save(session)
```

Three constraints follow from this shape. First, the store is registered *before* the bridge and the bridge before the repository, so every later resolution is a lazy singleton over one shared `FileSessionStore` — the same instance the `SessionPort` resolves to, which is precisely the "one store, two surfaces" guarantee. Second, the generated usecase registrations are **reused unchanged**: each resolves `PortableSessionRepository` from the container, so re-binding the repository is sufficient to redirect all five use cases onto the file store. Third, the two entry points are mutually exclusive per container — registering `PortableSessionRepository` twice on one `GetIt` is an error, and `registerSessionDependencies` is not idempotent, which is why the test suite spins up `GetIt.asNewInstance()` rather than reusing `GetIt.instance`. Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49), [index.dart](lib/src/di/index.dart#L12-L16), [portable_session_repository_di.dart](lib/src/di/repositories/portable_session_repository_di.dart#L8-L13), [create_portable_session_usecase_di.dart](lib/src/di/usecases/create_portable_session_usecase_di.dart#L7-L11), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L10-L37)

## Dependency Direction and Layer Discipline

The bridge sits in the data layer (`lib/src/data/session/`) and imports both the generated datasource interface and the domain port; the domain never imports the bridge. `PortableSessionRepository` — the abstraction the use cases see — is generated in the domain layer, and `DataPortableSessionRepository` is a pure pass-through with no logic of its own, so **all translation semantics are concentrated in the adapter** and nowhere else in the CRUD path. Validation is deliberately *not* part of the bridge: `SessionValidator` runs in `SessionManager.save`, meaning the port surface produces normalized sessions while the generated surface writes whatever it is handed. The barrel export makes the adapter public API, so consumers can construct it directly against a store they own if they prefer manual wiring to the DI helper. Sources: [portable_session_repository.dart](lib/src/domain/repositories/portable_session_repository.dart#L8-L18), [data_portable_session_repository.dart](lib/src/data/repositories/data_portable_session_repository.dart#L17-L44), [session_manager.dart](lib/src/domain/session/session_manager.dart#L29-L35), [zuraffa_session.dart](lib/zuraffa_session.dart#L39-L45)

## Cost and Concurrency Model

The list-then-filter strategy trades CPU and I/O for implementation simplicity, and the cost is **linear in store size for every single-entity read**.

| Operation | File I/O | JSON decodes | Write | Notes |
| --- | --- | --- | --- | --- |
| `get` | N reads | N | 0 | Full store scan to resolve one id |
| `getList` | N reads | N | 0 | Pagination applied after decoding everything |
| `create` | 0 reads | 0 | 1 (+1 tmp) | Atomic rename is the commit point |
| `update` | N + 1 reads | N + 1 | 1 (+1 tmp) | Read-modify-write; worst case |
| `delete` | 1 stat | 0 | 1 unlink | `O(1)` |

Concurrency guarantees are **per-file, not per-store**. Atomicity comes from `FileSessionStore`'s temporary-file-plus-rename, so a crash mid-write leaves the previous session intact; there is no lock, no journal, and no cross-file transaction. Two concurrent `update` calls on the same id therefore race as an unguarded read-modify-write and resolve last-writer-wins, silently discarding one patch. Likewise, `lastReadErrors` is instance state cleared at the start of each `load`/`list`, so it is only meaningful when read immediately after the call that produced it — an important caveat for any concurrent consumer that wants to surface corruption warnings. Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L21-L44), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L65-L92), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L50-L63)

## What Changes When Zuraffa Ships a Generic Session Interface

The bridge is the designated swap point, and its narrowness is the design goal rather than an accident. Because the generated repository depends only on `PortableSessionDataSource`, replacing the file-backed adapter with a Zuraffa-`Session`-backed one touches exactly one class and one registration block; the entities, repository, use cases, and `SessionManager` facade stay as they are. The same argument applies in reverse to `SessionPort`: it is shaped so that it can become *one adapter* of a future generic interface instead of requiring a rewrite of the consumer surface. For the forward-looking contract discussion, see [The Session Port Contract and Its Future Zuraffa Session Alignment](10-the-session-port-contract-and-its-future-zuraffa-session-alignment). Sources: [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L7-L14), [session_port.dart](lib/src/domain/session/session_port.dart#L3-L9), [README.md](README.md#L90-L95)

## Verification Status of the Seam

The bridge's *existence* is verified; its *query semantics* are not. The suite locks down the store contract (persistence across instances, relocation, multi-session isolation, corruption fail-safety, port-only CRUD) and contains one DI test that resolves `SessionManager` through `registerSessionDependencies` and round-trips a session — which transitively proves the store, port, bridge, repository, and usecase registrations compose correctly. No test constructs `QueryParams`, `ListQueryParams`, `UpdateParams`, or `DeleteParams`, so `get`, `getList`, `update`, and `delete` on the generated surface are exercised only indirectly, and the `notFoundFailure` path, the ignored `filter`/`sort`, and the upsert-on-`create` behavior are all unlocked by the current suite. Treat those semantics as documented-but-unpinned when refactoring the adapter. Sources: [session_transport_test.dart](test/session_transport_test.dart#L201-L214), [portable_session_store_test.dart](test/portable_session_store_test.dart#L66-L254), [tasks.md](specs/001-portable-browser-sessions/tasks.md#L51-L53)

## Where to Go Next

The generated contract that the bridge implements is dissected in [Generated Repository, Datasource Interfaces and CRUD Use Cases](19-generated-repository-datasource-interfaces-and-crud-use-cases), and the persistence mechanics the bridge delegates to — atomic rename, corruption skipping, format gating — are covered in [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating). For the container-level view of the registration path shown above, continue to [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring); for the residual risks that surround this seam, see [Known Constraints and Gaps: Unencrypted Storage, Stub Remote Datasource, Stale Example](26-known-constraints-and-gaps-unencrypted-storage-stub-remote-datasource-stale-example).