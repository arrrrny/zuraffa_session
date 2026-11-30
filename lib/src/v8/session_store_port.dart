import 'package:zuraffa/zuraffa.dart';

import 'session_failure.dart';
import 'session_snapshot.dart';

/// The secure persistence seam for full session snapshots (SES-V8-000).
///
/// Implementations persist the sensitive material (cookies, storage,
/// credentials) at rest behind a [SecureStoragePort]; the raw bytes never
/// reach a `ZfaStore`, a UI document, a log or an exception (AC3). A read of
/// absent data returns `null`; a corrupt entry surfaces a typed
/// [SessionFailure] with code `corrupt` (AC2 malformed-data), never a crash.
///
/// [ZfaContext] cancellation is cooperative: a cancelled scope aborts the
/// operation before any side effect.
abstract class SessionStorePort {
  /// Persists [snapshot], overwriting any prior value at the same id.
  Future<void> save(SessionSnapshot snapshot, {required ZfaContext ctx});

  /// Loads the snapshot at [id], or `null` when it is absent or has expired
  /// (lazy expiry: an expired session reads as not-found), or throws a typed
  /// [SessionFailure] with code `corrupt` when a present entry is unusable.
  Future<SessionSnapshot?> load(String id, {required ZfaContext ctx});

  /// Deletes the snapshot at [id]; returns whether one was removed.
  Future<bool> delete(String id, {required ZfaContext ctx});

  /// Lists non-sensitive metadata for [profile], skipping expired/corrupt
  /// entries (they never take the rest down — AC2).
  Future<List<SessionSnapshot>> listAll({required ZfaContext ctx});
}
