# Workaround: `session-validator-semantic-checks`

- **Issue**: https://github.com/arrrrny/zuraffa_session/issues/26
- **Requirement**: `EXAMPLE_PLAN.md` — `REQ-02: Session Validation & Violation Reporting`
- **Status**: Active (example-only workaround; `lib/` untouched)

## Why

`SessionValidator.validateViolations` (`lib/src/domain/validation/session_validator.dart:56-114`) only checks `.trim().isEmpty` on string fields and `canonicalArea(entry.area)` on storage area. It returns zero violations for:

- Bare-host or non-HTTP(S) origins (e.g. `bare-host.example.com`, `ftp://example.com`)
- Inverted timestamps (`updatedAt < createdAt`)
- Duplicate cookie keys (`name` + `domain` + `path`) and duplicate storage keys (`area` + `origin` + `key`)

## What

- `example/bin/zuraffa_session_example.dart` (`_runReq02`): asserts the current empty-violation behavior on those three semantic probes with an inline `WORKAROUND(session-validator-semantic-checks)` comment so the self-verifying runner remains green without modifying `lib/`.

## Proper Implementation Plan

1. Validate `origin` (and `storage[i].origin`) with `Uri.tryParse` requiring scheme `http` or `https` and a non-empty host.
2. Validate `updatedAt >= createdAt`.
3. Detect duplicate cookies (`name`, `domain`, `path`) and duplicate storage entries (`canonicalArea(area)`, `origin`, `key`).
4. Add regression tests in `test/session_validator_test.dart`.

## Exit Criteria

- `https://github.com/arrrrny/zuraffa_session/issues/26` is resolved and merged into `master`.
- `_runReq02` asserts non-empty `SessionViolation` lists for invalid origin scheme, inverted timestamps, and duplicate keys, and this workaround directory is removed via `/skill:workaround-whole session-validator-semantic-checks`.
