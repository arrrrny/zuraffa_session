import 'package:zuraffa/zuraffa.dart';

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
class SessionService {
  final SessionStorePort _store;

  SessionService({required SessionStorePort store}) : _store = store;

  /// Persists [snapshot] (cancellation honoured by the store).
  Future<void> save(SessionSnapshot snapshot, {required ZfaContext ctx}) =>
      _store.save(snapshot, ctx: ctx);

  /// Loads the live snapshot at [id], or `null` when absent/expired. A corrupt
  /// entry surfaces the store's typed [SessionFailure].
  Future<SessionSnapshot?> load(String id, {required ZfaContext ctx}) =>
      _store.load(id, ctx: ctx);

  /// Logs out (deletes) the session at [id].
  Future<void> logout(String id, {required ZfaContext ctx}) async {
    await _store.delete(id, ctx: ctx);
  }

  /// Lists non-sensitive metadata for [profile] (AC2 profile isolation).
  Future<List<SessionMeta>> list({
    String? profile,
    required ZfaContext ctx,
  }) async {
    final all = await _store.listAll(ctx: ctx);
    return all
        .where((s) => profile == null || s.metadata.profileId == profile)
        .map((s) => s.metadata)
        .toList();
  }
}
