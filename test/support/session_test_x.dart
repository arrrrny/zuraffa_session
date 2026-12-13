import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

/// One ambient context for a test file: cancellation is never triggered, so
/// it only carries the context every port method now requires.
final ZfaContext testContext = ZfaContext.root();

/// Unwraps a [Result], failing the test with the typed failure on an [Err].
extension ResultTestX<T> on Result<T, AppFailure> {
  T get ok {
    if (this case Ok<T, AppFailure>(:final value)) return value;
    throw StateError('expected Ok, got ${errorOrNull}');
  }
}

/// Convenience wrappers over the [SessionPort] surface so a test reads like
/// the pre-Result API while still asserting the typed outcome.
extension SessionPortTestX on SessionPort {
  Future<void> saveOk(PortableSession session) async {
    final result = await save(session, testContext);
    expect(result.isOk, isTrue, reason: 'save failed: ${result.errorOrNull}');
  }

  Future<PortableSession?> loadOk(String id) async =>
      (await load(id, testContext)).ok;

  Future<List<PortableSession>> listOk() async => (await list(testContext)).ok;

  Future<bool> deleteOk(String id) async => (await delete(id, testContext)).ok;
}

/// Convenience wrappers over the [SessionManager] facade.
extension SessionManagerTestX on SessionManager {
  Future<void> saveOk(PortableSession session) async {
    final result = await save(session, testContext);
    expect(result.isOk, isTrue, reason: 'save failed: ${result.errorOrNull}');
  }

  Future<PortableSession?> loadOk(String id) async =>
      (await load(id, testContext)).ok;

  Future<List<PortableSession>> listOk() async => (await list(testContext)).ok;

  Future<bool> deleteOk(String id) async => (await delete(id, testContext)).ok;

  Future<PortableSessionArtifact> exportOk(String id) async =>
      (await export(id, testContext)).ok;

  Future<PortableSession> importOk(PortableSessionArtifact artifact) async =>
      (await import(artifact, testContext)).ok;
}
