import 'package:zuraffa_core/runtime.dart' hide SessionService;

import 'session_metadata.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// High-level v8 session service over a [SessionStorePort] (SES-V8-000).
///
/// The single orchestration point every adapter (HTTP, browser-core, WebView)
/// drives: save/load/logout/list with [ZfaContext] cancellation, lazy expiry
/// (an expired session reads as not-found), and per-[profileId] isolation for
/// listing. Sensitive material is only ever handled through the store port;
/// this service never projects a secret into metadata (AC3).
///
/// Every method takes the trailing [ZfaContext] and returns
/// `Result<T, AppFailure>`.
class SessionService {
  final SessionStorePort _store;

  factory SessionService({required SessionStorePort store}) =>
      SessionService._(store);

  SessionService._(this._store);

  /// Persists [snapshot] (cancellation honoured by the store).
  Future<Result<void, AppFailure>> save(
    SessionSnapshot snapshot,
    ZfaContext context,
  ) => _store.save(snapshot, context);

  /// Loads the live snapshot at [id], or `null` when absent/expired. A corrupt
  /// entry surfaces the store's typed `session.corrupt` failure.
  Future<Result<SessionSnapshot?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => _store.load(id, context);

  /// Logs out (deletes) the session at [id].
  Future<Result<void, AppFailure>> logout(String id, ZfaContext context) async {
    final removed = await _store.delete(id, context);
    return removed.fold<Result<void, AppFailure>>(
      (_) => const Ok<void, AppFailure>(null),
      (failure) => Err<void, AppFailure>(failure),
    );
  }

  /// Lists non-sensitive metadata for [profile] (AC2 profile isolation).
  ///
  /// The [context] is the trailing parameter of the trusted boundary.
  Future<Result<List<SessionMeta>, AppFailure>> list({
    String? profile,
    required ZfaContext context,
  }) async {
    final all = await _store.listAll(context);
    return all.fold<Result<List<SessionMeta>, AppFailure>>(
      (snapshots) => Ok<List<SessionMeta>, AppFailure>(
        snapshots
            .where((s) => profile == null || s.metadata.profileId == profile)
            .map((s) => s.metadata)
            .toList(),
      ),
      (failure) => Err<List<SessionMeta>, AppFailure>(failure),
    );
  }
}
