import 'package:zuraffa_core/durable.dart';
import 'package:zuraffa_core/runtime.dart';

import '../domain/entities/portable_session/portable_session.dart';
import '../session_guard.dart';
import 'in_memory_session_store.dart';
import 'session_failure.dart';
import 'session_metadata.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// How a [MockSessionBackend] behaves (SES-V8-000, AC4).
sealed class MockScenarioPolicy {
  const MockScenarioPolicy();
}

/// Every operation succeeds.
final class MockNominalScenario extends MockScenarioPolicy {
  const MockNominalScenario();
}

/// Every write fails with a typed backend failure.
final class MockFailingScenario extends MockScenarioPolicy {
  const MockFailingScenario();
}

/// Succeeds for [callsBeforeCrash] writes, then fails (a simulated crash).
final class MockCrashAfterScenario extends MockScenarioPolicy {
  const MockCrashAfterScenario(this.callsBeforeCrash);

  final int callsBeforeCrash;
}

/// Deterministic mock [SessionStorePort] for contract tests (SES-V8-000, AC4).
///
/// The mock is **mock-first over a real [ZfaStore]**: a partition over entity
/// type [PortableSession] indexes the non-sensitive metadata documents, so a
/// test can assert store visibility through the same primitive production
/// uses — there is no standalone parallel map for metadata. The sensitive
/// snapshot is held by an [InMemorySessionStore] delegate.
///
/// A [MockScenarioPolicy] governs behaviour: nominal (every operation
/// succeeds), failing (a write is a typed backend failure), or crash-after(n)
/// (succeeds for n writes, then fails).
class MockSessionBackend implements SessionStorePort {
  MockSessionBackend({MockScenarioPolicy? scenario})
    : _scenario = scenario ?? const MockNominalScenario(),
      _delegate = InMemorySessionStore() {
    _registry.register(PortableSession.descriptor);
    _store = ZfaStore(registry: _registry);
  }

  final MockScenarioPolicy _scenario;
  final InMemorySessionStore _delegate;
  final ZfaTypeRegistry _registry = ZfaTypeRegistry();
  late final ZfaStore _store;

  int _writes = 0;

  /// The metadata documents currently indexed in the [ZfaStore] partition.
  List<PortableSession> get metadataDocuments =>
      _store.readAll(PortableSession.descriptor);

  bool get _shouldFail {
    final scenario = _scenario;
    if (scenario is MockFailingScenario) return true;
    if (scenario is MockCrashAfterScenario) {
      return _writes >= scenario.callsBeforeCrash;
    }
    return false;
  }

  @override
  Future<Result<void, AppFailure>> save(
    SessionSnapshot snapshot,
    ZfaContext context,
  ) => sessionGuard(context, () async {
    if (_shouldFail) throw SessionFailures.backend();
    final saved = await _delegate.save(snapshot, context);
    if (saved.isErr) throw saved.errorOrNull!;
    _store.upsert(PortableSession.descriptor, _toPortable(snapshot));
    _writes++;
  });

  @override
  Future<Result<SessionSnapshot?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => _delegate.load(id, context);

  @override
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context) =>
      sessionGuard(context, () async {
        _store.delete(PortableSession.descriptor, id);
        final removed = await _delegate.delete(id, context);
        if (removed.isErr) throw removed.errorOrNull!;
        return removed.valueOrNull ?? false;
      });

  @override
  Future<Result<List<SessionMeta>, AppFailure>> listAll(ZfaContext context) =>
      _delegate.listAll(context);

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
