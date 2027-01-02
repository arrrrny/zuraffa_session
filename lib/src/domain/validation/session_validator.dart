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

  /// Whether [origin] parses as an absolute `http`/`https` URL with a non-empty
  /// host. Rejects bare hosts (`bare-host.example.com`), other schemes
  /// (`ftp://…`), malformed input (`Uri.tryParse` returning `null`), and
  /// hostless URLs (`http://`).
  static bool _isValidOrigin(String origin) {
    final uri = Uri.tryParse(origin);
    if (uri == null) return false;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    return uri.host.isNotEmpty;
  }

  /// Duplicate key for a cookie: trimmed, case-insensitive [name] and [domain]
  /// (RFC 6265 treats both case-insensitively), [path] verbatim (case-sensitive).
  static String _cookieKey(String name, String domain, String path) =>
      '${name.trim().toLowerCase()}\u0000'
      '${domain.trim().toLowerCase()}\u0000'
      '$path';

  /// Duplicate key for a storage entry: canonical [area] (case-insensitive via
  /// [canonicalArea]), [origin] and [key] verbatim.
  static String _storageKey(String area, String origin, String key) =>
      '${canonicalArea(area) ?? area}\u0000$origin\u0000$key';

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
    } else if (!_isValidOrigin(session.origin)) {
      violations.add(
        SessionViolation(
          '/origin',
          'session origin must be an absolute http or https URL with a '
              'non-empty host, got "${session.origin}"',
        ),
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
      } else if (!_isValidOrigin(entry.origin)) {
        violations.add(
          SessionViolation(
            '/storage/$i/origin',
            'storage origin must be an absolute http or https URL with a '
                'non-empty host, got "${entry.origin}"',
          ),
        );
      }
    }
    if (session.updatedAt < session.createdAt) {
      violations.add(
        const SessionViolation(
          '/updatedAt',
          'updatedAt must not precede createdAt',
        ),
      );
    }
    final firstCookieByKey = <String, int>{};
    for (var i = 0; i < session.cookies.length; i++) {
      final cookie = session.cookies[i];
      final key = _cookieKey(cookie.name, cookie.domain, cookie.path);
      final first = firstCookieByKey[key];
      if (first == null) {
        firstCookieByKey[key] = i;
      } else {
        violations.add(
          SessionViolation(
            '/cookies/$i',
            'duplicate cookie (name=${cookie.name}, domain=${cookie.domain}, '
                'path=${cookie.path}) - first seen at /cookies/$first',
          ),
        );
      }
    }
    final firstStorageByKey = <String, int>{};
    for (var i = 0; i < session.storage.length; i++) {
      final entry = session.storage[i];
      final key = _storageKey(entry.area, entry.origin, entry.key);
      final first = firstStorageByKey[key];
      if (first == null) {
        firstStorageByKey[key] = i;
      } else {
        violations.add(
          SessionViolation(
            '/storage/$i',
            'duplicate storage entry (area=${entry.area}, '
                'origin=${entry.origin}, key=${entry.key}) '
                '- first seen at /storage/$first',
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
