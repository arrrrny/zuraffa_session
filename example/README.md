# zuraffa_session example

Self-verifying, offline, deterministic runnable example covering 100% of the
primary public API exported by `package:zuraffa_session/zuraffa_session.dart`.

## Setup & Run

```bash
cd example
dart pub get
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart run
```

The runner prints one line per requirement (`[PASS]` or `[WORKAROUND ...]`),
exits non-zero on any unexpected assertion failure, and finishes with
`ALL CHECKS PASSED`.

> **Import collision note**: Both `package:zuraffa_core/runtime.dart` and
> `package:zuraffa_session/zuraffa_session.dart` export a `SessionService`
> symbol. Import `package:zuraffa_core/runtime.dart hide SessionService;` when
> using both barrels in the same file.
>
> **Persistent encryption seam warning**: `InMemorySecureStorage` used in this
> offline example is strictly a deterministic test double whose envelopes vanish
> on restart. Production callers must inject a persistent `SecureStoragePort`
> (Keychain, Keystore, or encrypted file).

## Feature × Public Surface × Assertion Matrix

| ID | Feature Area | Public Surface | Assertions Verified | Status |
| -- | ------------ | -------------- | ------------------- | ------ |
| REQ-01 | Domain Entities & Companions | `CookieEntry`, `StorageEntry`, `PortableSession`, `PortableSessionArtifact`, `portableSessionArtifactVersion` | Strict wire round-trip, equality, `copyWith` nullable clearing, schema version match, `BoundaryErr` on malformed nested fields | PASS |
| REQ-02 | Validation Layer | `SessionValidator`, `SessionViolation`, `SessionValidationException` | Valid session passes; blank/invalid fields emit typed `SessionViolation` pointers; `validateAndNormalize` throws & normalizes defaults; semantic gaps documented | WORKAROUND (`#26`) |
| REQ-03 | Transport Artifact Codec | `SessionArtifactCodec`, `SessionChecksumException`, `SessionUnsupportedVersionException` | Clean encode/decode round-trip; tampered checksum/payload throws `SessionChecksumException`; wrong version throws `SessionUnsupportedVersionException`; truncated/missing fields throw `FormatException`; non-object JSON rejected cleanly | PASS |
| REQ-04 | File Store, Manager & Use Cases | `SessionPort`, `FileSessionStore`, `SessionFileException`, `SessionManager`, `ExportSessionUseCase`, `ImportSessionUseCase` | Temp-dir save/reload durability, list/delete/missing lookup, cross-store export/import, collision suffix (`__imported`), corrupt file `onReadError`, `SessionFileException`; path-traversal gap documented | WORKAROUND (`#27`) |
| REQ-05 | Module & Scope DI | `SessionModule`, `SessionScope` | `start()` builds typed `SessionScope`, idempotent repeated `start()`, CRUD via `scope.port`, idempotent `stop()` clears `scope`, terminal `start()` after `stop()` returns `Err` | PASS |
| REQ-06 | v8 Metadata, Material & Telemetry | `SessionFailures`, `SessionMeta`, `SessionMetaExpiry`, `CookieRecord`, `StorageRecord`, `StoragePartition`, `SessionSnapshot`, `SessionSnapshotProjection`, `SessionTelemetry`, `SessionTelemetryLog`, `telemetryOf` | Strict wire round-trips for all 6 archetypes, `copyWith` null clearing, expiry boundary checks, secret-free metadata projections & telemetry logs, typed redacted `SessionFailures` | PASS |
| REQ-07 | v8 Secure Stores & Service | `SessionStorePort`, `SecureStoragePort`, `InMemorySecureStorage`, `SecureCredentialStorage`, `InMemorySessionStore`, `SecureSessionFileStore`, `SessionService`, `SessionContract` | `InMemorySecureStorage` & `SecureCredentialStorage` CRUD/corrupt JSON handling, `InMemorySessionStore` lazy expiry/corruption, `SecureSessionFileStore` no-plaintext-on-disk inspection, fresh-key `Ok(null)` for a never-saved id / `session.corrupt` for a mirror-without-envelope (lost key), corrupt-envelope `session.corrupt`, profile-isolated `SessionService`, `SessionContract` polymorphism | PASS |
| REQ-08 | v8 Adapters, Mock Backend & Migrator | `HttpSessionAdapter`, `BrowserCoreSessionAdapter`, `WebViewSessionAdapter`, `MockScenarioPolicy`, `MockNominalScenario`, `MockFailingScenario`, `MockCrashAfterScenario`, `MockSessionBackend`, `ZikzakSessionMigrator` | All 3 adapters satisfy `SessionContract`, all 3 mock scenarios (`nominal`, `failing`, `crash-after(2)`), legacy fixture migration, unsupported version & wrong-typed `cookies` errors; unchecked cookie casts & `version <= 0` gap documented | WORKAROUND (`#28`) |

## Known Gaps & Workarounds

| Req | Issue | Summary | Workaround Record |
| --- | ----- | ------- | ----------------- |
| REQ-02 | [arrrrny/zuraffa_session#26](https://github.com/arrrrny/zuraffa_session/issues/26) | `SessionValidator.validateViolations` accepts bare-host/non-HTTP(S) origins, inverted timestamps, and duplicate cookie/storage keys | [workaround.md](../.workarounds/session-validator-semantic-checks/workaround.md) |
| REQ-04 | [arrrrny/zuraffa_session#27](https://github.com/arrrrny/zuraffa_session/issues/27) | `FileSessionStore` and `SecureSessionFileStore` allow path traversal via session `id` (`../escape` writes outside `sessions/`) | [workaround.md](../.workarounds/session-store-path-traversal/workaround.md) |
| REQ-08 | [arrrrny/zuraffa_session#28](https://github.com/arrrrny/zuraffa_session/issues/28) | `ZikzakSessionMigrator._cookie` throws raw `TypeError` on wrong-typed optional cookie fields and accepts `version <= 0` | [workaround.md](../.workarounds/migrator-unchecked-cookie-casts/workaround.md) |
