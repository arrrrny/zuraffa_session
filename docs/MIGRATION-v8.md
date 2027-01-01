# Migrating to zuraffa_session v8 (8.0.0-dev.1)

v8 moves the package onto the Zuraffa 8 chord runtime (`ZfaContext`,
`CancellationToken`) and Zorphy 3 archetypes, and adds a secure session
boundary (SES-V8-000) shared by HTTP, browser-core and WebView adapters.

## 1. Toolchain

- `zuraffa: ^8.0.0-dev.1` (was `^7.6.1`).
- `zorphy_annotation: ^3.0.0-dev.10` (was `^2.5.1`); add `zorphy` and
  `source_gen` as dev dependencies and a `build.yaml` that disables
  `source_gen|combining_builder` (Zorphy 3 owns the colocated `.g.dart`).
- Regenerate entities with `dart run build_runner build`. The v2 `@Zorphy(...)`
  annotation is gone; entities now use one archetype
  (`@ZorphyEntity(principalKey: #id)`, `@ZorphyValue()`). The
  `dart run zorphy:migrate_v3 lib --apply` tool performs the conversion, then
  re-add the `part '…zorphy.dart';` glue it strips and rebuild.

## 2. Entity API changes

- Generated classes construct through `Entity.fromTrusted(...)` (the unnamed
  constructor is gone).
- `patch.applyTo(x)` → `patch.apply(x)`.
- `FailureHandler.notFoundFailure(...)` → `throw AppFailure.notFound(...)`.
- `toJson()`/`fromJson()` remain as compat shims over `toWire()`/`fromWire()`.

## 3. New secure session boundary

The v8 ports live under `lib/src/v8` and are exported from
`package:zuraffa_session/zuraffa_session.dart`:

- `SessionMeta` — non-sensitive metadata (id/type/origin/profile/expiry). The
  only part that may project into a `ZfaStore` or UI document.
- `CookieRecord`, `StorageRecord`, `StoragePartition` — sensitive material.
- `SessionSnapshot` — metadata + sensitive material; `toMetadataDocument()` /
  `toMetadataPatch()` are the secret-free projections; `toSecureJson()` is the
  encrypted-at-rest form.
- `SessionStorePort` with `InMemorySessionStore` and `SecureSessionFileStore`
  (the latter writes secrets through a `SecureStoragePort`).
- `SecureSessionService` — save/load/logout/list with `ZfaContext` cancellation, lazy
  expiry (expired reads as not-found) and per-profile isolation.
- `SessionContract` with `HttpSessionAdapter`, `BrowserCoreSessionAdapter`,
  `WebViewSessionAdapter` — one contract, three transports.
- `MockSessionBackend` — deterministic mock over a real `ZfaStore` partition +
  `MockScenarioPolicy`.
- `ZikzakSessionMigrator` — versioned migration from zikzak_session-era
  fixtures.
- `SessionFailure` / `SessionTelemetry` — typed, secret-free failures and
  telemetry.

## 4. Consuming the new boundary

```dart
final store = SecureSessionFileStore(root: dir, secrets: InMemorySecureStorage());
final service = SecureSessionService(store: store);
await service.save(snapshot, ctx: ZfaContext.root());
final restored = await service.load(id, ctx: ZfaContext.root());
```

Adapters satisfy `SessionContract`, so a consumer's contract test runs unchanged
across HTTP, browser-core and WebView with no private import.

## 5. Publishing

`dart pub publish` of `8.0.0-dev.1` and the hosted consumer receipt are owned by
the publish lane (`./publish.sh zuraffa_session`), not a code change.