## 8.0.0-dev.72 - 2026-12-30

Release 8.0.0-dev.72: core/codegen 8.0.0-dev.72, zorphy 3.11.8, zuraffa_ci 1.5.13, mutation_test 2.0.11, mutation_gate 0.20.2

## 8.0.0-dev.70 - 2026-12-28

Mono-version alignment to 8.0.0-dev.70 (zuraffa_core ^8.0.0-dev.70, zorphy 3.11.7, zuraffa_ci 1.5.12, mutation_gate 0.20.1, mutation_test 2.0.9).

## 8.0.0-dev.66 - 2026-12-25

8.0.0-dev.66 train line (core/codegen/zuraffa/flutter dev.66), zorphy 3.11.4, mutation_gate 0.19.0, mutation_test 2.0.7, zuraffa_ci 1.5.8.

## 8.0.0-dev.63 - 2026-12-23

dev.63 release: zorphy 3.11.2, zuraffa_ci 1.5.7, mutation_test 2.0.5, mutation_gate 0.18.7

## 8.0.0-dev.61 - 2026-12-23

dev.61 release: zorphy 3.11.1, zuraffa_ci 1.5.5, mutation_test 2.0.4, mutation_gate 0.18.6

## 8.0.0-dev.60 - 2026-12-22

dev.60 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.59 - 2026-12-22

dev.59 release: zorphy 3.11.0, zuraffa_ci 1.5.4, mutation_test 2.0.3, mutation_gate 0.18.5

## 8.0.0-dev.58 - 2026-12-21

- Mono-version fleet alignment to 8.0.0-dev.58; internal dependencies refreshed; xml override 7.1.0.

## 8.0.0-dev.47 - 2026-12-17

8.0.0-dev.47: zorphy 3.9.6 line alignment

## 8.0.0-dev.46 - 2026-12-17

8.0.0-dev.46: carry the closed-upstream fix #2156 so locked consumers can proceed

## 8.0.0-dev.45 - 2026-12-17

Zuraffa 8.0.0-dev.45: zorphy ^3.9.5, zuraffa_core ^8.0.0-dev.45

## 8.0.0-dev.3 - 2026-12-16

8.0.0-dev.3: regenerated the Zorphy entities against zorphy 3.9.x, dropped the unused json_annotation dependency, refreshed the lockfile and rewrote example/README.md for the v8 API (closes #9's stale-state findings). `SessionModule.stop()` now flushes and closes the injected `SecureStoragePort`; `FileSessionStore` reports skipped corrupt entries through a caller-owned callback instead of mutable shared state; `SecureCredentialStorage` bridges the at-rest seam onto zuraffa_core's `SecureCredentialService`. Added strict `analysis_options.yaml`, the `api.txt` golden, the shared `zuraffa_mutation_gate` scope, and hardened CI.

## 8.0.0-dev.2 - 2026-12-04

8.0.0-dev.2: carries the closed-upstream fix #2 (secure session ports for scraper and browser adapters, PR #3) so locked consumers can proceed. Zuraffa constraint moved to ^8.0.0-dev.2.

## 7.6.1 - 2026-11-20

7.6.1: pub.dev score improvements across the fleet — added a pana-recognized example/README.md to 12 packages (zuraffa_observability, session, storage, graphql, minio, tui, ffi, vendure, flutter, inappwebview, ocr, purchase); cleared all analyzer infos in zuraffa and zuraffa_flutter (deprecated flutter/material.dart -> material_ui, withOpacity -> withValues) for 50/50 static analysis.

## 7.6.0 - 2026-11-19

Fleet release 7.6.0: zuraffa_observability moves its OTel base to dartastic_opentelemetry with a sealed test-capture seam + facade re-exports (issue #4); zuraffa_vendure + zuraffa_graphql adopt graphql_plus ^5.3.0; fleet-wide zorphy/zorphy_annotation raised to ^2.5.1 with all entities regenerated from scratch.

## 7.5.0 - 2026-11-15

Release 7.5.0: Signal-backed view-state migration template with SignalScope ownership (#2076); signal listener/subscription cleanup on eager-delivery throw (#2081, #2083); UseCase/StreamUseCase catch-all SEVERE logs now carry the cause (#2077, #2079); dependencies upgraded and pinned to latest resolvable.

## 7.4.2 - 2026-11-13

- Mono-version fleet alignment to 7.4.2; internal dependencies refreshed; xml override 7.1.0.

## 7.4.1 - 2026-11-11

Fleet release 7.4.1: core adds zfa tunnel (Cloudflare-hosted MCP servers), MCP streamable-HTTP transport with usecase tools, blocking lifecycle hooks (#2032), typed tool param coercion (#2061); whole fleet mono-aligned to 7.4.1.

## 7.3.6 - 2026-11-02

- Mono-version fleet alignment to 7.3.6; internal dependencies refreshed; xml override 7.1.0.

## 7.3.2 - 2026-10-31

Mono-version fleet alignment to 7.3.2: outbound send port lands in zuraffa_intents (shareText/shareFiles behind ShareIntentService); the whole family ships at one version.

## 7.3.0 - 2026-10-28

- Mono-version fleet alignment: the whole zuraffa family ships at 7.3.0 together with the core.
- `zuraffa` dependency constraints unified to ^7.3.0; cross-family constraints move with the release.
- Fleet-wide `dependency_overrides: xml: 7.1.0`; README install guides refreshed to 7.3.0.

## 7.2.0 - 2026-10-28

- Mono-version fleet alignment: the whole zuraffa family now ships at the same version as the core.
- `zuraffa` dependency constraint unified to ^7.2.0 across the fleet.
- zuraffa_storage now wraps the maintained `zuraffa_minio` fork instead of the abandoned `minio` package (xml 7 compatible).
- Fleet-wide `dependency_overrides: xml: 7.1.0` policy; README install guides refreshed to the release version.

# Changelog

## 1.2.1 - 2026-09-23

### Fixes

- Raise the `zorphy_annotation` floor to `^2.4.1`, the floor `zuraffa` 7.x itself
  declares. The previous `^2.3.0` floor was unreachable and advertised a version
  this package could never build against.

### Documentation

- Relabel the 1.2.0 notes `### Compatibility` and correct them: widening
  `zuraffa` to `^7.0.1` is not breaking for consumers that declare their own
  `zuraffa` constraint — they keep resolving `zuraffa_session` 1.1.0. 1.2.0 is
  published and immutable, so the corrected notes first ship in this version.
- Keep the `zuraffa` floor at `^7.0.1`: 7.0.1 is the release this package is
  validated against, so 7.0.0 is excluded deliberately.
- Drop the stale path-dependency status text from `README.md` and update the
  `PUBLISH.md` runbook's constraint from `^6.0.0` to `^7.0.1`.
- Remove the duplicate `# Changelog` heading and date the 1.1.0 section.

## 1.2.0 - 2026-09-23

### Compatibility

- Widen the `zuraffa` constraint to `^7.0.1` (was `^6.2.2`) so the package
  resolves alongside the zuraffa 7.x ecosystem. Consumers still on zuraffa 6.x
  keep resolving `zuraffa_session 1.1.0`; upgrade zuraffa to 7.x to take this
  version. `zikzak_inappwebview ^6.0.2` picks this up through its existing
  `zuraffa_session: ^1.1.0` constraint.

## 1.1.0 - 2026-09-09

- **Package renamed from `zikzak_session` (0.2.0)** to `zuraffa_session` —
  same portable-session API, new pub.dev identity aligned with the
  Zuraffa fleet (`zuraffa_permissions`, `zuraffa_auth`, …). Consumers
  migrate by swapping the dependency and the import:
  `package:zikzak_session/zikzak_session.dart` →
  `package:zuraffa_session/zuraffa_session.dart`.
- **Built on the published `zuraffa` framework (^6.2.2)** (was ^6.0.0).
- Full Zuraffa package template: homepage/repository/issue_tracker/topics
  metadata, MIT LICENSE.

## 0.2.0 - 2026-08-27

### Features

- Transportable session API: `SessionManager` facade exposing `save` / `load` / `list` / `delete` plus whole-session `export` / `import` (US transportable sessions).
- `ExportSessionUseCase` / `ImportSessionUseCase` move a `PortableSession` across consumers as a self-contained artifact.
- `PortableSessionArtifact` + `SessionArtifactCodec` bundle cookies + DOM storage into a versioned, integrity-checked, transportable artifact (`encode` / `decode`).
- `SessionValidator` consistency checks applied on `save` and `import`.
- DI: `registerSessionDependencies` now also wires the transport use cases behind `SessionManager`.

### Fixes

- Pin `zuraffa` to `^6.0.0` and add `.pubignore` so the package is ready for pub.dev publish.

### Tests

- Harden transport, validator, and store session tests.

### Chores

- Add MIT LICENSE (publish requirement).

## 0.1.0 - 2026-08-24

### Initial publishable release

- `SessionPort` general contract: `save`, `load(id)`, `list()`, `delete(id)` over `PortableSession` — technology-agnostic, no browser internals exposed (FR-1/FR-7, US4).
- `FileSessionStore(Directory)` implements `SessionPort`; sessions are plain JSON files under `<store>/sessions/<id>.json`; atomic save via `.tmp` then rename (FR-2, FR-009).
- Corruption fail-safety per the test contract: corrupt session file is skipped by `list()` (reported in `lastReadErrors`); a `.tmp` leftover is ignored; a file missing `id` is treated as corrupt; `load()` of a corrupt id returns `null`, never throws (FR-3, SC-005).
- Entities: `PortableSession` (id, name, origin, createdAt, updatedAt, cookies, storage + `copyWith`), `CookieEntry` (name, value, domain, path, expiresAt?, secure, httpOnly), `StorageEntry` (key, value, area, origin) — JSON-serializable via generated `.g.dart` (FR-4).
- `registerSessionDependencies(getIt, storeDir:)` wires the real file-backed stack behind `SessionPort` + the zfa-generated repository/usecase surface (FR-5).
- Publishable: hosted `zuraffa: ^6.0.1` (no path dep, no `dependency_overrides`, no `publish_to: 'none'`) (FR-6).

### Known consumers

- `zikzak_inappwebview` — wires `SessionPort` / `FileSessionStore` behind a `WebViewSessionBridge` for portable cookie+storage state (separate PR).
