import 'package:test/test.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

PortableSession validSession() => PortableSession.fromTrusted(
  id: 's1',
  name: 'Valid',
  origin: 'https://x.test',
  createdAt: 1,
  updatedAt: 2,
  cookies: [
    CookieEntry.fromTrusted(
      name: 'c',
      value: 'v',
      domain: '.x.test',
      path: '/',
      expiresAt: null,
      secure: true,
      httpOnly: false,
    ),
  ],
  storage: [
    StorageEntry.fromTrusted(
      key: 'k',
      value: 'v',
      area: 'localStorage',
      origin: 'https://x.test',
    ),
  ],
);

void main() {
  final validator = SessionValidator();

  group('U6 — accepts a fully valid session', () {
    test('accepts_valid', () {
      expect(validator.validate(validSession()), isEmpty);
    });
  });

  group('U7 — rejects a session with an empty id', () {
    test('rejects_empty_id', () {
      final errors = validator.validate(validSession().copyWith(id: ''));
      expect(errors, isNotEmpty);
      expect(errors.join(' ').toLowerCase(), contains('id'));
    });
  });

  group('U8 — rejects a cookie with an empty name', () {
    test('rejects_empty_cookie_name', () {
      final noName = validSession().copyWith(
        cookies: [
          CookieEntry.fromTrusted(
            name: '',
            value: 'v',
            domain: '.x.test',
            path: '/',
            expiresAt: null,
            secure: false,
            httpOnly: false,
          ),
        ],
      );
      expect(
        validator.validate(noName).join(' ').toLowerCase(),
        contains('cookie'),
      );
    });
  });

  group('U8 — rejects a cookie with a missing domain', () {
    test('rejects_missing_cookie_domain', () {
      final noDomain = validSession().copyWith(
        cookies: [
          CookieEntry.fromTrusted(
            name: 'c',
            value: 'v',
            domain: '',
            path: '/',
            expiresAt: null,
            secure: false,
            httpOnly: false,
          ),
        ],
      );
      expect(
        validator.validate(noDomain).join(' ').toLowerCase(),
        contains('cookie'),
      );
    });
  });

  group('U9 — defaults an absent cookie path to "/"', () {
    test('normalizes_path', () {
      final absent = validSession().copyWith(
        cookies: [
          CookieEntry.fromTrusted(
            name: 'c',
            value: 'v',
            domain: '.x.test',
            path: '',
            expiresAt: null,
            secure: false,
            httpOnly: false,
          ),
        ],
      );
      expect(validator.normalize(absent).cookies.first.path, '/');

      final explicit = validSession().copyWith(
        cookies: [
          CookieEntry.fromTrusted(
            name: 'c',
            value: 'v',
            domain: '.x.test',
            path: '/foo',
            expiresAt: null,
            secure: false,
            httpOnly: false,
          ),
        ],
      );
      expect(validator.normalize(explicit).cookies.first.path, '/foo');
    });
  });

  group(
    'U10 — rejects origins that are not absolute http(s) URLs with a host',
    () {
      test('rejects_bare_host_origin', () {
        final violations = validator.validateViolations(
          validSession().copyWith(origin: 'bare-host.example.com'),
        );
        expect(violations.map((v) => v.pointer), contains('/origin'));
      });

      test('rejects_non_http_scheme_origin', () {
        final violations = validator.validateViolations(
          validSession().copyWith(origin: 'ftp://example.com'),
        );
        expect(violations.map((v) => v.pointer), contains('/origin'));
      });

      test('rejects_arbitrary_text_origin', () {
        final violations = validator.validateViolations(
          validSession().copyWith(origin: 'not a url'),
        );
        expect(violations.map((v) => v.pointer), contains('/origin'));
      });

      test('rejects_http_url_without_host', () {
        final violations = validator.validateViolations(
          validSession().copyWith(origin: 'http://'),
        );
        expect(violations.map((v) => v.pointer), contains('/origin'));
      });

      test('rejects_invalid_storage_origin', () {
        final session = validSession().copyWith(
          storage: [
            validSession().storage.first.copyWith(
              origin: 'bare-host.example.com',
            ),
          ],
        );
        final violations = validator.validateViolations(session);
        expect(violations.map((v) => v.pointer), contains('/storage/0/origin'));
      });

      test('accepts_valid_http_and_https_origins', () {
        expect(validator.validateViolations(validSession()), isEmpty);
        final http = validSession().copyWith(origin: 'http://x.test');
        expect(
          validator.validateViolations(http).map((v) => v.pointer),
          isNot(contains('/origin')),
        );
      });

      test('rejects_malformed_uri_origin', () {
        for (final origin in ['http://[::1', 'http://x.test:%zz']) {
          final violations = validator.validateViolations(
            validSession().copyWith(origin: origin),
          );
          expect(violations.map((v) => v.pointer), contains('/origin'));
        }
      });
    },
  );

  group('U11 — rejects inverted timestamps', () {
    test('rejects_updatedAt_before_createdAt', () {
      final violations = validator.validateViolations(
        validSession().copyWith(createdAt: 2, updatedAt: 1),
      );
      expect(violations.map((v) => v.pointer), contains('/updatedAt'));
    });

    test('accepts_equal_timestamps', () {
      expect(
        validator.validateViolations(
          validSession().copyWith(createdAt: 7, updatedAt: 7),
        ),
        isEmpty,
      );
    });
  });

  group('U12 — rejects duplicate cookies', () {
    test('rejects_identical_duplicate_cookies', () {
      final cookie = validSession().cookies.first;
      final violations = validator.validateViolations(
        validSession().copyWith(cookies: [cookie, cookie]),
      );
      expect(violations.map((v) => v.pointer), contains('/cookies/1'));
      expect(
        violations.firstWhere((v) => v.pointer == '/cookies/1').message,
        contains('duplicate'),
      );
    });

    test('rejects_duplicates_ignoring_name_and_domain_case', () {
      final first = validSession().cookies.first;
      final twin = first.copyWith(name: first.name.toUpperCase());
      final violations = validator.validateViolations(
        validSession().copyWith(cookies: [first, twin]),
      );
      expect(violations.map((v) => v.pointer), contains('/cookies/1'));
    });

    test('accepts_distinct_cookies', () {
      final first = validSession().cookies.first;
      final distinct = first.copyWith(name: 'other');
      expect(
        validator.validateViolations(
          validSession().copyWith(cookies: [first, distinct]),
        ),
        isEmpty,
      );
    });
  });

  group('U13 — rejects duplicate storage entries', () {
    test('rejects_identical_duplicate_storage_entries', () {
      final entry = validSession().storage.first;
      final violations = validator.validateViolations(
        validSession().copyWith(storage: [entry, entry]),
      );
      expect(violations.map((v) => v.pointer), contains('/storage/1'));
      expect(
        violations.firstWhere((v) => v.pointer == '/storage/1').message,
        contains('duplicate'),
      );
    });

    test('rejects_duplicates_ignoring_area_case', () {
      final first = validSession().storage.first;
      final twin = first.copyWith(area: first.area.toUpperCase());
      final violations = validator.validateViolations(
        validSession().copyWith(storage: [first, twin]),
      );
      expect(violations.map((v) => v.pointer), contains('/storage/1'));
    });

    test('accepts_distinct_storage_entries', () {
      final first = validSession().storage.first;
      final distinct = first.copyWith(key: 'other');
      expect(
        validator.validateViolations(
          validSession().copyWith(storage: [first, distinct]),
        ),
        isEmpty,
      );
    });
  });
}
