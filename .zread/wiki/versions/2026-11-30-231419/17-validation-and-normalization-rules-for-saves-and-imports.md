Every session that enters the store passes through a single, hand-written gatekeeper: the `SessionValidator`. This page documents the exact rules that gate encodes — which fields are checked, which values are silently repaired, how errors are surfaced, and precisely where in the save and import pipelines the gate runs (and where it deliberately does not). The validator is the one piece of the persistence story that is neither generated nor a thin adapter; it is the policy layer that keeps malformed or inconsistently-cased session data from ever reaching disk. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L12-L19)

## The Validator's Three-Method Contract
`SessionValidator` exposes three distinct operations, and understanding the difference between them is the key to using it correctly. `validate` is **non-fatal**: it returns a `List<String>` of human-readable problems and an empty list means "clean," so a caller can collect and report every issue in one pass. `normalize` is **purely additive**: it applies safe defaults via `copyWith` without ever rejecting data. `validateAndNormalize` is the **convenience hard-stop** that chains the two — it throws `SessionValidationException` if `validate` returns anything, otherwise it returns the normalized session. This separation lets the import path and the manager path share identical policy while choosing their own error-reporting posture. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L36-L94)

```mermaid
flowchart TD
    A[PortableSession] --> B{validate}
    B -->|returns errors| C[SessionValidationException]
    B -->|empty list| D[normalize]
    D --> E[Normalized PortableSession]
    C -.->|validateAndNormalize| F[Hard stop]
    E -->|validateAndNormalize| G[Returned to caller]
```

The normalizer leans on the Zorphy-generated `copyWith`, which rebuilds the entity field-by-field, substituting only the values that change and preserving everything else. That is why normalization can canonicalize a single cookie path or storage area without disturbing ids, timestamps, or any other field. Sources: [portable_session.zorphy.dart](lib/src/domain/entities/portable_session/portable_session.zorphy.dart#L40-L58)

## Validation Rules: What Counts as Invalid
Validation is field-presence checking, not deep semantic validation — it verifies that the identifying and scoping fields are non-empty after trimming whitespace. The rules fan out across the session itself, each of its cookies, and each of its storage entries. Every failing check appends a message to the error list rather than short-circuiting, so a session with three empty fields yields three messages. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L37-L66)

| Scope | Field | Rule | Error message emitted |
|-------|-------|------|-----------------------|
| Session | `id` | must not be empty (trimmed) | `session id must not be empty` |
| Session | `name` | must not be empty (trimmed) | `session name must not be empty` |
| Session | `origin` | must not be empty (trimmed) | `session origin must not be empty` |
| Cookie | `name` | must not be empty (trimmed) | `cookie name must not be empty` |
| Cookie | `domain` | must not be empty (trimmed) | `cookie domain must not be empty` |
| Storage | `key` | must not be empty (trimmed) | `storage key must not be empty` |
| Storage | `area` | must be a known area | `storage area must be one of localStorage, sessionStorage` |
| Storage | `origin` | must not be empty (trimmed) | `storage origin must not be empty` |

Note what is deliberately **not** validated: cookie `value`, `path`, `expiresAt`, `secure`, and `httpOnly`, and storage `value`, are never inspected. A cookie with an empty value or a session with no cookies at all is considered valid. The gate is intentionally narrow — it guards identity and scoping fields, not payload contents. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L46-L64)

## Normalization Rules: Silent, Safe Repairs
Normalization never rejects; it only canonicalizes. Two repairs exist, and both are conservative — they touch a value only when it is empty or non-canonical, leaving all valid data untouched. The area check is **case-insensitive and whitespace-trimmed**: `canonicalArea` lowercases and trims the input, then matches it against the canonical list, so `"LOCALSTORAGE"`, `" localstorage "`, and `"localStorage"` all resolve to the canonical `"localStorage"`. An unrecognized area returns `null` from `canonicalArea` and is left as-is by `normalize` (it is `validate` that rejects it). Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L20-L34)

| Target | Condition | Repair |
|--------|-----------|--------|
| Cookie `path` | empty after trim | set to `defaultCookiePath` (`/`) |
| Cookie `path` | non-empty (e.g. `/foo`) | left unchanged |
| Storage `area` | matches a known area in any casing | rewritten to canonical casing |
| Storage `area` | unrecognized | left unchanged (validation rejects it separately) |

The canonical area set is fixed at exactly two members — `localStorage` and `sessionStorage` — and the default cookie path is a single forward slash. These are `static const`, so they are compile-time constants shared across every validator instance. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L20-L24)

## Where the Gate Runs: Save vs Import
Validation is invoked from exactly two places, and both call `validateAndNormalize` so the policy is identical regardless of entry point. On the **save** path, `SessionManager.save` normalizes-then-validates before delegating to the port. On the **import** path, `ImportSessionUseCase` first re-verifies the artifact's integrity and resolves any id collision, and only then validates and normalizes the (possibly renamed) session before saving. The ordering matters on import: collision resolution runs first so the `__imported` rename is itself subject to validation. Sources: [session_manager.dart](lib/src/domain/session/session_manager.dart#L29-L35)

```mermaid
flowchart LR
    subgraph Save
      S1[SessionManager.save] --> S2[validateAndNormalize] --> S3[port.save]
    end
    subgraph Import
      I1[ImportSessionUseCase] --> I2[version + checksum check] --> I3[resolve id collision] --> I4[validateAndNormalize] --> I5[port.save]
    end
```

A critical boundary follows from this: the **generated** CRUD stack does not validate. `CreatePortableSessionUseCase` and `UpdatePortableSessionUseCase` call the repository directly, and the `PortableSessionFileDataSource` bridge writes to the store with no validator in the loop. Validation is a property of the hand-written consumer facade (`SessionManager`) and the transport use cases — not of the generated data path. A caller who reaches the store through the generated use cases or the datasource adapter bypasses the gate entirely. Sources: [create_portable_session_usecase.dart](lib/src/domain/usecases/portable_session/create_portable_session_usecase.dart#L14-L22)

| Entry point | Validates? | Normalizes? | Notes |
|-------------|-----------|-------------|-------|
| `SessionManager.save` | Yes | Yes | Consumer-facing save; throws on invalid |
| `ImportSessionUseCase` | Yes | Yes | After integrity + collision resolution |
| `CreatePortableSessionUseCase` | No | No | Generated; writes params directly |
| `UpdatePortableSessionUseCase` | No | No | Generated; applies patch directly |
| `PortableSessionFileDataSource` | No | No | Bridge adapter; no validator |

## Error Reporting and Exception Shape
When the hard-stop path is used, failures surface as a `SessionValidationException` carrying the full `List<String>` of errors, and its `toString` joins them with `; ` so a single thrown exception still conveys every problem. This is why `validate` returns a list rather than throwing on the first issue — the design goal is complete diagnostics in one round-trip, not fail-fast. Callers who prefer to accumulate errors across multiple sessions can call `validate` directly and branch on `isEmpty`. Sources: [session_validator.dart](lib/src/domain/validation/session_validator.dart#L3-L10)

## Test Evidence Locking the Rules
The behavior is pinned by two suites. `session_validator_test.dart` locks the unit-level contract: a fully valid session yields an empty error list (U6), an empty id is rejected (U7), empty cookie name and missing cookie domain are rejected (U8), and an absent cookie path is normalized to `/` while an explicit `/foo` is preserved (U9). `session_transport_test.dart` locks the integration behavior: `SessionManager.save` normalizes a missing cookie path end-to-end so a reload shows `/` (US4), and the import groups confirm that tampered checksums and unsupported versions are rejected before validation is ever reached. Sources: [session_validator_test.dart](test/session_validator_test.dart#L34-L124)

| Test group | Behavior locked | Layer |
|------------|-----------------|-------|
| U6 `accepts_valid` | valid session → empty errors | unit |
| U7 `rejects_empty_id` | empty id → error mentioning "id" | unit |
| U8 `rejects_empty_cookie_name` / `rejects_missing_cookie_domain` | cookie field checks | unit |
| U9 `normalizes_path` | empty path → `/`; `/foo` preserved | unit |
| US4 `save_normalizes_missing_cookie_path` | save normalizes end-to-end | integration |
| U17 / U18 | checksum / version rejected pre-validation | integration |

## Where to Go Next
The validator is the policy layer that sits between the data model and the store. To understand the entities it inspects, read [Session Data Model: PortableSession, CookieEntry and StorageEntry](12-session-data-model-portablesession-cookieentry-and-storageentry). To see the atomic write that receives the normalized session, continue to [File-Backed Store: One JSON File per Session, Atomic Tmp-and-Rename Writes](13-file-backed-store-one-json-file-per-session-atomic-tmp-and-rename-writes). For the integrity checks that run *before* validation on import, see [Artifact Wire Format and Canonical-JSON SHA-256 Checksums](15-artifact-wire-format-and-canonical-json-sha-256-checksums) and [Export and Import Use Cases: Integrity Re-Verification and Collision Resolution](16-export-and-import-use-cases-integrity-re-verification-and-collision-resolution).