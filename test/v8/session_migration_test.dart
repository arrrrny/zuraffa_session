import 'dart:convert';

import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// AC4 (migration half) — versioned migration from zikzak_session-era
/// fixtures into the v8 snapshot shape.
void main() {
  group('AC4 migration — zikzak_session-era fixture', () {
    test('a v1 zikzak fixture migrates into a v8 SessionSnapshot', () {
      // A representative zikzak_session-era on-disk fixture: a flat cookie
      // list + a storage map, no profile/expiry typing.
      final fixture = jsonDecode('''
      {
        "version": 1,
        "id": "legacy-1",
        "origin": "https://shop.example",
        "cookies": [
          {"name": "cart", "value": "abc", "domain": "shop.example",
           "path": "/", "secure": true, "httpOnly": false}
        ],
        "storage": {
          "localStorage": {"k": "v"}
        }
      }
      ''') as Map<String, dynamic>;

      final migrator = ZikzakSessionMigrator();
      final snapshot = migrator.migrate(fixture).ok;

      expect(snapshot.metadata.id, 'legacy-1');
      expect(snapshot.metadata.type, 'browser');
      expect(snapshot.metadata.profileId, 'default');
      expect(snapshot.cookies.single.name, 'cart');
      expect(snapshot.partitions.single.area, 'localStorage');
      expect(snapshot.partitions.single.entries.single.key, 'k');
      // A migrated session is stamped with a fresh expiry marker of "none".
      expect(snapshot.metadata.expiresAt, isNull);
    });

    test(
      'an unknown/newer fixture version is rejected with a typed failure',
      () {
        final migrator = ZikzakSessionMigrator();
        final result = migrator.migrate({'version': 99, 'id': 'x'});
        expect(result.errorOrNull?.code, SessionFailures.unsupportedCode);
      },
    );

    test('a malformed fixture (missing id) is rejected, never crashes', () {
      final migrator = ZikzakSessionMigrator();
      final result = migrator.migrate({'version': 1, 'origin': 'https://x'});
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/id');
    });
  });

  group('AC4 migration — malformed shapes are typed, never coerced', () {
    final migrator = ZikzakSessionMigrator();

    Map<String, Object?> base() => {
      'version': 1,
      'id': 'legacy-1',
      'origin': 'https://shop.example',
    };

    test('a present-but-wrong-type cookies key is malformed', () {
      final result = migrator.migrate({...base(), 'cookies': 'nope'});
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies');
    });

    test('a non-map cookie entry is malformed', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [42],
      });
      expect(_violationPath(result.errorOrNull), '/cookies');
    });

    test('a present-but-wrong-type storage key is malformed', () {
      final result = migrator.migrate({...base(), 'storage': 'nope'});
      expect(_violationPath(result.errorOrNull), '/storage');
    });

    test('a non-map storage area is malformed', () {
      final result = migrator.migrate({
        ...base(),
        'storage': {'localStorage': 42},
      });
      expect(_violationPath(result.errorOrNull), '/storage');
    });

    test('a cookie missing its identity fields is malformed', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {'value': 'v', 'domain': 'shop.example'},
        ],
      });
      expect(_violationPath(result.errorOrNull), '/cookies/name');
    });

    test('a non-string storage key is malformed', () {
      final result = migrator.migrate({
        ...base(),
        'storage': {
          'localStorage': {1: 'v'},
        },
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/storage');
    });

    test('a non-string storage value is malformed', () {
      for (final bad in <Object?>[
        42,
        true,
        {'x': 1},
      ]) {
        final result = migrator.migrate({
          ...base(),
          'storage': {
            'localStorage': {'k': bad},
          },
        });
        expect(
          result.errorOrNull?.code,
          SessionFailures.malformedCode,
          reason: 'storage value $bad',
        );
        expect(
          _violationPath(result.errorOrNull),
          '/storage',
          reason: 'storage value $bad',
        );
      }
    });

    test('a missing origin reports the /origin pointer', () {
      final result = migrator.migrate({'version': 1, 'id': 'i'});
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/origin');
    });

    test('a missing cookie value reports /cookies/value', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {'name': 'n', 'domain': 'shop.example'},
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/value');
    });

    test('a missing cookie domain reports /cookies/domain', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {'name': 'n', 'value': 'v'},
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/domain');
    });

    test('a cookie without a path migrates to the root path', () {
      final snapshot = migrator.migrate({
        ...base(),
        'cookies': [
          {'name': 'n', 'value': 'v', 'domain': 'shop.example'},
        ],
      }).ok;
      expect(snapshot.cookies.single.path, '/');
    });
  });

  group('AC4 regression — wrong-typed cookie fields and version < 1 are typed failures, never a raw TypeError', () {
    final migrator = ZikzakSessionMigrator();

    Map<String, Object?> base() => {
      'version': 1,
      'id': 'legacy-1',
      'origin': 'https://shop.example',
      'cookies': [
        {'name': 'n', 'value': 'v', 'domain': 'shop.example'},
      ],
    };

    test('wrong-typed expiresAt (String) is malformed, not a TypeError', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {
            'name': 'n',
            'value': 'v',
            'domain': 'shop.example',
            'expiresAt': 'not-a-number',
          },
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/expiresAt');
    });

    test('wrong-typed path (num) is malformed, not a TypeError', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {'name': 'n', 'value': 'v', 'domain': 'shop.example', 'path': 7},
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/path');
    });

    test('wrong-typed secure (String) is malformed, not a TypeError', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {
            'name': 'n',
            'value': 'v',
            'domain': 'shop.example',
            'secure': 'yes',
          },
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/secure');
    });

    test('wrong-typed httpOnly (num) is malformed, not a TypeError', () {
      final result = migrator.migrate({
        ...base(),
        'cookies': [
          {'name': 'n', 'value': 'v', 'domain': 'shop.example', 'httpOnly': 1},
        ],
      });
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/httpOnly');
    });

    test('version 0 is rejected as unsupported', () {
      final result = migrator.migrate({...base(), 'version': 0});
      expect(result.errorOrNull?.code, SessionFailures.unsupportedCode);
    });

    test('version -1 is rejected as unsupported', () {
      final result = migrator.migrate({...base(), 'version': -1});
      expect(result.errorOrNull?.code, SessionFailures.unsupportedCode);
    });

    test('a non-finite expiresAt (1e400 in the fixture file) is malformed, '
        'never a raw UnsupportedError', () {
      final fixture = jsonDecode(
        '{"version":1,"id":"i","origin":"https://o",'
        '"cookies":[{"name":"n","value":"v","domain":"d",'
        '"expiresAt":1e400}]}',
      ) as Map<String, Object?>;
      final result = migrator.migrate(fixture);
      expect(result.errorOrNull?.code, SessionFailures.malformedCode);
      expect(_violationPath(result.errorOrNull), '/cookies/expiresAt');
    });

    test('double.infinity and double.nan expiresAt are malformed', () {
      for (final nonFinite in [double.infinity, double.nan]) {
        final result = migrator.migrate({
          ...base(),
          'cookies': [
            {
              'name': 'n',
              'value': 'v',
              'domain': 'shop.example',
              'expiresAt': nonFinite,
            },
          ],
        });
        expect(
          result.errorOrNull?.code,
          SessionFailures.malformedCode,
          reason: 'expiresAt=$nonFinite',
        );
        expect(_violationPath(result.errorOrNull), '/cookies/expiresAt');
      }
    });

    test('a finite fractional expiresAt still migrates truncated', () {
      final snapshot = migrator.migrate({
        ...base(),
        'cookies': [
          {
            'name': 'n',
            'value': 'v',
            'domain': 'shop.example',
            'expiresAt': 1.9,
          },
        ],
      }).ok;
      expect(snapshot.cookies.single.expiresAt, 1);
    });

    test('a well-typed cookie with a numeric expiresAt still migrates', () {
      final snapshot = migrator.migrate({
        ...base(),
        'cookies': [
          {
            'name': 'n',
            'value': 'v',
            'domain': 'shop.example',
            'path': '/',
            'expiresAt': 12345,
            'secure': true,
            'httpOnly': true,
          },
        ],
      }).ok;
      expect(snapshot.cookies.single.expiresAt, 12345);
      expect(snapshot.cookies.single.path, '/');
      expect(snapshot.cookies.single.secure, isTrue);
      expect(snapshot.cookies.single.httpOnly, isTrue);
    });
  });

  group('AC4 mock backend — ZfaStore + MockScenarioPolicy', () {
    test(
      'nominal policy stores and queries through a ZfaStore partition',
      () async {
        final backend = MockSessionBackend(
          scenario: const MockNominalScenario(),
        );
        final contract = HttpSessionAdapter(backend: backend);
        final ctx = ZfaContext.root();
        await contract.persist(_snapshot('m1'), ctx);
        final restored = (await contract.restore('m1', ctx)).ok;
        expect(restored, isNotNull);
        expect(restored!.metadata.id, 'm1');
        expect(backend.metadataDocuments.map((d) => d.id), contains('m1'));
      },
    );

    test('a failing scenario surfaces a typed backend failure', () async {
      final backend = MockSessionBackend(scenario: const MockFailingScenario());
      final contract = HttpSessionAdapter(backend: backend);
      final result = await contract.persist(_snapshot('m2'), ZfaContext.root());
      expect(result.errorOrNull?.code, SessionFailures.backendCode);
    });
  });
}

String? _violationPath(AppFailure? failure) =>
    failure is BoundaryViolationFailure ? failure.violations.single.path : null;

SessionSnapshot _snapshot(String id) => SessionSnapshot.fromTrusted(
  metadata: SessionMeta.fromTrusted(
    id: id,
    type: 'browser',
    origin: 'https://example.com',
    profileId: 'default',
    createdAt: 1,
    updatedAt: 2,
    expiresAt: null,
  ),
  cookies: const [],
  partitions: const [],
  credentials: const {},
);
