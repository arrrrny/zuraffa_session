import 'package:zuraffa_core/runtime.dart';

import '../session_guard.dart';
import 'session_failure.dart';
import 'session_metadata.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// Volatile in-memory [SessionStorePort] — the deterministic default for
/// contract tests and the mock backend (SES-V8-000).
///
/// A [corrupt] id simulates damaged persisted data: loading it is an `Err`
/// carrying a typed `session.corrupt` failure instead of a crash (AC2).
class InMemorySessionStore implements SessionStorePort {
  final Map<String, SessionSnapshot> _entries = {};

  /// Ids whose stored bytes are "corrupt" (simulate a damaged store).
  final Set<String> _corrupt = {};

  /// Marks [id] as corrupt so a later [load] reports a typed failure.
  void corrupt(String id) => _corrupt.add(id);

  @override
  Future<Result<void, AppFailure>> save(
    SessionSnapshot snapshot,
    ZfaContext context,
  ) => sessionGuard(context, () async {
    _entries[snapshot.metadata.id] = snapshot;
    _corrupt.remove(snapshot.metadata.id);
  });

  @override
  Future<Result<SessionSnapshot?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => sessionGuard<SessionSnapshot?>(context, () async {
    if (_corrupt.contains(id)) throw SessionFailures.corrupt(id);
    final snapshot = _entries[id];
    if (snapshot == null) return null;
    if (snapshot.metadata.isExpired()) return null;
    return snapshot;
  });

  @override
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context) =>
      sessionGuard(context, () async {
        _corrupt.remove(id);
        return _entries.remove(id) != null;
      });

  @override
  Future<Result<List<SessionMeta>, AppFailure>> listAll(ZfaContext context) =>
      sessionGuard(context, () async {
        final live = _entries.values
            .where((s) => !s.metadata.isExpired())
            .where((s) => !_corrupt.contains(s.metadata.id))
            .map((s) => s.metadata)
            .toList();
        live.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
        return live;
      });
}
