import 'dart:convert';

import 'package:test/test.dart';
import 'package:zuraffa/zuraffa.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

/// AC4 (migration half) — versioned migration from zikzak_session-era
/// fixtures into the v8 snapshot shape.
void main() {
  group('AC4 migration — zikzak_session-era fixture', () {
    test('a v1 zikzak fixture migrates into a v8 SessionSnapshot', () {
      // A representative zikzak_session-era on-disk fixture: a flat cookie
      // list + a storage map, no profile/expiry typing.
      final fixture =
          jsonDecode('''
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
      ''')
              as Map<String, dynamic>;

      final migrator = ZikzakSessionMigrator();
      final snapshot = migrator.migrate(fixture);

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
        expect(
          () => migrator.migrate({'version': 99, 'id': 'x'}),
          throwsA(
            isA<SessionFailure>().having((f) => f.code, 'code', 'unsupported'),
          ),
        );
      },
    );

    test('a malformed fixture (missing id) is rejected, never crashes', () {
      final migrator = ZikzakSessionMigrator();
      expect(
        () => migrator.migrate({'version': 1, 'origin': 'https://x'}),
        throwsA(isA<SessionFailure>()),
      );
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
        await contract.persist(_snapshot('m1'), ctx: ctx);
        final restored = await contract.restore('m1', ctx: ctx);
        expect(restored, isNotNull);
        expect(restored!.metadata.id, 'm1');
      },
    );

    test('a failing scenario surfaces a typed SessionFailure', () async {
      final backend = MockSessionBackend(scenario: const MockFailingScenario());
      final contract = HttpSessionAdapter(backend: backend);
      await expectLater(
        contract.persist(_snapshot('m2'), ctx: ZfaContext.root()),
        throwsA(isA<SessionFailure>()),
      );
    });
  });
}

SessionSnapshot _snapshot(String id) => SessionSnapshot(
  metadata: SessionMeta(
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
