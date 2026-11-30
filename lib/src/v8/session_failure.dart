/// Typed, recoverable failures for the v8 session boundary (SES-V8-000).
///
/// Every failure the secure session layer reports surfaces as a
/// [SessionFailure] with a stable machine-readable [code], so an adapter can
/// branch on the code instead of parsing a message. A failure NEVER carries
/// secret material: [message] is a fixed, secret-free string and any caller
/// detail is redacted before it reaches the message (AC3).
library;

/// A typed, recoverable session-boundary error.
class SessionFailure implements Exception {
  /// Machine-readable reason, stable across releases.
  final String code;

  /// Secret-free human-readable description.
  final String message;

  const SessionFailure(this.code, this.message);

  /// The session at the requested id does not exist (or has expired).
  ///
  /// The [id] is redacted — an id can itself be sensitive (a token used as a
  /// key), so it never appears in the message (AC3).
  factory SessionFailure.notFound(String id) =>
      SessionFailure('not_found', 'No session is stored for the given id.');

  /// The persisted session bytes could not be decoded.
  ///
  /// [detail] is accepted for call-site symmetry but is redacted: a corrupt
  /// blob can contain secret material, so it never reaches the message (AC3).
  factory SessionFailure.corrupt(String id, {String? detail}) => SessionFailure(
    'corrupt',
    'The stored session is corrupt and unreadable.',
  );

  /// The session has expired.
  factory SessionFailure.expired(String id) =>
      SessionFailure('expired', 'The session has expired.');

  /// A migration input used an unsupported schema version.
  factory SessionFailure.unsupported(String detail) => SessionFailure(
    'unsupported',
    'The session fixture uses an unsupported schema version.',
  );

  /// A migration input was malformed.
  factory SessionFailure.malformed(String detail) =>
      SessionFailure('malformed', 'The session fixture is malformed.');

  /// The secure backend reported a failure (e.g. a corrupt secure entry).
  factory SessionFailure.backend(String detail) =>
      SessionFailure('backend', 'The secure session backend failed.');

  @override
  String toString() => 'SessionFailure($code): $message';
}
