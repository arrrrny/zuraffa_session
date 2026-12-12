import 'package:zuraffa_core/runtime.dart';

import '../../../data/transport/session_artifact_codec.dart';
import '../../../v8/session_failure.dart';
import '../../entities/portable_session/portable_session.dart';
import '../../entities/portable_session_artifact/portable_session_artifact.dart';
import '../../session/session_port.dart';
import '../../validation/session_validator.dart';

/// Imports a [PortableSessionArtifact] into the store (spec FR-008 / FR-010 /
/// FR-011).
///
/// Verifies the artifact's integrity (checksum + supported format version),
/// resolves id collisions non-destructively (a colliding import is registered
/// under a new unique id, preserving the original), validates and normalizes
/// the session, then saves it. Every failure is an `Err` carrying a typed
/// [AppFailure] — nothing is thrown across the boundary.
class ImportSessionUseCase {
  final SessionPort _port;
  final SessionValidator _validator;

  ImportSessionUseCase(this._port, this._validator);

  Future<Result<PortableSession, AppFailure>> call(
    PortableSessionArtifact artifact,
    ZfaContext context,
  ) async {
    try {
      context.throwIfCancelled();
    } on ZfaContextAbortedException catch (aborted) {
      return Err<PortableSession, AppFailure>(aborted.failure);
    }
    // Re-verify integrity even for artifacts built in-memory (not via the codec).
    final codec = const SessionArtifactCodec();
    if (artifact.formatVersion != PortableSessionArtifact.version) {
      return Err<PortableSession, AppFailure>(SessionFailures.unsupported());
    }
    final expected = codec.computeChecksum(artifact.session);
    if (expected != artifact.checksum) {
      return Err<PortableSession, AppFailure>(
        SessionFailures.malformed('/checksum'),
      );
    }

    // Resolve id collision: never overwrite an existing session.
    var session = artifact.session;
    final existing = await _port.load(session.id, context);
    if (existing.isErr) {
      return Err<PortableSession, AppFailure>(existing.errorOrNull!);
    }
    if (existing.valueOrNull != null) {
      session = session.copyWith(
        id: '${session.id}__imported',
        name: '${session.name} (imported)',
      );
      var suffix = 1;
      while (true) {
        final collision = await _port.load(session.id, context);
        if (collision.isErr) {
          return Err<PortableSession, AppFailure>(collision.errorOrNull!);
        }
        if (collision.valueOrNull == null) break;
        session = session.copyWith(
          id: '${artifact.session.id}__imported_$suffix',
          name: '${artifact.session.name} (imported $suffix)',
        );
        suffix++;
      }
    }

    final violations = _validator.validateViolations(session);
    if (violations.isNotEmpty) {
      return Err<PortableSession, AppFailure>(
        AppFailure.boundaryViolation(
          message:
              'The session is invalid: '
              '${violations.map((violation) => violation.message).join('; ')}',
          code: 'session.invalid',
          violations: <FieldViolation>[
            for (final violation in violations)
              FieldViolation(
                path: violation.pointer,
                expected: 'valid session field',
                actual: 'invalid',
              ),
          ],
        ),
      );
    }
    final normalized = _validator.normalize(session);
    final saved = await _port.save(normalized, context);
    return saved.fold<Result<PortableSession, AppFailure>>(
      (_) => Ok<PortableSession, AppFailure>(normalized),
      (failure) => Err<PortableSession, AppFailure>(failure),
    );
  }
}
