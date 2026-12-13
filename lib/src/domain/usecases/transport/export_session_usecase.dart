import 'package:zuraffa_core/runtime.dart';

import '../../../data/transport/session_artifact_codec.dart';
import '../../../v8/session_failure.dart';
import '../../entities/portable_session_artifact/portable_session_artifact.dart';
import '../../session/session_port.dart';

/// Exports a stored session into a self-contained, relocatable artifact
/// (spec FR-007).
///
/// The port boundary is typed: an unknown id is an `Err` carrying
/// [AppFailure.notFound], never a thrown exception.
class ExportSessionUseCase {
  final SessionPort _port;

  ExportSessionUseCase(this._port);

  /// Loads the session under [id] and wraps it in a versioned, checksummed
  /// [PortableSessionArtifact].
  Future<Result<PortableSessionArtifact, AppFailure>> call(
    String id,
    ZfaContext context,
  ) async {
    final loaded = await _port.load(id, context);
    return loaded.fold<Result<PortableSessionArtifact, AppFailure>>(
      (session) => session == null
          ? Err<PortableSessionArtifact, AppFailure>(
              SessionFailures.notFound(id),
            )
          : Ok<PortableSessionArtifact, AppFailure>(
              const SessionArtifactCodec().encodeSession(session),
            ),
      (failure) => Err<PortableSessionArtifact, AppFailure>(failure),
    );
  }
}
