---
schema_version: 1
repo: arrrrny/zuraffa_session
layout: single-dart
primary_package: zuraffa_session@8.0.0-dev.66
generated_from_commit: 673a106
existing_example_status: missing
packages:
  - name: zuraffa_session
    path: .
    kind: dart
    example_dir: example
    entrypoint: example/bin/zuraffa_session_example.dart
total_requirements: 8
---

# Example Plan — zuraffa_session

## 1. Package Mission, Ecosystem Role & Repo Rules

- **Mission**: Secure, portable, persistent browser session management for the Zuraffa ecosystem — self-contained cookies + DOM storage artifacts, validation, checksummed transport codec, encrypted local file store, auth-ready v8 lifecycle ports/adapters, mock scenario backend, and legacy `zikzak_session` migrator.
- **Ecosystem role**: Companion runtime package built over `zuraffa_core` (`runtime.dart`) and `zorphy_annotation`. Consumed by browser/webview scraping apps (e.g., `zik_zak`, Zuraffa Browser).
- **Package & barrel inventory**:
  - Package name (`pubspec.yaml`): `zuraffa_session` (`8.0.0-dev.66`, Dart SDK `^3.14.0`).
  - Public barrel:
    - `lib/zuraffa_session.dart` (`package:zuraffa_session/zuraffa_session.dart`) — 89 total symbols (47 primary, 10 Zorphy companion parents / 42 companion symbols).
  - CLI executables: none.
- **Mandatory repo rules** (from `AGENTS.md` and `~/.agents/AGENTS.md`):
  - Zorphy/zfa CLI generation rule: never hand-write `$Entity` specs or hand-edit `*.zorphy.dart` files; generate/refresh them via `zorphy` / `build_runner`.
  - Module-based composition: use `SessionModule` and its typed `SessionScope` — never introduce global service locators.
  - Typed failures & context propagation: official ports accept a trailing `ZfaContext` and return `Result<T, AppFailure>` (note `SessionChecksumException`, `SessionUnsupportedVersionException`, `SessionValidationException`, `SessionFileException` on low-level codec/validator/file seams).
  - Persistent encryption seam warning: `InMemorySecureStorage` is strictly a test double whose envelopes vanish on restart; document this explicitly when showing it offline.
  - Misfire rule: stop on the first misfire, report it to the owning repo, apply a minimal isolated workaround with a link comment, and log it in Section 6.
  - Spelling rule: GitHub owner is `arrrrny` (exactly four `r`s).

## 2. Current Example Audit & Pub.dev Compliance Gap

`example/` currently contains only a snippet `example/README.md` with zero Dart source files and no `example/pubspec.yaml`.

| Check | Current State | Required Target | Gap? |
| ----- | ------------- | --------------- | ---- |
| Example directory location | `example/` exists at package root | Pub.dev-discoverable `example/` inside `zuraffa_session` | No |
| `example/pubspec.yaml` | Missing | `publish_to: none` + `zuraffa_session: { path: ../ }` dependency | Yes |
| `example/README.md` | Stub snippet only | Full feature × surface × assertion table + run commands | Yes |
| Entrypoint (`example/bin/zuraffa_session_example.dart`) | Missing (0 Dart files, 0 lines) | Self-verifying runnable demo exiting non-zero on failure | Yes |
| Headless verification test | Not required (pure Dart package; CLI entrypoint self-verifies) | Optional parity or `dart run` self-verifying exit code 0 | No |
| Primary API coverage | `0 / 47` primary symbols covered | 100% of primary symbols in `zuraffa_session.dart` | Yes |

## 3. Execution & Verification Harness

Exact commands `package-example-build` must run offline and deterministically:

```bash
cd example
# 1. Resolve local path dependencies
dart pub get

# 2. Code generation (only if example adds its own Zorphy types)
# zorphy build

# 3. Format & static analysis
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos

# 4. Run self-verifying example
dart run
```

- **Exit-code & output contract**: Prints `[PASS] REQ-XX: <title>` for each requirement, `[WORKAROUND arrrrny/<repo>#N]` or `[BLOCKED arrrrny/<repo>#N]` if an issue was filed, and ends with `ALL CHECKS PASSED` (exit 0). Any unexpected assertion failure exits non-zero.
- **Offline determinism strategy**: Use isolated `Directory.systemTemp.createTempSync()` directories (deleted in `finally`) for `FileSessionStore`, `SecureSessionFileStore`, and `SessionModule`. Use `InMemorySecureStorage` and `InMemorySessionStore` for deterministic in-process encryption/storage checks, `MockSessionBackend` with all 3 scenario policies (`MockNominalScenario`, `MockFailingScenario`, `MockCrashAfterScenario`) for fault/crash paths, and a loopback `HttpServer` (or fake bridge callbacks) if exercising `HttpSessionAdapter`, `BrowserCoreSessionAdapter`, and `WebViewSessionAdapter`.

## 4. Exhaustive Requirements Matrix

| ID | Package / Barrel | Feature Area | Public Surface | Core Assertions | Status |
| -- | ---------------- | ------------ | -------------- | --------------- | ------ |
| REQ-01 | `zuraffa_session` / `zuraffa_session.dart` | Domain Entities & Companions | `CookieEntry`, `StorageEntry`, `PortableSession`, `PortableSessionArtifact`, `portableSessionArtifactVersion` | Zorphy wire round-trip, `copyWith` null-clearing, equality, artifact schema version check | PASS |
| REQ-02 | `zuraffa_session` / `zuraffa_session.dart` | Validation Layer | `SessionValidator`, `SessionViolation`, `SessionValidationException` | Valid session passes; bad origin/empty ID/invalid cookie/storage emit typed `SessionViolation`s | WORKAROUND(#26) |
| REQ-03 | `zuraffa_session` / `zuraffa_session.dart` | Transport Artifact Codec | `SessionArtifactCodec`, `SessionChecksumException`, `SessionUnsupportedVersionException` | Encode/decode round-trip; tampered checksum triggers `SessionChecksumException`; wrong version triggers `SessionUnsupportedVersionException` | PASS |
| REQ-04 | `zuraffa_session` / `zuraffa_session.dart` | File Store, Manager & Use Cases | `SessionPort`, `FileSessionStore`, `SessionFileException`, `SessionManager`, `ExportSessionUseCase`, `ImportSessionUseCase` | Temp-dir save/load/list/delete/reload durability, export/import bundle round-trip, corrupt file triggers `SessionFileException` | WORKAROUND(#27) |
| REQ-05 | `zuraffa_session` / `zuraffa_session.dart` | Module & Scope DI | `SessionModule`, `SessionScope` | `SessionModule.start()` populates typed `SessionScope`, CRUD through `scope.port`, idempotent `stop()` | PASS |
| REQ-06 | `zuraffa_session` / `zuraffa_session.dart` | v8 Metadata, Material & Telemetry | `SessionFailures`, `SessionMeta`, `SessionMetaExpiry`, `CookieRecord`, `StorageRecord`, `StoragePartition`, `SessionSnapshot`, `SessionSnapshotProjection`, `SessionTelemetry`, `SessionTelemetryLog`, `telemetryOf` | All 6 v8 Zorphy archetypes round-trip, expiry checks, snapshot projection, redacted telemetry log | PASS |
| REQ-07 | `zuraffa_session` / `zuraffa_session.dart` | v8 Secure Stores & Service | `SessionStorePort`, `SecureStoragePort`, `InMemorySecureStorage`, `SecureCredentialStorage`, `InMemorySessionStore`, `SecureSessionFileStore`, `SecureSessionService`, `SessionContract` | Encrypted-at-rest temp-dir file inspection (no plaintext cookie values), key rotation/wipe, `SecureSessionService` + `SessionContract` flows | PASS |
| REQ-08 | `zuraffa_session` / `zuraffa_session.dart` | v8 Adapters, Mock Backend & Migrator | `HttpSessionAdapter`, `BrowserCoreSessionAdapter`, `WebViewSessionAdapter`, `MockScenarioPolicy`, `MockNominalScenario`, `MockFailingScenario`, `MockCrashAfterScenario`, `MockSessionBackend`, `ZikzakSessionMigrator` | Adapter sync/apply flows, all 3 mock scenarios, legacy `zikzak_session` payload migration into v8 format | WORKAROUND(#28) |

### REQ-01: Domain Session Entities & Zorphy Companions

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `CookieEntry`, `StorageEntry`, `PortableSession`, `PortableSessionArtifact`, `portableSessionArtifactVersion`
- **Scenario to Implement**: Construct `CookieEntry`, `StorageEntry`, `PortableSession`, and `PortableSessionArtifact` tagged with `portableSessionArtifactVersion`. Round-trip each through wire codecs (`toWire()` / `fromWire()`), verify value equality, and exercise Zorphy companions (`copyWith` clearing nullable fields).
- **Assertions Required**:
  - All 4 domain Zorphy archetypes round-trip losslessly and match value equality.
  - Nullable fields clear explicitly via `copyWith`.
  - `portableSessionArtifactVersion` matches the artifact's schema version field.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe `fromWire` with missing/wrong-typed nested `cookies` or `storage` entries to confirm boundary error rather than `TypeError`.

### REQ-02: Session Validation & Violation Reporting

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionValidator`, `SessionViolation`, `SessionValidationException`
- **Scenario to Implement**: Run `SessionValidator` on a valid `PortableSession` and on intentionally malformed sessions (blank ID/name, invalid origin scheme, empty cookie name/domain, duplicate keys, inverted timestamps). Inspect emitted `SessionViolation` records and `SessionValidationException`.
- **Assertions Required**:
  - Valid session passes with zero violations.
  - Each malformed case produces specific, descriptive `SessionViolation` entries (and `SessionValidationException` when throwing/enforcing).
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe `http://` vs `https://` vs bare-host origins in `SessionValidator`.

### REQ-03: Artifact Transport Codec, Checksum & Version Guards

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionArtifactCodec`, `SessionChecksumException`, `SessionUnsupportedVersionException`
- **Scenario to Implement**: Encode a `PortableSession` into a `PortableSessionArtifact` / serialized payload with `SessionArtifactCodec` and decode it back cleanly. Tamper with the encoded body to trigger `SessionChecksumException`; alter the version number to trigger `SessionUnsupportedVersionException`.
- **Assertions Required**:
  - Clean encode/decode round-trip matches the original `PortableSession` exactly.
  - Tampered checksum raises `SessionChecksumException`.
  - Unsupported version raises `SessionUnsupportedVersionException`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe malformed JSON or truncated input string to confirm clean typed failure.

### REQ-04: `FileSessionStore`, `SessionManager` & Export/Import Use Cases

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionPort`, `FileSessionStore`, `SessionFileException`, `SessionManager`, `ExportSessionUseCase`, `ImportSessionUseCase`
- **Scenario to Implement**: Create a `FileSessionStore` (implementing `SessionPort`) in a temp directory; drive save, load, list, delete, and missing-key lookup through `SessionManager` with `ZfaContext.root()`. Export a session via `ExportSessionUseCase` and re-import it into a second clean temp directory store via `ImportSessionUseCase`. Write corrupt bytes to a session file and verify `SessionFileException`.
- **Assertions Required**:
  - Re-opening `FileSessionStore` from disk reloads saved sessions intact.
  - `ExportSessionUseCase` → `ImportSessionUseCase` transfers full cookie/storage state cleanly between isolated stores.
  - Corrupt file on disk triggers `SessionFileException`.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe unsafe session IDs (`../escape`, slashes) for path-traversal safety.

### REQ-05: `SessionModule` & `SessionScope` DI Lifecycle

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionModule`, `SessionScope`
- **Scenario to Implement**: Instantiate `SessionModule` with a temp `storeDir` and `InMemorySecureStorage` (explicitly noting it is a test double), call `start(ZfaContext.root())`, obtain the typed `SessionScope`, run save/load/list/delete through `scope.port`, and call `stop()` twice to verify idempotent teardown.
- **Assertions Required**:
  - `start()` returns `Ok` and populates non-null `module.scope`.
  - Services accessed via `SessionScope` execute cleanly without any global locator.
  - Second `stop()` completes safely without throwing.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Confirm `module.scope` is cleared (null) after `stop()`.

### REQ-06: v8 Session Metadata, Material, Snapshot Projection & Telemetry

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionFailures`, `SessionMeta`, `SessionMetaExpiry`, `CookieRecord`, `StorageRecord`, `StoragePartition`, `SessionSnapshot`, `SessionSnapshotProjection`, `SessionTelemetry`, `SessionTelemetryLog`, `telemetryOf`
- **Scenario to Implement**: Construct all 6 v8 Zorphy archetypes (`SessionMeta`, `CookieRecord`, `StorageRecord`, `StoragePartition`, `SessionSnapshot`, `SessionTelemetry`) and round-trip through wire codecs and `copyWith`. Test `SessionMetaExpiry` across active, near-expiry, and expired timestamps; project redacted/safe views via `SessionSnapshotProjection`; record events in `SessionTelemetryLog` using `telemetryOf`; inspect `SessionFailures` factory outputs.
- **Assertions Required**:
  - All 6 Zorphy archetypes round-trip losslessly with working nullable `copyWith` clearing.
  - `SessionMetaExpiry` classifies active vs expired accurately.
  - `SessionSnapshotProjection` and `telemetryOf` / `SessionTelemetryLog` do NOT expose raw cookie/token secret values.
  - `SessionFailures` constructs typed `AppFailure` instances.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Confirm `SessionTelemetry` / `telemetryOf` redact sensitive headers, cookie values, and storage secrets.

### REQ-07: v8 Secure Storage, Encrypted File Store, `SecureSessionService` & `SessionContract`

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `SessionStorePort`, `SecureStoragePort`, `InMemorySecureStorage`, `SecureCredentialStorage`, `InMemorySessionStore`, `SecureSessionFileStore`, `SecureSessionService`, `SessionContract`
- **Scenario to Implement**: Test `InMemorySecureStorage` and `SecureCredentialStorage` (both implementing `SecureStoragePort`), plus `InMemorySessionStore` and `SecureSessionFileStore` (temp dir, implementing `SessionStorePort`). Wire `SecureSessionService` conforming to `SessionContract` and execute full save/load/list/delete/rotate flows. Inspect the written file on disk to prove secrets are NOT stored in plaintext.
- **Assertions Required**:
  - Disk payload written by `SecureSessionFileStore` does not contain raw cookie/token secret substrings.
  - Re-opening `SecureSessionFileStore` with the same `SecureStoragePort` decrypts the exact original `SessionSnapshot`.
  - Missing key / corrupted envelope returns typed `Err(AppFailure)` from `SecureSessionService` without throwing.
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe decrypting a `SecureSessionFileStore` file with a fresh/empty `InMemorySecureStorage` to verify typed decryption failure rather than raw exception.

### REQ-08: v8 Platform Adapters, Mock Scenario Backend & Legacy Migrator

- **Package & Barrel(s)**: `zuraffa_session` — `package:zuraffa_session/zuraffa_session.dart`
- **Target Example File(s)**: `example/bin/zuraffa_session_example.dart`
- **Public Surface Covered**: `HttpSessionAdapter`, `BrowserCoreSessionAdapter`, `WebViewSessionAdapter`, `MockScenarioPolicy`, `MockNominalScenario`, `MockFailingScenario`, `MockCrashAfterScenario`, `MockSessionBackend`, `ZikzakSessionMigrator`
- **Scenario to Implement**: Drive `HttpSessionAdapter` (Cookie/Set-Cookie header sync against loopback/in-memory maps), `BrowserCoreSessionAdapter`, and `WebViewSessionAdapter` through synthetic bridge callbacks. Exercise `MockSessionBackend` under `MockScenarioPolicy` with all 3 scenarios: `MockNominalScenario`, `MockFailingScenario`, and `MockCrashAfterScenario`. Migrate a representative legacy `zikzak_session` payload into a v8 session using `ZikzakSessionMigrator`.
- **Assertions Required**:
  - All 3 adapters convert between `SessionSnapshot` and transport/browser shapes losslessly.
  - `MockNominalScenario` succeeds, `MockFailingScenario` returns typed `Err(AppFailure)`, and `MockCrashAfterScenario` triggers deterministic failure after N operations.
  - `ZikzakSessionMigrator` preserves cookies, storage partitions, and origin metadata (handling malformed legacy payloads with typed failure).
- **Battle-Test Probes (Likely Real Gaps)**:
  - Probe `HttpSessionAdapter` with multiple `Set-Cookie` headers containing attributes (`Path`, `Domain`, `HttpOnly`, `Secure`, `Expires`).

## 5. Public API Coverage Accounting

| Package | Barrel | Total Symbols | Primary Symbols | Zorphy Companions (Parents) | Covered by REQs | Unaccounted |
| ------- | ------ | ------------- | --------------- | --------------------------- | --------------- | ----------- |
| `zuraffa_session` | `zuraffa_session.dart` | `89` | `47` | `42 (10)` | `REQ-01..REQ-08` | `0` |

*Zorphy companion parents in `zuraffa_session.dart` (10 parents, 42 companion symbols): `CookieEntry`, `CookieRecord`, `PortableSession`, `PortableSessionArtifact`, `SessionMeta`, `SessionSnapshot`, `SessionTelemetry`, `StorageEntry`, `StoragePartition`, `StorageRecord`.*

## 6. Gap & Workaround Log

Appended in real time by `package-example-build` whenever a real package or ecosystem misfire is discovered and filed via `/oracle-create-issue`.

| Req ID | Owning Repo | Misfire Summary | Issue (`/oracle-create-issue`) | Workaround / Status |
| ------ | ----------- | --------------- | ------------------------------ | ------------------- |
| REQ-02 | `arrrrny/zuraffa_session` | `SessionValidator.validateViolations` accepts bare-host/non-HTTP(S) origins, inverted timestamps, and duplicate cookie/storage keys | https://github.com/arrrrny/zuraffa_session/issues/26 | WORKAROUND (`.workarounds/session-validator-semantic-checks/workaround.md`) |
| REQ-04 | `arrrrny/zuraffa_session` | `FileSessionStore` and `SecureSessionFileStore` allow path traversal via session `id` (`../escape` writes outside `sessions/`) | https://github.com/arrrrny/zuraffa_session/issues/27 | WORKAROUND (`.workarounds/session-store-path-traversal/workaround.md`) |
| REQ-08 | `arrrrny/zuraffa_session` | `ZikzakSessionMigrator._cookie` throws raw `TypeError` on wrong-typed optional cookie fields and accepts `version <= 0` | https://github.com/arrrrny/zuraffa_session/issues/28 | WORKAROUND (`.workarounds/migrator-unchecked-cookie-casts/workaround.md`) |
