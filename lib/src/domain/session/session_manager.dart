import 'package:zuraffa_core/runtime.dart';

import '../../domain/entities/portable_session/portable_session.dart';
import '../../domain/entities/portable_session_artifact/portable_session_artifact.dart';
import '../../domain/session/session_port.dart';
import '../../domain/usecases/transport/export_session_usecase.dart';
import '../../domain/usecases/transport/import_session_usecase.dart';
import '../../domain/validation/session_validator.dart';

/// High-level, consumer-facing facade over the session subsystem (spec
/// FR-001 / FR-002 / FR-003 / FR-004 / FR-005 / FR-006 / FR-007 / FR-008).
///
/// Wraps the [SessionPort] (save/load/list/delete) and the transport use cases
/// (export/import) behind one object reachable from a single initialization
/// call. Storage and browser internals are never exposed (SC-004).
///
/// Every method takes the trailing [ZfaContext] and returns
/// `Result<T, AppFailure>`; a validation failure is an `Err`, never a throw.
class SessionManager {
  final SessionPort _port;
  final SessionValidator _validator;
  final ExportSessionUseCase _exportUseCase;
  final ImportSessionUseCase _importUseCase;

  SessionManager({required SessionPort port, SessionValidator? validator})
    : _port = port,
      _validator = validator ?? SessionValidator(),
      _exportUseCase = ExportSessionUseCase(port),
      _importUseCase = ImportSessionUseCase(
        port,
        validator ?? SessionValidator(),
      );

  /// Persists [session] after validating and normalizing it (spec FR-002 /
  /// FR-003 / FR-012).
  Future<Result<void, AppFailure>> save(
    PortableSession session,
    ZfaContext context,
  ) {
    final violations = _validator.validateViolations(session);
    if (violations.isNotEmpty) {
      return Future.value(
        Err<void, AppFailure>(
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
        ),
      );
    }
    return _port.save(_validator.normalize(session), context);
  }

  /// Loads the session saved under [id], or `null` when absent or unreadable
  /// (spec FR-009).
  Future<Result<PortableSession?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => _port.load(id, context);

  /// Lists every readable saved session with id/name/origin/updatedAt (spec
  /// FR-004 / FR-005).
  Future<Result<List<PortableSession>, AppFailure>> list(ZfaContext context) =>
      _port.list(context);

  /// Deletes the session under [id]; returns whether one was removed (spec
  /// FR-006).
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context) =>
      _port.delete(id, context);

  /// Exports the session saved under [id] to a self-contained, relocatable
  /// artifact (spec FR-007).
  Future<Result<PortableSessionArtifact, AppFailure>> export(
    String id,
    ZfaContext context,
  ) => _exportUseCase(id, context);

  /// Imports a [PortableSessionArtifact], returning the registered session
  /// (spec FR-008 / FR-010 / FR-011).
  Future<Result<PortableSession, AppFailure>> import(
    PortableSessionArtifact artifact,
    ZfaContext context,
  ) => _importUseCase(artifact, context);
}
