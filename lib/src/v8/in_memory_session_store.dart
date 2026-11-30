import 'package:zuraffa/zuraffa.dart';

import 'session_failure.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// Volatile in-memory [SessionStorePort] — the deterministic default for
/// contract tests and the mock backend (SES-V8-000).
///
/// A [corrupt] id simulates damaged persisted data: loading it throws a typed
/// [SessionFailure] with code `corrupt` instead of crashing (AC2).
class InMemorySessionStore implements SessionStorePort {
  final Map<String, SessionSnapshot> _entries = {};

  /// Ids whose stored bytes are "corrupt" (simulate a damaged store).
  final Set<String> _corrupt = {};

  /// Marks [id] as corrupt so a later [load] reports a typed failure.
  void corrupt(String id) => _corrupt.add(id);

  @override
  Future<void> save(SessionSnapshot snapshot, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    _entries[snapshot.metadata.id] = snapshot;
    _corrupt.remove(snapshot.metadata.id);
  }

  @override
  Future<SessionSnapshot?> load(String id, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    if (_corrupt.contains(id)) {
      throw SessionFailure.corrupt(id);
    }
    final snapshot = _entries[id];
    if (snapshot == null) return null;
    if (snapshot.metadata.isExpired()) return null;
    return snapshot;
  }

  @override
  Future<bool> delete(String id, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    _corrupt.remove(id);
    return _entries.remove(id) != null;
  }

  @override
  Future<List<SessionSnapshot>> listAll({required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    final live = _entries.values
        .where((s) => !s.metadata.isExpired())
        .where((s) => !_corrupt.contains(s.metadata.id))
        .toList();
    live.sort((a, b) => a.metadata.updatedAt.compareTo(b.metadata.updatedAt));
    return live;
  }
}
