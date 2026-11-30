When a session leaves the store it must survive a round trip through bytes, cross a process boundary, and arrive at a consumer that has never seen it before — without silent corruption. This page documents the two mechanisms that make that guarantee enforceable: the **artifact envelope** (`PortableSessionArtifact`) that defines the on-the-wire shape, and the **canonical-JSON SHA-256 checksum** that binds the envelope to its payload. It covers how the canonical byte sequence is produced deterministically, how the checksum is computed and verified, the two rejection gates applied on decode, and the test evidence that locks each behavior down. Persistence layout and fail-safe file reads are covered separately in [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes) and [Fail-Safe Reads: Corruption Skipping, Error Reporting and Format Version Gating](14-fail-safe-reads-corruption-skipping-error-reporting-and-format-version-gating); the import/export orchestration that consumes this format is in [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution).

## The Artifact Envelope

The transport unit is `PortableSessionArtifact`, a deliberately **hand-written** entity rather than a `zfa`-generated one. The class comment states the reason explicitly: keeping the wire format stable and independent of the generated entity stack, so a regeneration of the CRUD machinery can never silently reshape the serialized bytes. The envelope wraps exactly one `PortableSession` and carries three metadata fields alongside it — `formatVersion`, `exportedAt`, and `checksum` — with `version` pinned as a compile-time constant currently equal to `1`.

| Field | Type | Role |
|-------|------|------|
| `formatVersion` | `int` | Schema version of the artifact; unsupported values are rejected on import |
| `exportedAt` | `int` | Epoch milliseconds at export time |
| `checksum` | `String` | Integrity hash over the canonical session JSON |
| `session` | `PortableSession` | The exactly-one wrapped session |

Serialization is symmetric: `toJson()` emits the four keys in a fixed order, and `fromJson()` reads them back, delegating the nested `session` to `PortableSession.fromJson`. Because the envelope is hand-written, its `toJson`/`fromJson` pair is the single authoritative definition of the wire shape and is not subject to generator drift.

Sources: [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L1-L60)

## Canonical JSON: Why Byte-For-Byte Determinism Matters

A checksum is only reproducible if the same session always serializes to the **same byte sequence**. The codec achieves this by hashing `jsonEncode(session.toJson())` — nothing more. The determinism rests on two facts about the generated serialization chain. First, the `toJson()` extension on `PortableSession` delegates to the generated `_$PortableSessionToJson`, which constructs a `Map<String, dynamic>` literal with a **fixed insertion order** (`id`, `name`, `origin`, `createdAt`, `updatedAt`, `cookies`, `storage`). Second, Dart's `jsonEncode` serializes a map in insertion order, so that literal order becomes the on-the-wire key order. Nested collections follow the same discipline: each `CookieEntry` emits `name, value, domain, path, expiresAt, secure, httpOnly` and each `StorageEntry` emits `key, value, area, origin`, in that fixed order.

The consequence is that two distinct `PortableSession` instances with identical field values — built by different call sites, at different times — produce identical canonical JSON and therefore identical checksums. The test suite names this property directly: `checksum_stable` asserts that two separately constructed instances with the same content hash identically, while a session with different content hashes differently. Note that this canonical form is distinct from `toJsonLean()`, which additionally strips `__typename` keys; the codec path uses the plain `toJson()` and is unaffected by that sanitization.

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L41-L48), [portable_session.g.dart](lib/src/domain/entities/portable_session/portable_session.g.dart#L33-L42), [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L252-L256), [cookie_entry.g.dart](lib/src/domain/entities/cookie_entry/cookie_entry.g.dart#L23-L32), [storage_entry.g.dart](lib/src/domain/entities/storage_entry/storage_entry.g.dart#L20-L26)

## Checksum Computation: SHA-256 over UTF-8

The checksum is a plain SHA-256 digest rendered as its hexadecimal string. The pipeline is `sha256.convert(utf8.encode(_canonicalJson(session))).toString()`: the canonical JSON string is encoded to UTF-8 bytes, hashed with the `crypto` package's `sha256`, and stringified. The `crypto` dependency is declared at `^3.0.7`. There is no salting, no key, and no secret — the checksum is a pure integrity check against accidental or deliberate payload mutation, not an authenticity signature. This is consistent with the package's stated v1 posture that sessions are stored unencrypted and that at-rest encryption is deferred.

```mermaid
flowchart LR
    S[PortableSession] --> TJ["session.toJson()"]
    TJ --> JE["jsonEncode(...)"]
    JE --> CB["canonical JSON string"]
    CB --> U8["utf8.encode(...)"]
    U8 --> H["sha256.convert(...)"]
    H --> HEX[".toString()"]
    HEX --> C["checksum (hex)"]
```

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L43-L48), [pubspec.yaml](pubspec.yaml#L9-L13)

## The Wire Format

The serialized artifact is a single JSON object whose top-level shape is fixed by the envelope's `toJson()`. A representative payload looks like this (values abbreviated):

```json
{
  "formatVersion": 1,
  "exportedAt": 12345,
  "checksum": "<64-character lowercase hex sha256>",
  "session": {
    "id": "s1",
    "name": "Sample",
    "origin": "https://example.com",
    "createdAt": 1000,
    "updatedAt": 2000,
    "cookies": [
      { "name": "c0", "value": "v0", "domain": ".example.com",
        "path": "/", "expiresAt": null, "secure": true, "httpOnly": false }
    ],
    "storage": [
      { "key": "k", "value": "val", "area": "localStorage",
        "origin": "https://example.com" }
    ]
  }
}
```

The `encode` method produces exactly this text via `jsonEncode(artifact.toJson())`, and `decode` is its inverse. The class-level relationship is small and closed: the codec is the only component that computes or verifies checksums, and it depends only on the envelope and the session entity.

```mermaid
classDiagram
    class SessionArtifactCodec {
        +supportedVersion int$
        +computeChecksum(session) String
        +encodeSession(session, exportedAt) PortableSessionArtifact
        +encode(artifact) String
        +decode(source) PortableSessionArtifact
        -_canonicalJson(session) String
    }
    class PortableSessionArtifact {
        +version int$
        +formatVersion int
        +exportedAt int
        +checksum String
        +session PortableSession
        +toJson() Map
        +fromJson(json)$ PortableSessionArtifact
    }
    class PortableSession {
        +id String
        +name String
        +origin String
        +createdAt int
        +updatedAt int
        +cookies List
        +storage List
        +toJson() Map
    }
    SessionArtifactCodec ..> PortableSessionArtifact : produces/consumes
    PortableSessionArtifact o-- PortableSession : wraps exactly one
```

Sources: [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L55-L60), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L61-L63), [session_artifact_test.dart](test/session_artifact_test.dart#L4-L31)

## Encode Path: Wrapping a Session for Transport

`encodeSession` is the single entry point that turns a bare `PortableSession` into a checksummed artifact. It stamps `formatVersion` with `supportedVersion` (which is itself just `PortableSessionArtifact.version`, keeping the codec and the envelope in lockstep), defaults `exportedAt` to the current epoch milliseconds when the caller does not supply one, and computes the checksum over the session. The `export` use case is a thin wrapper: it loads the session by id through the `SessionPort`, throws `SessionNotFoundException` when the id is unknown, and otherwise returns `encodeSession(session)`. Serializing that artifact to a string for the wire is a separate, explicit step (`encode`), which is what the cross-consumer test exercises.

```mermaid
sequenceDiagram
    participant Caller
    participant Export as ExportSessionUseCase
    participant Port as SessionPort
    participant Codec as SessionArtifactCodec
    Caller->>Export: export(id)
    Export->>Port: load(id)
    alt session absent
        Port-->>Export: null
        Export-->>Caller: throw SessionNotFoundException
    else session present
        Port-->>Export: session
        Export->>Codec: encodeSession(session)
        Codec->>Codec: computeChecksum(session)
        Codec-->>Export: artifact
        Export-->>Caller: artifact
    end
```

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L36-L59), [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L13-L27)

## Decode Path: The Two Rejection Gates

`decode` is where an untrusted byte stream is either accepted or rejected, and it applies two gates in strict order before any session is handed back. The first gate is structural and version-based: the decoded JSON must be an object, and its `formatVersion` must be an `int` exactly equal to `supportedVersion` — anything else raises `SessionUnsupportedVersionException`. Only after the version gate passes does the codec construct the artifact and apply the second gate: it **recomputes** the checksum over the freshly parsed session and compares it to the stored `checksum`; a mismatch raises `SessionChecksumException`. Both are recoverable, codec-level exceptions with descriptive messages, not generic `Exception`s, so callers can branch on them precisely.

| Gate | Condition | Exception |
|------|-----------|-----------|
| Structural | Decoded JSON is not an object | `SessionUnsupportedVersionException` |
| Version | `formatVersion` is not an `int` equal to `supportedVersion` | `SessionUnsupportedVersionException` |
| Integrity | Recomputed checksum ≠ stored `checksum` | `SessionChecksumException` |

```mermaid
flowchart TD
    A[decode source] --> B{jsonDecode}
    B --> C{is a Map?}
    C -- no --> X1[SessionUnsupportedVersionException]
    C -- yes --> D{formatVersion == supportedVersion?}
    D -- no --> X1
    D -- yes --> E[PortableSessionArtifact.fromJson]
    E --> F[computeChecksum artifact.session]
    F --> G{expected == artifact.checksum?}
    G -- no --> X2[SessionChecksumException]
    G -- yes --> R[return artifact]
```

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L8-L24), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L65-L91)

## Defense in Depth: Re-Verification on Import

The codec's gates protect the byte-level path, but an artifact can also be constructed **in memory** and passed straight to `import` without ever going through `encode`/`decode`. To close that gap, `ImportSessionUseCase` re-verifies integrity itself before persisting anything: it checks `formatVersion` against `PortableSessionArtifact.version` and recomputes the checksum via the same `computeChecksum`, throwing the identical `SessionUnsupportedVersionException` or `SessionChecksumException` on failure. The in-code comment states the intent — re-verify even for artifacts built in memory. This means the checksum contract is enforced at both the serialization boundary and the use-case boundary, and the two paths share one checksum implementation so they cannot diverge.

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L33)

## Test Evidence and Traceability

Every behavior on this page is pinned by an executable test, and the TDD test list maps each one to its requirement and source file. The artifact round trip (`U5`) and the four codec behaviors (`U1`–`U4`) live in `session_artifact_test.dart`; the transport-level rejection and cross-consumer behaviors (`A2`, `U17`, `U18`) live in `session_transport_test.dart`. The cross-consumer test `A2` is the decisive one for the wire format: it serializes an exported artifact to a string on one store, decodes that string on an independent store, imports it, and asserts the reloaded session is field-for-field identical to the original.

| ID | Behavior | Test |
|----|----------|------|
| U5 | `PortableSessionArtifact` round-trips via `toJson`/`fromJson` | `session_artifact_test.dart::U5 artifact_round_trip` |
| U1 | `encode`→`decode` round-trips an artifact | `session_artifact_test.dart::U1 codec_round_trip` |
| U2 | `computeChecksum` stable for identical content, differs otherwise | `session_artifact_test.dart::U2 checksum_stable` |
| U3 | `decode` rejects a checksum mismatch | `session_artifact_test.dart::U3 checksum_mismatch` |
| U4 | `decode` rejects an unsupported `formatVersion` | `session_artifact_test.dart::U4 version_rejected` |
| A2 | Serialize → decode on an independent store imports identically | `session_transport_test.dart::A2 export_serialize_import_on_different_store` |
| U17 | Importing a checksum-mismatched artifact throws `SessionChecksumException` | `session_transport_test.dart::U17 checksum_mismatch_throws` |
| U18 | Importing an unsupported-version artifact throws `SessionUnsupportedVersionException` | `session_transport_test.dart::U18 version_rejected_throws` |

Sources: [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L38-L51), [test-list.md](specs/001-portable-browser-sessions/tdd/test-list.md#L77-L83), [session_artifact_test.dart](test/session_artifact_test.dart#L36-L106), [session_transport_test.dart](test/session_transport_test.dart#L90-L149)

## Where to Go Next

With the wire format and checksum contract established, the natural next step is the orchestration that sits on top of it — how export loads and wraps, and how import re-verifies, resolves id collisions non-destructively, and normalizes before saving — in [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution). For the field-level rules that determine what a valid `session` payload may contain (and therefore what the checksum covers after normalization), see [Validation and Normalization Rules for Saves and Imports](17-validation-and-normalization-rules-for-saves-and-imports). To understand why the envelope is hand-written while the session it wraps is generated, see [Zorphy Entity Code Generation and the Part-File Convention](18-zorphy-entity-code-generation-and-the-part-file-convention) and [Clean Architecture Layers and the Generated vs Hand-Written Boundary](9-clean-architecture-layers-and-the-generated-vs-hand-written-boundary).