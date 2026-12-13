import '../entities/portable_session/portable_session.dart';

/// Thrown when a session fails validation (spec FR-010).
class SessionValidationException implements Exception {
  final List<String> errors;
  SessionValidationException(this.errors);

  @override
  String toString() => 'SessionValidationException: ${errors.join('; ')}';
}

/// One validation problem: a human-readable [message] and the RFC 6901
/// [pointer] of the offending field in the session's wire shape.
class SessionViolation {
  const SessionViolation(this.pointer, this.message);

  /// The JSON pointer into the wire shape (e.g. `/cookies/0/name`).
  final String pointer;

  /// The human-readable problem description.
  final String message;

  @override
  String toString() => message;
}

/// Validates and normalizes [PortableSession] data for consistency across
/// saves and imports (spec FR-010).
///
/// Validation is non-fatal: [validate] returns a list of messages rather than
/// throwing, so callers can report every problem at once. [validateAndNormalize]
/// throws [SessionValidationException] for convenience when a single hard stop
/// is preferred.
class SessionValidator {
  /// Permitted DOM storage areas (canonical casing).
  static const List<String> validAreas = ['localStorage', 'sessionStorage'];

  /// Default cookie path applied when none is provided.
  static const String defaultCookiePath = '/';

  /// Canonicalizes a storage [area] regardless of casing, or returns `null` if
  /// it is not a known area.
  static String? canonicalArea(String area) {
    final lower = area.trim().toLowerCase();
    for (final candidate in validAreas) {
      if (candidate.toLowerCase() == lower) return candidate;
    }
    return null;
  }

  /// Returns validation problems for [session] (empty list means valid).
  ///
  /// Each problem carries the message and the JSON pointer of the offending
  /// field in the session's wire shape (`/id`, `/cookies/0/name`, …), so
  /// consumers can branch on a stable location instead of parsing prose.
  List<SessionViolation> validateViolations(PortableSession session) {
    final violations = <SessionViolation>[];
    if (session.id.trim().isEmpty) {
      violations.add(
        const SessionViolation('/id', 'session id must not be empty'),
      );
    }
    if (session.name.trim().isEmpty) {
      violations.add(
        const SessionViolation('/name', 'session name must not be empty'),
      );
    }
    if (session.origin.trim().isEmpty) {
      violations.add(
        const SessionViolation('/origin', 'session origin must not be empty'),
      );
    }
    for (var i = 0; i < session.cookies.length; i++) {
      final cookie = session.cookies[i];
      if (cookie.name.trim().isEmpty) {
        violations.add(
          SessionViolation('/cookies/$i/name', 'cookie name must not be empty'),
        );
      }
      if (cookie.domain.trim().isEmpty) {
        violations.add(
          SessionViolation(
            '/cookies/$i/domain',
            'cookie domain must not be empty',
          ),
        );
      }
    }
    for (var i = 0; i < session.storage.length; i++) {
      final entry = session.storage[i];
      if (entry.key.trim().isEmpty) {
        violations.add(
          SessionViolation('/storage/$i/key', 'storage key must not be empty'),
        );
      }
      if (canonicalArea(entry.area) == null) {
        violations.add(
          SessionViolation(
            '/storage/$i/area',
            'storage area must be one of ${validAreas.join(', ')}',
          ),
        );
      }
      if (entry.origin.trim().isEmpty) {
        violations.add(
          SessionViolation(
            '/storage/$i/origin',
            'storage origin must not be empty',
          ),
        );
      }
    }
    return violations;
  }

  /// Returns validation errors for [session] (empty list means valid).
  List<String> validate(PortableSession session) => [
    for (final violation in validateViolations(session)) violation.message,
  ];

  /// Applies safe defaults without changing valid values: an empty cookie path
  /// becomes [defaultCookiePath]; a valid area's casing is normalized.
  PortableSession normalize(PortableSession session) {
    return session.copyWith(
      cookies: session.cookies.map((cookie) {
        if (cookie.path.trim().isEmpty) {
          return cookie.copyWith(path: defaultCookiePath);
        }
        return cookie;
      }).toList(),
      storage: session.storage.map((entry) {
        final canonical = canonicalArea(entry.area);
        if (canonical != null && canonical != entry.area) {
          return entry.copyWith(area: canonical);
        }
        return entry;
      }).toList(),
    );
  }

  /// Validates [session] and throws [SessionValidationException] if invalid,
  /// otherwise returns the normalized session.
  PortableSession validateAndNormalize(PortableSession session) {
    final errors = validate(session);
    if (errors.isNotEmpty) throw SessionValidationException(errors);
    return normalize(session);
  }
}
