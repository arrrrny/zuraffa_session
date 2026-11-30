import 'package:zuraffa/zuraffa.dart';

import '../domain/entities/portable_session/portable_session.dart';
import 'in_memory_session_store.dart';
import 'session_failure.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// Deterministic mock [SessionStorePort] for contract tests (SES-V8-000, AC4).
///
/// The mock is **mock-first over a real [ZfaStore]**: a `ZfaBackend` partition
/// over entity type [PortableSession] indexes the non-sensitive metadata
/// documents, so a test can assert store visibility through the same primitive
/// production uses — there is no standalone parallel map for metadata. The
/// sensitive snapshot is held by an [InMemorySessionStore] delegate.
///
/// A [MockScenarioPolicy] governs behaviour:
/// - `nominal` — every operation succeeds.
/// - `failing` — a write surfaces a typed [SessionFailure].
/// - `crashAfter(n)` — succeeds for `n` writes, then fails.
/// - `corruptBoundary` — behaves nominally for the store (the boundary decode
///   is exercised by the entity codec tests, not the session store).
class MockSessionBackend implements SessionStorePort {
  MockSessionBackend({MockScenarioPolicy? scenario})
    : _scenario = scenario ?? const MockNominalScenario(),
      _delegate = InMemorySessionStore() {
    _registry.register<PortableSession>(PortableSession.descriptor);
    _store = ZfaStore(registry: _registry);
    _backend = _store.backend<PortableSession>();
  }

  final MockScenarioPolicy _scenario;
  final InMemorySessionStore _delegate;
  final ZfaTypeRegistry _registry = ZfaTypeRegistry();
  late final ZfaStore _store;
  late final ZfaBackend<PortableSession> _backend;

  int _writes = 0;

  /// The metadata documents currently indexed in the [ZfaStore] partition.
  Iterable<ZfaDocument<PortableSession>> get metadataDocuments =>
      _backend.query(ZfaQuery<PortableSession>());

  bool get _shouldFail {
    final scenario = _scenario;
    if (scenario is MockFailingScenario) return true;
    if (scenario is MockCrashAfterScenario) {
      return _writes >= scenario.callsBeforeCrash;
    }
    return false;
  }

  @override
  Future<void> save(SessionSnapshot snapshot, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    if (_shouldFail) {
      throw SessionFailure.backend('mock failing scenario');
    }
    await _delegate.save(snapshot, ctx: ctx);
    _backend.upsert(_toPortable(snapshot));
    _writes++;
  }

  @override
  Future<SessionSnapshot?> load(String id, {required ZfaContext ctx}) =>
      _delegate.load(id, ctx: ctx);

  @override
  Future<bool> delete(String id, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    _store.remove<PortableSession>(id);
    return _delegate.delete(id, ctx: ctx);
  }

  @override
  Future<List<SessionSnapshot>> listAll({required ZfaContext ctx}) =>
      _delegate.listAll(ctx: ctx);

  void corrupt(String id) => _delegate.corrupt(id);

  PortableSession _toPortable(SessionSnapshot snapshot) {
    final m = snapshot.metadata;
    return PortableSession.fromTrusted(
      id: m.id,
      name: m.type,
      origin: m.origin,
      createdAt: m.createdAt,
      updatedAt: m.updatedAt,
      cookies: const [],
      storage: const [],
    );
  }
}
