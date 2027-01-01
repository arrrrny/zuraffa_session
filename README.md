<!-- ZURAFFA-LAUNCH-PROMO (valid until Dec 1, 2026) -->
## 🦒 [Zuraffa Browser](https://zuraffa.com) — now live

<div align="center">
  <a href="https://zuraffa.com"><img src="https://zuraffa.com/img/zuraffa-browser-home.jpg" alt="Zuraffa Browser — 10 Browsers. One window." width="800"></a>
</div>

**[Zuraffa Browser](https://zuraffa.com)** — the multi-tasking browser for AI agents & humans — is live on the [Mac App Store](https://apps.apple.com/app/id6811352058).

🎁 **Launch offer: 6 months free with code `ZURAFFA`** — no credit card, no subscription, no payment. Redeem in-app until **Dec 1, 2026**.

---

# zuraffa_session

Portable browser sessions for the Zuraffa ecosystem — self-contained units of webview state (cookies + DOM storage) that persist to a relocatable store and reload onto a specific site.

Built for consumers like `zikzak_inappwebview` and the `forklift` orchestrator (multiple cloaked browser profiles that must survive restarts). Entities are generated with the `zfa` clean-architecture CLI; the hand-written layer is the `SessionPort` contract, the file-backed store, the `SessionManager` facade, the transport codec, the validation layer, the v8 secure-session boundary, and the `SessionModule` composition unit.

## Usage

Composition is module-based: `SessionModule` is a `ZfaModule` that registers the
session entity descriptors and owns the async lifecycle of the file-backed
store. Its typed `SessionScope` is the only way to reach the services — there is
no global locator.

```dart
import 'dart:io';

import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

final module = SessionModule(
  storeDir: Directory('/path/to/session-store'),
  // The at-rest encryption seam. Supply a PERSISTENT implementation
  // (Keychain/Keystore/encrypted file) in production: InMemorySecureStorage
  // is a test double whose envelopes vanish on restart.
  secrets: myPersistentSecureStorage,
);
final started = await module.start(ZfaContext.root());
if (started case Err(:final failure)) throw StateError('$failure');

final sessions = module.scope!.port;
final ctx = ZfaContext.root();

// Save a session (self-contained: cookies + storage + metadata).
final saved = await sessions.save(
  PortableSession.fromTrusted(
    id: 'browser-a',
    name: 'Account A',
    origin: 'https://app.example.com',
    createdAt: DateTime.now().millisecondsSinceEpoch,
    updatedAt: DateTime.now().millisecondsSinceEpoch,
    cookies: [
      CookieEntry.fromTrusted(
        name: 'sid', value: '...', domain: '.example.com',
        path: '/', expiresAt: null, secure: true, httpOnly: false,
      ),
    ],
    storage: [
      StorageEntry.fromTrusted(
        key: 'auth', value: 'token', area: 'localStorage',
        origin: 'https://app.example.com',
      ),
    ],
  ),
  ctx,
);

// After a restart (or from another consumer sharing the store):
final restored = (await sessions.load('browser-a', ctx)).valueOrNull;

// Inventory and cleanup.
final all = (await sessions.list(ctx)).valueOrNull;
await sessions.delete('browser-a', ctx);

await module.stop(); // idempotent
```

Every official port method takes a trailing `ZfaContext` and returns
`Result<T, AppFailure>`: a cancelled context is an `Err` carrying its typed
failure, and a storage error is an `Err` carrying `AppFailure.storage`.

### Transportable sessions (export / import)

`SessionManager` wraps the store behind one object and adds a self-contained,
relocatable transport format — a versioned, checksummed
`PortableSessionArtifact` that moves a session across consumers, machines, or
backup media.

```dart
final manager = module.scope!.manager;

await manager.save(session, ctx);

// Export to a portable, relocatable artifact.
final artifact = (await manager.export(session.id, ctx)).valueOrNull!;
final wire = const SessionArtifactCodec().encode(artifact); // JSON string

// On another consumer / machine: decode and import.
final received = const SessionArtifactCodec().decodeResult(wire);
final imported = switch (received) {
  Ok(:final value) => (await manager.import(value, ctx)).valueOrNull,
  Err(:final error) => throw StateError('artifact rejected: ${error.code}'),
};
// `imported` restores the session; id collisions are resolved to a new id
// so an existing session is never overwritten.
```

The artifact is checked on decode and re-verified on import: an unsupported
`formatVersion` is an `Err` with code `session.unsupported`; a checksum
mismatch or a malformed payload is an `Err` with code `session.malformed`. The
checksum is an unkeyed SHA-256 over the session's canonical JSON: it detects
corruption, not tampering by a party that can recompute it. `decode(String)`
is the throwing variant for code outside the `Result` boundary. Saves are
validated and normalized (`SessionValidator`): empty cookie paths default to
`/`, storage areas are canonicalized.

## Design

- **`SessionModule`** — the `ZfaModule` composition unit (`id: 'zuraffa_session'`): registers the entity descriptors, opens the file-backed store on `start`, releases the scope on an idempotent `stop`.
- **`SessionScope`** — the typed, constructor-injected root: the `SessionPort`, the secure store, the `SessionManager` facade and the `SecureSessionService`.
- **`SessionManager`** — the consumer-facing facade over the store and transport: `save`/`load`/`list`/`delete`, plus `export`/`import` for moving sessions across consumers. Validates and normalizes on save; verifies integrity on import.
- **`SessionPort`** — the general contract (`save`/`load`/`list`/`delete`), independent of browser or filesystem internals. When Zuraffa ships its own generic session interface, this port becomes one adapter of it.
- **`FileSessionStore`** — one JSON file per session under `<storeDir>/sessions/`: self-contained, copyable, relocatable units. Atomic writes (tmp + rename) so a mid-write crash never leaves a half-session; corrupt files are skipped and reported without affecting other sessions.
- **Generated entities** — `PortableSession`/`CookieEntry`/`StorageEntry` come from `zfa entity create` and are regenerated with `dart run build_runner build`; never edited by hand.

## Status

Standalone package under active development (spec `specs/001-portable-browser-sessions`). Depends strictly on `zuraffa_core: ^8.0.0-dev.33` (never `package:zuraffa`, never `get_it`, never Flutter).
