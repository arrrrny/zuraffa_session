# Workaround: `session-store-path-traversal`

- **Issue**: https://github.com/arrrrny/zuraffa_session/issues/27
- **Requirement**: `EXAMPLE_PLAN.md` — `REQ-04: FileSessionStore, SessionManager & Export/Import Use Cases`
- **Status**: Active (example-only workaround; `lib/` untouched)

## Why

`FileSessionStore._fileFor` (`lib/src/data/session/file_session_store.dart:41`) and `SecureSessionFileStore._metaFor` (`lib/src/v8/secure_session_file_store.dart:36`) interpolate `id` directly into file paths with no validation or canonical containment check. Calling `store.save(session.copyWith(id: '../escape'), context)` succeeds and writes `<storeDir>/escape.json` outside `<storeDir>/sessions/`.

## What

- `example/bin/zuraffa_session_example.dart` (`_runReq04`): asserts the current unguarded behavior inside the isolated temp directory (which is deleted in `finally`) with an inline `WORKAROUND(session-store-path-traversal)` comment, so the runner stays green and documents the live vulnerability.

## Proper Implementation Plan

1. Validate session IDs in `FileSessionStore` and `SecureSessionFileStore` (and `SessionValidator`) rejecting empty strings, `.`, `..`, `/`, `\`, NUL bytes, and any path escaping the store directory.
2. Return typed `Err(AppFailure)` from `save`, `load`, and `delete` for unsafe IDs without touching the filesystem outside the store directory.
3. Add regression tests for `../escape`, `a/b`, and `..\escape` on both stores.

## Exit Criteria

- `https://github.com/arrrrny/zuraffa_session/issues/27` is resolved and merged into `master`.
- `_runReq04` asserts `traversalSaved.isErr && !escapedFile.existsSync()`, and this workaround directory is removed via `/skill:workaround-whole session-store-path-traversal`.
