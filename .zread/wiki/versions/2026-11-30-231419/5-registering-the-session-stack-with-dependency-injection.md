This walkthrough takes you from an empty `GetIt` locator to a fully wired session subsystem in one call, and — more importantly — makes explicit what that call registers, what it deliberately leaves out, and which of the two competing entry points you are supposed to use. By the end you will be able to resolve `SessionPort`, `SessionManager`, or any generated use case from the locator, prove that all of them sit on top of a single file store, and diagnose the failure modes that come from mixing the generated scaffold registrations with the real file-backed ones. The scope here is the *operational* act of registration; the architectural rationale behind the composition root lives in [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring).

## What the Registration Call Actually Wires

`registerSessionDependencies` is a hand-written function that performs five registrations and then delegates to the generated use case registrar. The five are `FileSessionStore` (the concrete store), `SessionPort` (an alias onto that same store), `PortableSessionFileDataSource` (the adapter onto the generated datasource contract), `PortableSessionRepository` (the generated repository, re-pointed at the file adapter), and `SessionManager` (the consumer facade). Every one of them is a **lazy singleton**, which means registration is pure bookkeeping — no object is constructed and no directory is touched until something asks the locator for it.

```mermaid
flowchart TD
    A["registerSessionDependencies(getIt, storeDir)"] --> B["registerLazySingleton FileSessionStore"]
    B --> C["registerLazySingleton SessionPort<br/>= getIt&lt;FileSessionStore&gt;()"]
    C --> D["registerLazySingleton<br/>PortableSessionFileDataSource"]
    D --> E["registerLazySingleton<br/>PortableSessionRepository<br/>(file datasource)"]
    E --> F["registerLazySingleton SessionManager<br/>(port)"]
    F --> G["usecases.registerAllUseCases(getIt)<br/>create / read / list / update / delete"]
    G --> H["locator ready — nothing constructed yet"]
```

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L33-L49), [index.dart](lib/src/di/usecases/index.dart#L10-L16)

| Service type | Concrete implementation | Registered by | Surface it serves |
|---|---|---|---|
| `FileSessionStore` | itself | hand-written | the one real store instance |
| `SessionPort` | `getIt<FileSessionStore>()` | hand-written | save / load / list / delete |
| `PortableSessionFileDataSource` | file adapter | hand-written | generated datasource contract |
| `PortableSessionRepository` | `DataPortableSessionRepository` | hand-written (overrides generated) | generated CRUD |
| `SessionManager` | facade over the port | hand-written | CRUD + validation + export / import |
| `CreatePortableSessionUseCase` | generated | generated | create through the repository |
| `GetPortableSessionUseCase` | generated | generated | single-record query |
| `GetPortableSessionListUseCase` | generated | generated | paged listing |
| `UpdatePortableSessionUseCase` | generated | generated | patch-and-save |
| `DeletePortableSessionUseCase` | generated | generated | delete through the repository |

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L34-L48), [portable_session_repository_di.dart](lib/src/di/repositories/portable_session_repository_di.dart#L8-L13), [create_portable_session_usecase_di.dart](lib/src/di/usecases/create_portable_session_usecase_di.dart#L7-L11)

## Prerequisites

You need the Dart SDK constraint declared by the package (`^3.11.0`) and two imports: `dart:io` for the `Directory` you hand to the store, and a package that gives you the `GetIt` type. The barrel file exports only `src/di/session/session_di.dart` from the DI tree, so `GetIt` itself is **not** re-exported — `get_it` appears in `pubspec.yaml` as a dev dependency, and the framework re-export (`package:zuraffa/zuraffa.dart`) is what `session_di.dart` itself imports. In practice a consumer either adds `get_it` to its own dependencies (as the README example does) or imports the Zuraffa framework.

Sources: [pubspec.yaml](pubspec.yaml#L6-L21), [zuraffa_session.dart](lib/zuraffa_session.dart#L44-L45), [session_di.dart](lib/src/di/session/session_di.dart#L1-L11), [README.md](README.md#L22-L24)

## Step 1 — Choose the Locator Instance

The function takes a `GetIt` parameter rather than using a module-level global, so you decide the locator's lifetime. Use the shared `GetIt.instance` in an application, and a throwaway `GetIt.asNewInstance()` in tests — the package's own transport test does exactly that, which keeps the five singleton registrations from leaking between test cases on the shared global locator.

```dart
// Application: one locator for the process.
final getIt = GetIt.instance;

// Test: an isolated locator per case.
final getIt = GetIt.asNewInstance();
```

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L33-L33), [session_transport_test.dart](test/session_transport_test.dart#L201-L207)

## Step 2 — Call `registerSessionDependencies`

The signature is `void registerSessionDependencies(GetIt getIt, {required Directory storeDir})` — synchronous, with a single required named argument. There is nothing to `await`: the `await` that appears in the README and the barrel doc comment is a leftover from an earlier async shape and can be dropped from your code. Because every registration is lazy, this call performs **no filesystem work**; the `sessions/` subdirectory is created on the first `save`, not here.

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

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L34), [README.md](README.md#L26-L30)

## Step 3 — Resolve the Surface You Want to Program Against

Pick the narrowest type that gives you what you need. `SessionPort` is the four-method contract and is the right default for application code; `SessionManager` adds validation on save plus `export` / `import` and is the right choice when sessions must travel; the generated use cases exist for code that already speaks the Zuraffa repository vocabulary. All three read and write the same JSON files, so mixing them within one locator is safe.

```dart
// The contract: save / load / list / delete.
final sessions = getIt<SessionPort>();
await sessions.save(session);
final restored = await sessions.load(session.id);

// The facade: same CRUD, plus validation and transport.
final manager = getIt<SessionManager>();
final artifact = await manager.export(session.id);

// The generated surface: query/patch semantics over the same store.
final list = await getIt<GetPortableSessionListUseCase>()(
  ListQueryParams<PortableSession>(),
);
```

| Resolve this | When to prefer it | Notes |
|---|---|---|
| `SessionPort` | General application code | Four methods; corrupt data reports as `null`, never throws |
| `SessionManager` | Anything needing `export` / `import` | Validates and normalizes on `save` |
| `FileSessionStore` | Reading `lastReadErrors` | The concrete type behind the port |
| `PortableSessionRepository` | Zuraffa-style CRUD | Delegates to the file datasource |
| `Create` / `Get` / `GetList` / `Update` / `Delete…UseCase` | Generated-stack call sites | Resolve the repository above |

Sources: [session_port.dart](lib/src/domain/session/session_port.dart#L10-L31), [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L56), [portable_session_repository.dart](lib/src/domain/repositories/portable_session_repository.dart#L1-L10)

## Step 4 — Verify the Wiring

Two cheap assertions prove the composition root did its job. First, the port and the store must be the *same object* — `SessionPort` is registered as a factory that resolves `FileSessionStore`, and since the store is a lazy singleton, identity holds. Second, a save through one surface must be visible through the other; the round trip below is the same check the package's U23 test performs against a temporary directory.

```dart
final store = getIt<FileSessionStore>();
final port = getIt<SessionPort>();
assert(identical(store, port));

final manager = getIt<SessionManager>();
await manager.save(sessionFor('d1', 'https://d.test'));
expect((await getIt<SessionPort>().load('d1'))!.toJson(),
    equals(sessionFor('d1', 'https://d.test').toJson()));
```

To run that verification against the repository's own suite, execute the transport test file with the concurrency cap the repo mandates (`dart test -j 2`); the U23 case is `di_resolves_manager_and_round_trips`.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L34-L36), [session_transport_test.dart](test/session_transport_test.dart#L201-L214), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L83-L83), [AGENTS.md](AGENTS.md#L164-L167)

## How Lazy Resolution Cascades at First Use

Nothing is wired at registration time; the graph is assembled the first time you resolve a leaf. This is why the ordering inside `registerSessionDependencies` is documentary rather than enforced — the comment noting that "the generated usecase registrations resolve the repository above" describes a resolution that actually happens later, on demand. The practical consequence is that a mis-typed dependency surfaces as a locator error at first use, not at startup, so a smoke test that resolves every surface (Step 4) is worth more than a careful reading of the registration order.

```mermaid
flowchart LR
    U["UseCase<br/>(first resolve)"] --> R["PortableSessionRepository"]
    R --> DS["PortableSessionFileDataSource"]
    DS --> S["FileSessionStore<br/>(lazy singleton)"]
    S --> D[("storeDir/sessions/&lt;id&gt;.json")]
    P["SessionPort"] -.-> S
    M["SessionManager"] -.-> P
```

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L34-L48), [create_portable_session_usecase_di.dart](lib/src/di/usecases/create_portable_session_usecase_di.dart#L7-L11), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L15-L20)

## Generated Entry Point vs Session Entry Point

The scaffold ships its own registrar, `setupDependencies`, which registers the use cases, the remote datasource, and a repository bound to that remote datasource. That datasource is a stub whose every method throws `UnimplementedError`, so a stack wired this way compiles and resolves cleanly but fails the moment you call it. `registerSessionDependencies` is the replacement: same use case registrations, repository re-pointed at the file adapter. Call **exactly one** of the two on a given locator — GetIt rejects a second registration of the same service type unless the locator was created with `allowReassignment: true`.

| Aspect | `setupDependencies` (generated, before) | `registerSessionDependencies` (after) |
|---|---|---|
| Repository binding | `PortableSessionRemoteDataSource` | `PortableSessionFileDataSource` |
| Runtime behavior | every call throws `UnimplementedError` | reads and writes JSON files |
| `SessionPort` registered | no | yes, aliased to the store |
| `SessionManager` registered | no | yes |
| Store directory | none | required `storeDir` |
| Async | `void` | `void` |

```dart
// Before — resolves fine, throws on first call.
setupDependencies(getIt);

// After — one call, real persistence.
registerSessionDependencies(getIt, storeDir: Directory('/path/to/store'));
```

Sources: [index.dart](lib/src/di/index.dart#L12-L16), [portable_session_remote_datasource_di.dart](lib/src/di/datasources/portable_session_remote_datasource_di.dart#L6-L10), [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L10-L37), [session_di.dart](lib/src/di/session/session_di.dart#L13-L20)

## What the Locator Does Not Contain

Three collaborators are constructed inside `SessionManager` rather than registered: `SessionValidator`, `ExportSessionUseCase`, and `ImportSessionUseCase`. `SessionArtifactCodec` is not registered either — it is a stateless helper you instantiate where you need it. So `getIt<ExportSessionUseCase>()` is not a supported lookup; reach the transport surface through the manager, which owns one validator instance and shares it between save-time normalization and import-time verification.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L27), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L35-L37)

## Lifecycle, Shared State and the Validation Gap

Because the store is a singleton per locator, its `lastReadErrors` buffer is shared state: reading it after a `list()` through *any* surface reports the errors from the most recent read, and it is cleared at the start of each `load` / `list`. Two locators pointed at the same `storeDir` are separate objects with separate buffers but the same files on disk, which is exactly the cross-process relocatability the store is designed for. One asymmetry to keep in mind: `SessionManager.save` validates and normalizes before delegating, while the generated create/update path calls `store.save` directly, so sessions written through `CreatePortableSessionUseCase` or `UpdatePortableSessionUseCase` bypass normalization (an empty cookie `path` stays empty until something rewrites it through the manager).

Sources: [file_session_store.dart](lib/src/data/session/file_session_store.dart#L21-L24), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L46-L68), [portable_session_file_datasource.dart](lib/src/data/session/portable_session_file_datasource.dart#L44-L63), [session_manager.dart](lib/src/domain/session/session_manager.dart#L32-L35)

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `UnimplementedError: Implement remote get` (or `create` / `update`) | The generated `setupDependencies` ran, so the repository is bound to the stub remote datasource | Register with `registerSessionDependencies` instead, on a fresh locator |
| Locator error about a type already being registered | Both entry points ran on one locator, or a previous test registered onto `GetIt.instance` | Use one entry point; use `GetIt.asNewInstance()` per test |
| `getIt<ExportSessionUseCase>()` fails to resolve | Transport use cases are not registered | Resolve `SessionManager` and call `export` / `import` |
| Sessions saved but invisible to another consumer | Different `storeDir` (or a relative path resolved against a different working directory) | Pass the same absolute directory to both consumers |
| `storeDir` missing or unwritable error | The path cannot be created | Use a writable path; `sessions/` is created on the first save, not at registration |
| Analyzer complaint about `GetIt` being undefined | The package does not re-export the locator type | Import `package:get_it/get_it.dart` (or the Zuraffa framework) and declare the dependency |
| `await registerSessionDependencies(...)` looks wrong | The function is synchronous `void` | Drop the `await` |
| Copied snippet from `example/README.md` does not compile | That file targets a pre-1.0 API (`SessionManager(store:)`, `addCookie`) | Follow this page and the README root example instead |

Sources: [portable_session_remote_datasource.dart](lib/src/data/datasources/portable_session/portable_session_remote_datasource.dart#L22-L37), [session_di.dart](lib/src/di/session/session_di.dart#L33-L33), [session_manager.dart](lib/src/domain/session/session_manager.dart#L20-L27), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L26-L34), [zuraffa_session.dart](lib/zuraffa_session.dart#L44-L45), [example/README.md](example/README.md#L8-L19)

## Next Steps

With the stack registered, the natural next moves are the two surfaces you just wired and the reasoning behind the wiring itself. For the full CRUD lifecycle over the port, continue with [Saving, Restoring, Listing and Deleting Sessions Across Restarts](3-saving-restoring-listing-and-deleting-sessions-across-restarts); for moving a session between consumers, see [Exporting and Importing Transportable Session Artifacts](4-exporting-and-importing-transportable-session-artifacts). To understand why the hand-written registrar overrides the generated one, read [Composition Root: Service Locator, Session Registrations and Use Case Wiring](11-composition-root-service-locator-session-registrations-and-use-case-wiring) and [Bridging the Generated Datasource onto the File Store](20-bridging-the-generated-datasource-onto-the-file-store). Repository mechanics — build commands, generated-code boundaries and the test concurrency cap referenced above — are covered in [Repository Layout, Generated Code and Daily Build Commands](6-repository-layout-generated-code-and-daily-build-commands) and [Agent Operating Rules: Misfire Handling, PR Pool, Test Concurrency](7-agent-operating-rules-misfire-handling-pr-pool-test-concurrency), while the stub remote datasource and the stale example are catalogued as known gaps in [Known Constraints and Gaps: Unencrypted Storage, Stub Remote Datasource, Stale Example](26-known-constraints-and-gaps-unencrypted-storage-stub-remote-datasource-stale-example).