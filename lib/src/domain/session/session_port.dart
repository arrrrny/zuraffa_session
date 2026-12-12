import 'package:zuraffa_core/runtime.dart';

import '../entities/portable_session/portable_session.dart';

/// The technology-agnostic session contract (spec FR-007 / US4).
///
/// Consumers program exclusively against this port — save/load/list/delete a
/// portable session — with no browser or filesystem internals exposed
/// (SC-004). Every method takes the ambient [ZfaContext] as its trailing
/// argument and returns a typed `Result<T, AppFailure>`: no raw exception
/// crosses this boundary (SES-V8-000, AGENTS.md rule 4).
abstract class SessionPort {
  /// Persists [session] as a self-contained, relocatable unit.
  ///
  /// Overwrites a previously saved session with the same id. The write is
  /// atomic: a mid-write crash leaves either the previous session or a
  /// temporary file (ignored on load), never a half-written session.
  Future<Result<void, AppFailure>> save(
    PortableSession session,
    ZfaContext context,
  );

  /// Loads the session saved under [id], or `null` when absent or unreadable
  /// (corrupt sessions report as not-found, never crash — FR-009).
  Future<Result<PortableSession?, AppFailure>> load(
    String id,
    ZfaContext context,
  );

  /// Lists every readable saved session (FR-005): id, name, origin, and when
  /// it was saved (updatedAt). Corrupt sessions are skipped without affecting
  /// the rest.
  Future<Result<List<PortableSession>, AppFailure>> list(ZfaContext context);

  /// Deletes the session under [id] and frees its persisted data (FR-011).
  /// Returns whether a session was removed.
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context);
}
