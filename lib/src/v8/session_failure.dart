import 'package:zuraffa_core/runtime.dart';

/// Typed, recoverable failures for the v8 session boundary (SES-V8-000).
///
/// There is no bespoke session exception hierarchy: every failure the secure
/// session layer reports is an [AppFailure] variant with a stable
/// machine-readable [AppFailure.code], so an adapter can branch on the code
/// instead of parsing a message. A failure NEVER carries secret material:
/// [AppFailure.message] is a fixed, secret-free string and any caller detail
/// is redacted before it reaches a message (AC3).
///
/// The at-rest store speaks [AppFailure.storage]; a caller that is not
/// authenticated gets [AppFailure.unauthenticated] (v8's
/// `UnauthenticatedFailure`, not v7's `UnauthorizedFailure`); a transport
/// failure gets [AppFailure.network] carrying its finite
/// [NetworkFailureReason] and the vendor code.
abstract final class SessionFailures {
  /// The persisted session bytes could not be decoded.
  static const String corruptCode = 'session.corrupt';

  /// No session is stored for the requested id.
  static const String notFoundCode = 'session.not_found';

  /// A migration input used an unsupported schema version.
  static const String unsupportedCode = 'session.unsupported';

  /// A migration input was malformed.
  static const String malformedCode = 'session.malformed';

  /// The secure backend reported a failure.
  static const String backendCode = 'session.backend';

  /// The stored session is corrupt and unreadable.
  ///
  /// The id is redacted: an id can itself be sensitive (a token used as a key)
  /// so it never appears in the message (AC3).
  static AppFailure corrupt(String id) => AppFailure.storage(
    message: 'The stored session is corrupt and unreadable.',
    code: corruptCode,
  );

  /// No session is stored for the given id (the id is redacted).
  static AppFailure notFound(String id) => AppFailure.notFound(
    message: 'No session is stored for the given id.',
    code: notFoundCode,
  );

  /// A migration input used an unsupported schema version.
  static AppFailure unsupported() => AppFailure.unexpected(
    message: 'The session fixture uses an unsupported schema version.',
    code: unsupportedCode,
  );

  /// A migration input was malformed.
  static AppFailure malformed(String path) => AppFailure.boundaryViolation(
    message: 'The session fixture is malformed.',
    code: malformedCode,
    violations: <FieldViolation>[
      FieldViolation(path: path, expected: 'valid fixture', actual: 'invalid'),
    ],
  );

  /// The secure backend reported a failure.
  static AppFailure backend() => AppFailure.storage(
    message: 'The secure session backend failed.',
    code: backendCode,
  );

  /// The caller is not authenticated; renew the session and retry.
  static AppFailure unauthenticated({String? provider, String? renewalHint}) =>
      AppFailure.unauthenticated(
        message: 'The session is not authenticated.',
        provider: provider,
        renewalHint: renewalHint,
      );

  /// A transport failure while reaching a remote session backend.
  static AppFailure network({
    required String message,
    NetworkFailureReason? reason,
    String? vendorCode,
  }) => AppFailure.network(
    message: message,
    reason: reason,
    vendorCode: vendorCode,
  );
}
