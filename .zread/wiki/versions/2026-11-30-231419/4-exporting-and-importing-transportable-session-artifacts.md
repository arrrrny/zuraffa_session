Export and import are the two operations that turn a session from something bound to one store into something you can carry: a single self-contained value you can serialize to text, drop into a backup file, hand to another process, or move to another machine. This page is a hands-on walkthrough of that round trip using the public API — `SessionManager.export`, `SessionManager.import`, and `SessionArtifactCodec` — plus the exact failure modes and collision behavior you should expect in production code. It deliberately stays at the usage level; the wire format internals, the use-case wiring, and the full validation ruleset each have their own deep-dive pages linked at the end.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L49-L56), [zuraffa_session.dart](lib/zuraffa_session.dart#L31-L37)

## What You Need Before You Start

Export and import are methods on `SessionManager`, not on the `SessionPort`, so you need a manager rather than a bare store. The manager takes a `SessionPort`; in the repository's own tests that is a `FileSessionStore` rooted at a directory, and in an application it is normally resolved from the service locator after registration. Both construction paths are covered in [Saving, Restoring, Listing and Deleting Sessions Across Restarts](3-saving-restoring-listing-and-deleting-sessions-across-restarts) and [Registering the Session Stack with Dependency Injection](5-registering-the-session-stack-with-dependency-injection). The only other prerequisite is that the session you want to export already exists in the store, because export reads through the port rather than accepting a session object directly.

Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L14-L27), [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L23-L27)

## The Artifact You Are Moving Around

Everything you export is a `PortableSessionArtifact`: a hand-written, versioned envelope wrapping exactly one `PortableSession`. It is hand-written rather than generated specifically so the wire format stays stable and independent of the generated entity stack, which matters because the artifact is the one type two different consumers must agree on. The envelope carries four fields, and each one exists for a concrete reason.

| Field | Type | Purpose |
| --- | --- | --- |
| `formatVersion` | `int` | Schema version of the envelope. This package emits and accepts only `1` (`PortableSessionArtifact.version`). |
| `exportedAt` | `int` | Epoch milliseconds captured at export time; useful for backup ordering and audit trails. |
| `checksum` | `String` | SHA-256 over the canonical JSON of the wrapped session, verified again on import. |
| `session` | `PortableSession` | The one and only wrapped session — cookies plus DOM storage. |

Sources: [portable_session_artifact.dart](lib/src/domain/entities/portable_session_artifact/portable_session_artifact.dart#L3-L31)

## Step 1 — Export a Stored Session

`export(id)` loads the session under that id through the port and wraps it in a fresh artifact. It is a pure read: nothing in the store is mutated, so exporting the same id twice yields two artifacts with identical sessions and checksums but different `exportedAt` stamps. If the id does not exist, export fails fast with `SessionNotFoundException` rather than returning a null artifact, which means you can call it without a null check and handle the miss as an exceptional case.

```dart
final artifact = await manager.export('browser-a');
// artifact.formatVersion == PortableSessionArtifact.version (1)
// artifact.checksum is a 64-char SHA-256 hex digest
```

Sources: [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L5-L27), [session_transport_test.dart](test/session_transport_test.dart#L48-L69)

## Step 2 — Serialize the Artifact to Wire Text

An artifact in memory is not yet transportable across a process or a network boundary; for that you need bytes. `SessionArtifactCodec.encode` produces a JSON string from the artifact, and this string is the thing you actually persist, transmit, or paste. Keeping serialization in a codec rather than on the artifact itself means the wire representation can evolve without touching the domain type, and it gives you one obvious place where a receiver's parsing can fail.

```dart
const codec = SessionArtifactCodec();
final wire = codec.encode(artifact); // JSON string — safe to write to a file
```

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L61-L63), [README.md](README.md#L73-L75)

## Step 3 — Decode on the Receiving Side

The consumer calls `decode(wire)`. Decode is not a plain parse: it rejects a payload that is not a JSON object, rejects any `formatVersion` other than the supported one, and then recomputes the checksum over the decoded session and compares it to the stored value. A mismatch throws `SessionChecksumException`. The practical consequence is that a truncated or hand-edited payload never reaches your store as a plausible-looking session — it stops at the codec.

```dart
final received = codec.decode(wire); // throws before returning on bad input
```

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L65-L91), [session_artifact_test.dart](test/session_artifact_test.dart#L76-L106)

## Step 4 — Import into the Target Store

`import(artifact)` is the write side. It re-verifies the format version and checksum a second time — deliberately, because an artifact can be constructed in memory and handed to `import` without ever passing through `decode` — then resolves any id collision, validates and normalizes the session, saves it, and returns the session that was actually registered. Always use the returned value rather than `artifact.session`: under collision the returned id and name differ from the incoming ones.

```dart
final imported = await manager.import(received);
final reloaded = await manager.load(imported.id); // confirm the write landed
```

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L55), [session_transport_test.dart](test/session_transport_test.dart#L72-L88)

## The Whole Round Trip in One Picture

The diagram below shows the two-consumer path end to end. Read it left to right: the producer side never touches the consumer's store, and the only thing crossing the boundary is the encoded wire string. This is the shape the repository's own cross-boundary test locks down, using two independent `FileSessionStore` directories that share nothing but the package.

```mermaid
sequenceDiagram
    participant P as Producer (store A)
    participant C as SessionArtifactCodec
    participant R as Consumer (store B)

    P->>P: save(session)
    P->>C: export(id) → encodeSession
    C-->>P: PortableSessionArtifact (v1 + checksum)
    P->>C: encode(artifact)
    C-->>P: wire (JSON string)
    Note over P,R: only the wire string crosses the boundary
    R->>C: decode(wire)
    C-->>R: verified artifact (or throws)
    R->>R: import(artifact) → re-verify, resolve collision, save
    R-->>R: load(imported.id) → identical session
```

Sources: [session_transport_test.dart](test/session_transport_test.dart#L90-L109), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L50-L59)

## In-Memory Artifact vs. Wire Bytes

A frequent source of confusion is that "export" produces two different things depending on whether you stop at the artifact or continue to the encoded string. The table below makes the distinction explicit, because the choice determines which failures you can even encounter.

| | `export(id)` result | `codec.encode(artifact)` result |
| --- | --- | --- |
| Type | `PortableSessionArtifact` | `String` (JSON) |
| Crosses a process boundary? | No | Yes |
| Can be tampered with in transit? | Only by in-process code | Yes — hence checksum verification on decode |
| Failure modes | `SessionNotFoundException` | None in practice; serialization of a valid artifact |
| Typical use | Same-process handoff, backup object, tests | Files, network payloads, clipboard, cross-machine transfer |

Sources: [export_session_usecase.dart](lib/src/domain/usecases/transport/export_session_usecase.dart#L13-L27), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L26-L63)

## Id Collisions Are Resolved, Never Overwritten

Import is non-destructive by design. If the target store already holds a session under the incoming id, the import is registered under a derived id and a suffixed name, and the loop keeps incrementing until it finds a free slot. The pre-existing session is never touched, which makes import safe to run repeatedly and safe to run against a store you do not fully control.

| Incoming id | Store already contains | Registered id | Registered name |
| --- | --- | --- | --- |
| `a` | nothing | `a` | unchanged |
| `a` | `a` | `a__imported` | `<name> (imported)` |
| `a` | `a`, `a__imported` | `a__imported_1` | `<name> (imported 1)` |
| `a` | `a`, `a__imported`, `a__imported_1` | `a__imported_2` | `<name> (imported 2)` |

Sources: [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L35-L50), [session_transport_test.dart](test/session_transport_test.dart#L151-L170)

## Troubleshooting the Failure Modes

Every error in this path is a distinct exception type, so you can branch on it precisely instead of parsing messages. Note that `SessionChecksumException` and `SessionUnsupportedVersionException` are raised from two places — the codec on decode, and the import use case on re-verification — so catching them around `import` alone is not sufficient if you also decode untrusted input.

| Symptom | Exception | Where it comes from | What to do |
| --- | --- | --- | --- |
| Exporting an id that was never saved | `SessionNotFoundException` | `ExportSessionUseCase` | Verify the id; list the store first if the id is user-supplied. |
| Wire text was truncated or edited | `SessionChecksumException` | `SessionArtifactCodec.decode` | Discard the payload and re-transfer; do not retry the import. |
| Artifact built by a newer package version | `SessionUnsupportedVersionException` | `decode` and `ImportSessionUseCase` | Upgrade the package, or reject the artifact explicitly. |
| Payload is valid JSON but not an object | `SessionUnsupportedVersionException` | `SessionArtifactCodec.decode` | Treat as a malformed sender; the message reads `artifact is not a JSON object`. |
| Imported session fails validation | `SessionValidationException` | `SessionValidator` via `ImportSessionUseCase` | Inspect the collected error list; fix the producing side. |

Sources: [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L8-L24), [import_session_usecase.dart](lib/src/domain/usecases/transport/import_session_usecase.dart#L20-L33), [session_validator.dart](lib/src/domain/validation/session_validator.dart#L3-L10)

## Two Habits Worth Adopting

First, always re-read after import. `import` returns the normalized, registered session, but a `load` on that id confirms the write actually reached the store and gives you the same fail-safe read path your application uses everywhere else. Second, treat the wire string as untrusted input on the receiving side even when your own code produced it, because the checksum check is cheap and the failure it prevents — a silently mis-read session — is not.

Sources: [session_transport_test.dart](test/session_transport_test.dart#L79-L87), [session_artifact_codec.dart](lib/src/data/transport/session_artifact_codec.dart#L83-L90)

## Where to Go Next

To understand what the checksum actually covers and why canonical JSON makes it reproducible, continue to [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums). For the internal sequence of export and import — including exactly where re-verification happens and how the collision loop terminates — read [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution). If an import failed validation and you need the full ruleset, see [Validation and Normalization Rules for Saves and Imports](17-validation-and-normalization-rules-for-saves-and-imports). The shape of the artifact's wrapped payload is documented in [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry), and the mechanics of the store the import writes into are in [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes).