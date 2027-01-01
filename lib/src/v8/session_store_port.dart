import 'package:zuraffa_core/runtime.dart';

import 'session_metadata.dart';
import 'session_snapshot.dart';

/// The secure persistence seam for full session snapshots (SES-V8-000).
///
/// Implementations persist the sensitive material (cookies, storage,
/// credentials) at rest behind a [SecureStoragePort]; the raw bytes never
/// reach a `ZfaStore`, a UI document, a log or a failure (AC3). A read of
/// absent data is an `Ok(null)`; a corrupt entry is an `Err` carrying
/// [AppFailure.storage] with code `session.corrupt` (AC2 malformed-data),
/// never a crash.
///
/// Every method takes the trailing [ZfaContext]: cancellation is cooperative,
/// and a cancelled scope is an `Err` carrying the context's typed failure
/// before any side effect.
abstract class SessionStorePort {
  /// Persists [snapshot], overwriting any prior value at the same id.
  Future<Result<void, AppFailure>> save(
    SessionSnapshot snapshot,
    ZfaContext context,
  );

  /// Loads the snapshot at [id], or `null` when it is absent or has expired
  /// (lazy expiry: an expired session reads as not-found), or fails with a
  /// typed `session.corrupt` when a present entry is unusable.
  Future<Result<SessionSnapshot?, AppFailure>> load(
    String id,
    ZfaContext context,
  );

  /// Deletes the snapshot at [id]; returns whether one was removed.
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context);

  /// Lists non-sensitive metadata, skipping expired/corrupt
  /// entries (they never take the rest down — AC2).
  Future<Result<List<SessionMeta>, AppFailure>> listAll(ZfaContext context);
}
