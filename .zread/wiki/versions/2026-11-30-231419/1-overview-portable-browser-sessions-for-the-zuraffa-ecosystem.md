This page is your entry point to **zuraffa_session**, a standalone Dart package that gives the Zuraffa ecosystem a shared, portable way to save and restore browser session state. It explains what the package is, the problem it solves, how its pieces fit together, and where to go next. No prior exposure to the codebase is assumed — every concept is introduced from first principles, and each section ends with references to the exact source files so you can verify the claims yourself.

Sources: [README.md](README.md#L14-L18), [zuraffa_session.dart](lib/zuraffa_session.dart#L1-L18)

## What Is a Portable Browser Session?

A **portable browser session** is a self-contained snapshot of a webview's signed-in state — specifically its **cookies** (the small key/value tokens a site uses to recognize you) and its **DOM storage** (key/value data a web page keeps in the browser). The word *portable* carries two promises: the snapshot is **self-contained** (it needs nothing outside itself to be understood) and **relocatable** (it can be copied to another folder, machine, or consumer and still load correctly). The package models one snapshot as a `PortableSession` entity holding an id, a human name, the target site origin, creation/update timestamps, a list of `CookieEntry` objects, and a list of `StorageEntry` objects.

Sources: [portable_session.dart](lib/src/domain/entities/portable_session/portable_session.dart#L11-L21), [cookie_entry.dart](lib/src/domain/entities/cookie_entry/cookie_entry.dart#L9-L19), [storage_entry.dart](lib/src/domain/entities/storage_entry/storage_entry.dart#L9-L16)

## Why the Package Exists

The motivating pain point is concrete: the `forklift` orchestrator spawns multiple cloaked browsers, and today those browsers **lose all session state on restart**, forcing re-authentication and breaking automation flows. Because `zuraffa_session` is a standalone package rather than code buried inside one plugin, any consumer in the ecosystem — starting with `zikzak_inappwebview` — can read and write the **same** session store, so a session saved by one consumer is loadable by another. The package is versioned in lockstep with the wider Zuraffa fleet (currently **7.6.1**) and is still under active development against spec `001-portable-browser-sessions`.

Sources: [spec.md](specs/001-portable-browser-sessions/spec.md#L19-L23), [spec.md](specs/001-portable-browser-sessions/spec.md#L49-L53), [README.md](README.md#L97-L99), [CHANGELOG.md](CHANGELOG.md#L1-L3)

## Architecture at a Glance

The package follows **Clean Architecture**, split into a domain layer (contracts and rules), a data layer (persistence and transport), and a composition root (dependency injection). The single most important idea for a beginner to grasp is the **seam** between the consumer-facing facade and the technology-agnostic contract: your application talks to `SessionManager` and `SessionPort`, and never to files, JSON, or browser internals. The diagram below shows how a request flows from your app down to a JSON file on disk; read it top-to-bottom, where each arrow means "calls" and the dotted arrow means "is implemented by."

```mermaid
graph TD
    subgraph Consumer["Consumer Application"]
        APP["Your app or plugin<br/>(zikzak_inappwebview, forklift)"]
    end
    subgraph Facade["Facade"]
        SM["SessionManager<br/>save / load / list / delete<br/>export / import"]
    end
    subgraph Domain["Domain Layer — contracts and rules"]
        PORT["SessionPort<br/>technology-agnostic contract"]
        VAL["SessionValidator<br/>validate + normalize"]
        EXP["ExportSessionUseCase"]
        IMP["ImportSessionUseCase"]
    end
    subgraph Data["Data Layer — persistence and transport"]
        STORE["FileSessionStore<br/>one JSON file per session"]
        BRIDGE["PortableSessionFileDataSource<br/>generated-contract bridge"]
        CODEC["SessionArtifactCodec<br/>SHA-256 checksum"]
    end
    FILES[("storeDir/sessions/*.json")]

    APP --> SM
    SM --> PORT
    SM --> VAL
    SM --> EXP
    SM --> IMP
    PORT -. implemented by .-> STORE
    STORE --> FILES
    EXP --> CODEC
    IMP --> CODEC
    BRIDGE --> STORE
```

Three layers carry the design. The **domain layer** holds the `SessionPort` contract, the `SessionManager` facade, the `SessionValidator` rules, and the export/import use cases — all pure Dart with no filesystem or browser dependency. The **data layer** holds `FileSessionStore` (the real `SessionPort` implementation), `SessionArtifactCodec` (the checksummed transport format), and `PortableSessionFileDataSource` (a thin adapter onto the generated stack). The **composition root**, `registerSessionDependencies`, wires these together onto a `GetIt` service locator so both the port surface and the generated repository/usecase surface share one store.

Sources: [session_di.dart](lib/src/di/session/session_di.dart#L13-L49), [session_manager.dart](lib/src/domain/session/session_manager.dart#L8-L27), [zuraffa_session.dart](lib/zuraffa_session.dart#L20-L45)

## The Core Building Blocks

Five components do the real work. The table below summarizes each one's responsibility and the file where it lives, so you can navigate the codebase by role rather than by folder.

| Component | Role | Key Behaviors | Source |
|---|---|---|---|
| `SessionManager` | Consumer-facing facade | save/load/list/delete plus export/import; validates and normalizes on save | [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L57) |
| `SessionPort` | Technology-agnostic contract | save/load/list/delete with no browser or filesystem internals exposed | [session_port.dart](lib/src/domain/session/session_port.dart#L10-L31) |
| `FileSessionStore` | File-backed store | One JSON file per session; atomic tmp-and-rename writes; fail-safe reads | [file_session_store.dart](lib/src/data/session/file_session_store.dart#L17-L124) |
| `SessionValidator` | Validation and normalization | Non-fatal validation; empty cookie path defaults to `/`; storage areas canonicalized | [session_validator.dart](lib/src/domain/validation/session_validator.dart#L19-L94) |
| `SessionArtifactCodec` | Transport integrity | Versioned, SHA-256-checksummed artifact encode/decode | [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L35-L91) |

The `SessionManager` is deliberately thin: it delegates persistence to the `SessionPort` and transport to the export/import use cases, adding only validation on the save path. The `SessionPort` is the durable abstraction — its doc comment states that when Zuraffa eventually ships its own generic Session interface, this port becomes **one adapter of it** rather than a rewrite. The `FileSessionStore` is where durability lives: each save writes to a `.tmp` file and renames it, so the rename is the commit point and a mid-write crash never leaves a half-written session.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L29-L56), [session_port.dart](lib/src/domain/session/session_port.dart#L5-L9), [file_session_store.dart](lib/src/data/session/file_session_store.dart#L32-L44)

## The Data Model

Everything persisted is one of three generated entities. `PortableSession` is the aggregate root; it contains many `CookieEntry` and `StorageEntry` items. The table lists every field with its meaning.

| Entity | Field | Type | Meaning |
|---|---|---|---|
| `PortableSession` | `id` | String | Unique session identifier (also the JSON filename) |
| | `name` | String | Human-readable label |
| | `origin` | String | Target site origin, e.g. `https://app.example.com` |
| | `createdAt` / `updatedAt` | int | Epoch-millisecond timestamps |
| | `cookies` | List\<CookieEntry\> | Cookie tokens belonging to the session |
| | `storage` | List\<StorageEntry\> | DOM storage key/value entries |
| `CookieEntry` | `name`, `value`, `domain`, `path` | String | Cookie identity and scope |
| | `expiresAt` | int? | Optional expiry (epoch ms) |
| | `secure`, `httpOnly` | bool | Cookie flags |
| `StorageEntry` | `key`, `value`, `area`, `origin` | String | Storage entry; `area` is `localStorage` or `sessionStorage` |

These entities are **auto-generated by Zorphy** from `@Zorphy` annotations, each with `part` files for JSON serialization and comparison. That generated origin matters because it defines the boundary between code you regenerate and code you hand-write — a boundary explored in depth on the [Clean Architecture Layers and the Generated vs Hand-Written Boundary](9-clean-architecture-layers-and-the-generated-vs-hand-written-boundary) page and the [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry) page.

Sources: [portable_session.dart](lib/src/domain/entities/portable_session/portable_session.dart#L1-L21), [cookie_entry.dart](lib/src/domain/entities/cookie_entry/cookie_entry.dart#L1-L19), [storage_entry.dart](lib/src/domain/entities/storage_entry/storage_entry.dart#L1-L16)

## Transportable Artifacts

Beyond local persistence, the package can move a session across consumers, machines, or backup media as a **versioned, checksummed artifact**. `SessionManager.export(id)` loads a session and wraps it in a `PortableSessionArtifact` carrying a `formatVersion`, an `exportedAt` timestamp, a SHA-256 `checksum` over the canonical session JSON, and the session itself. On the receiving side, `import` **re-verifies** the checksum and version before saving, and resolves id collisions non-destructively — a colliding import is registered under a new id such as `browser-a__imported`, so an existing session is never overwritten. A tampered checksum or unsupported version is rejected with `SessionChecksumException` or `SessionUnsupportedVersionException`.

Sources: [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L3-L31), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L65-L91), [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L55)

## Project Structure

The `lib/src` tree mirrors the Clean Architecture split: `domain` holds contracts, entities, and rules; `data` holds the store, codec, and generated-stack bridge; `di` is the composition root. Generated files (`.g.dart`, `.zorphy.dart`) sit beside their source entities.

```
lib/
├── zuraffa_session.dart              # Public library — re-exports the whole surface
└── src/
    ├── domain/
    │   ├── entities/                 # PortableSession, CookieEntry, StorageEntry, Artifact
    │   ├── repositories/             # Generated repository contract
    │   ├── session/                  # SessionPort (contract) + SessionManager (facade)
    │   ├── usecases/                 # Generated CRUD + transport (export/import)
    │   └── validation/               # SessionValidator
    ├── data/
    │   ├── datasources/              # Generated datasource interface (+ stub remote)
    │   ├── repositories/             # Generated repository implementation
    │   ├── session/                  # FileSessionStore + PortableSessionFileDataSource
    │   └── transport/                # SessionArtifactCodec
    └── di/                           # Composition root — registerSessionDependencies
```

Sources: [zuraffa_session.dart](lib/zuraffa_session.dart#L20-L45), [session_di.dart](lib/src/di/session/session_di.dart#L33-L49)

## Package Status and Compatibility

`zuraffa_session` is published as a standalone Dart package (SDK `^3.11.0`) depending on `crypto`, `json_annotation`, `zorphy_annotation`, and the hosted `zuraffa: ^7.6.1` constraint. Its `pubspec` topics advertise its domain — sessions, browser, webview, cookies, zuraffa — and the fleet pins a shared `xml: 7.1.0` override so transitive graphs resolve cleanly. The package is under active development, so expect the surface to evolve alongside the Zuraffa fleet's mono-version releases.

Sources: [pubspec.yaml](pubspec.yaml#L1-L36), [README.md](README.md#L97-L99)

## Where to Go Next

If you are new, follow this progression through the catalog. Start by installing the package and running a first session, then move through the hands-on walkthroughs before diving into the deep-dive architecture pages.

1. [Quick Start: Installing the Package and Running Your First Session](2-quick-start-installing-the-package-and-running-your-first-session) — install and run the minimal end-to-end flow.
2. [Saving, Restoring, Listing and Deleting Sessions Across Restarts](3-saving-restoring-listing-and-deleting-sessions-across-restarts) — the core CRUD lifecycle.
3. [Exporting and Importing Transportable Session Artifacts](4-exporting-and-importing-transportable-session-artifacts) — move sessions across consumers with integrity checks.
4. [Registering the Session Stack with Dependency Injection](5-registering-the-session-stack-with-dependency-injection) — wire the stack onto `GetIt`.
5. [Clean Architecture Layers and the Generated vs Hand-Written Boundary](9-clean-architecture-layers-and-the-generated-vs-hand-written-boundary) — understand which code is generated and which is yours.