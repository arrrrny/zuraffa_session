Export and import are the two operations that let a session leave the machine that produced it and be reconstituted somewhere else without ever trusting the payload it receives. This page dissects `ExportSessionUseCase` and `ImportSessionUseCase` as a matched pair: how export produces a self-contained, checksummed artifact, and how import treats that artifact as hostile input — re-verifying its version and integrity, resolving identifier collisions without destroying existing data, and normalizing before persistence. The scope here is the use-case layer and its immediate collaborators; the wire format itself is covered in [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums), and the low-level normalization rules in [Validation and Normalization Rules for Saves and Imports](17-validation-and-normalization-rules-for-saves-and-imports).

## The Transport Pair at a Glance

The two use cases are deliberately asymmetric. Export is a thin, optimistic read-and-wrap: it assumes the local store is trustworthy and simply packages what it finds. Import is a thick, defensive pipeline: it assumes nothing about its input and runs it through a gauntlet of version gating, checksum verification, collision resolution, and validation before a single byte is persisted. This asymmetry is the central design decision of the transport layer, and it exists because the trust boundary sits entirely on the import side — an artifact can be hand-edited, truncated, or produced by an incompatible future version of the package.

```mermaid
flowchart LR
    subgraph Export["ExportSessionUseCase (optimistic)"]
        E1["port.load(id)"] --> E2{"session == null?"}
        E2 -- yes --> E3["throw SessionNotFoundException"]
        E2 -- no --> E4["codec.encodeSession(session)"]
    end
    subgraph Import["ImportSessionUseCase (defensive)"]
        I1{"formatVersion<br/>supported?"} -- no --> I2["throw SessionUnsupported<br/>VersionException"]
        I1 -- yes --> I3{"checksum<br/>matches?"}
        I3 -- no --> I4["throw SessionChecksum<br/>Exception"]
        I3 -- yes --> I5{"id collides?"}
        I5 -- yes --> I6["rename to __imported / __imported_N"]
        I5 -- no --> I7["keep id"]
        I6 --> I8["validateAndNormalize"]
        I7 --> I8
        I8 --> I9["port.save(normalized)"]
    end
    E4 --> I1
```

Sources: [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L15-L28), [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L55)

## Export: Load, Fail-Fast, Wrap

The export use case holds a single dependency, the `SessionPort`, and does exactly three things: load the session by id, fail fast if it is absent, and hand the session to the codec for wrapping. The fail-fast contract is expressed through a dedicated `SessionNotFoundException` that carries the offending id, so callers can distinguish "nothing stored here" from other failures. Because the port's `load` returns `null` for both genuinely absent and unreadable/corrupt sessions, export inherits the store's fail-safe read semantics for free — a corrupt session simply reports as not-found rather than crashing the export.

The wrapping step delegates entirely to `SessionArtifactCodec.encodeSession`, which stamps the artifact with the current `formatVersion`, an `exportedAt` timestamp in epoch milliseconds, and the integrity `checksum` computed over the session's canonical JSON. Export never mutates the session; the artifact embeds the very same `PortableSession` instance that was loaded, which is why a round-trip test can assert byte-for-byte JSON equality between the original and the imported copy.

Sources: [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L5-L28), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L50-L59)

## Import: The Defensive Pipeline

Import is where the transport layer earns its complexity. The use case receives a `PortableSessionArtifact` that may have been built in memory, decoded off the wire, or fabricated by an attacker, and it runs four sequential gates before persisting. The ordering matters: version is checked first because it is the cheapest and most fundamental incompatibility, then integrity, then collision, then validation.

| Order | Gate | Failure Mode | Exception |
|-------|------|--------------|-----------|
| 1 | Format version equals `PortableSessionArtifact.version` | Future/unknown schema | `SessionUnsupportedVersionException` |
| 2 | Recomputed checksum equals artifact checksum | Tampered or corrupt payload | `SessionChecksumException` |
| 3 | Identifier collision resolved non-destructively | Existing session would be clobbered | none (renamed) |
| 4 | `validateAndNormalize` | Structurally invalid session | `SessionValidationException` |

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L53), [session_validator.dart](lib/src/domain/validation/session_validator.dart#L4-L10)

### Integrity Re-Verification, Even In-Memory

The most subtle line in the use case is the comment that it re-verifies integrity "even for artifacts built in-memory (not via the codec)." The codec's `decode` already verifies checksum and version for wire bytes, but an artifact constructed directly in Dart — as the collision and tamper tests do — never passes through `decode`. Import therefore recomputes the checksum itself via `codec.computeChecksum(artifact.session)` and compares it against the artifact's declared `checksum`. This makes the use case the single authoritative verification point regardless of how the artifact arrived, closing the gap where a caller might hand-build an artifact and skip codec validation entirely.

The checksum is a SHA-256 over the canonical JSON of the session alone — not the whole artifact. A meaningful consequence is that mutating `exportedAt` would not be caught by the checksum, but `formatVersion` is gated separately and the session payload is fully covered, so the tamper surface that matters is protected.

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L33), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L46-L48), [session_transport_test.dart](test/session_transport_test.dart#L111-L129)

### Collision Resolution: Never Overwrite

When the incoming session's id already exists in the target store, import refuses to overwrite. Instead it registers the newcomer under a derived unique id: first `<id>__imported` with name `<name> (imported)`, and if that too collides, `<id>__imported_1`, `<id>__imported_2`, and so on, incrementing until a free id is found. Both the id and the human-readable name are adjusted so the provenance of the imported copy is obvious in listings. The original session is left completely untouched — a non-destructive guarantee that the collision test locks down by asserting the original still loads under its original id with its original origin, while the import loads under its new id with the incoming origin.

Note the ordering nuance: collision resolution mutates the session *after* the checksum has already been verified against the original `artifact.session`. This is correct — integrity is asserted over what was received, and the rename is a legitimate post-verification transformation applied to the copy that gets persisted.

```mermaid
flowchart TD
    A["artifact.session.id = 'a'"] --> B{"load('a') != null?"}
    B -- no --> C["persist as 'a'"]
    B -- yes --> D["try 'a__imported'"]
    D --> E{"load('a__imported') != null?"}
    E -- no --> F["persist as 'a__imported'"]
    E -- yes --> G["try 'a__imported_1', _2, ..."]
    G --> H["persist at first free id"]
```

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L35-L50), [session_transport_test.dart](test/session_transport_test.dart#L151-L170)

### Normalize, Then Persist

After the id is settled, import runs the session through `SessionValidator.validateAndNormalize`, which throws `SessionValidationException` on any structural problem (empty id/name/origin, empty cookie name/domain, unknown storage area) and otherwise returns a normalized copy — empty cookie paths become `/` and storage-area casing is canonicalized. Only the normalized session is handed to `port.save`. This means an imported session is held to exactly the same standard as a locally saved one, closing the loop between the transport path and the ordinary save path.

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L52-L54), [session_validator.dart](lib/src/domain/validation/session_validator.dart#L70-L94)

## Facade Wiring and the Locked-Down Contract

Both use cases are instantiated inside `SessionManager`, the consumer-facing facade: export takes the port, and import takes the port plus a `SessionValidator` (a shared instance is used for both the manager's own save path and the import path). The manager exposes them as `export(id)` and `import(artifact)`, so a consumer never touches the use cases directly. The transport test suite pins the observable contract: export yields a self-contained artifact and fails fast on unknown ids (U13/U16), import round-trips across independent stores and even across a serialize/decode boundary (U14/A2), tampered checksums and unsupported versions are rejected (U17/U18), collisions are resolved non-destructively (U20), and DI resolves a working manager (U23).

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L20-L56), [session_transport_test.dart](test/session_transport_test.dart#L48-L108), [session_transport_test.dart](test/session_transport_test.dart#L201-L214)

## Where to Go Next

For the byte-level details of the artifact envelope and the canonical-JSON hashing that both use cases depend on, read [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums). For the full set of validation and normalization rules that import enforces at its final gate, continue to [Validation and Normalization Rules for Saves and Imports](17-validation-and-normalization-rules-for-saves-and-imports). To see the end-to-end consumer walkthrough of saving and shuttling artifacts between stores, return to the hands-on guide [Exporting and Importing Transportable Session Artifacts](4-exporting-and-importing-transportable-session-artifacts).