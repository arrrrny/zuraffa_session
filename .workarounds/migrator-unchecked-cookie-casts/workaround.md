# Workaround: `migrator-unchecked-cookie-casts`

- **Issue**: https://github.com/arrrrny/zuraffa_session/issues/28
- **Requirement**: `EXAMPLE_PLAN.md` — `REQ-08: v8 Platform Adapters, Mock Scenario Backend & Legacy Migrator`
- **Status**: Active (example-only workaround; `lib/` untouched)

## Why

`ZikzakSessionMigrator._cookie` (`lib/src/v8/zikzak_session_migrator.dart:117-123`) performs unchecked casts (`as String?`, `as num`, `as bool?`) on optional cookie fields, causing a raw `TypeError` on malformed fixtures despite documenting "never a raw cast error". In addition, `_migrate` line 37 only checks `version > supportedVersion` and accepts `version <= 0`.

## What

- `example/bin/zuraffa_session_example.dart` (`_runReq08`): asserts the current `TypeError` thrown for `expiresAt: 'not-a-number'` and the accepted `version: 0` case inside `_expectThrows<TypeError>` with an inline `WORKAROUND(migrator-unchecked-cookie-casts)` comment so the runner stays green and guards against silent drift.

## Proper Implementation Plan

1. Validate `path`, `expiresAt`, `secure`, and `httpOnly` types in `ZikzakSessionMigrator._cookie` and throw `SessionFailures.malformed(...)` on mismatch.
2. Reject `version < 1` in `ZikzakSessionMigrator._migrate` with `SessionFailures.unsupported()`.
3. Add regression tests in `test/v8/session_migration_test.dart`.

## Exit Criteria

- `https://github.com/arrrrny/zuraffa_session/issues/28` is resolved and merged into `master`.
- `_runReq08` asserts `badExpires.errorOrNull?.code == SessionFailures.malformedCode` and `version: 0` returns `session.unsupported`, and this workaround directory is removed via `/skill:workaround-whole migrator-unchecked-cookie-casts`.
