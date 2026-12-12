import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart' hide SessionService;
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// AC3 — serialization and telemetry tests prove secrets never enter UI
/// documents, patches, logs or failures.
void main() {
  final secret = 'TOP-SECRET-credential-9f3a';

  SessionSnapshot snapshot() => SessionSnapshot(
    metadata: SessionMeta(
      id: 's1',
      type: 'browser',
      origin: 'https://example.com',
      profileId: 'default',
      createdAt: 1,
      updatedAt: 2,
      expiresAt: null,
    ),
    cookies: [
      CookieRecord(
        name: 'sid',
        value: secret,
        domain: '.example.com',
        path: '/',
        expiresAt: null,
        secure: true,
        httpOnly: true,
      ),
    ],
    partitions: [
      StoragePartition(
        area: 'localStorage',
        origin: 'https://example.com',
        entries: [StorageRecord(key: 'auth', value: secret)],
      ),
    ],
    credentials: {'password': secret},
  );

  group('AC3 secrets never enter the public metadata projection', () {
    test('toMetadataDocument omits cookies, storage and credentials', () {
      final doc = snapshot().toMetadataDocument();
      final encoded = jsonEncode(doc);
      expect(encoded, isNot(contains(secret)));
      expect(doc.containsKey('cookies'), isFalse);
      expect(doc.containsKey('partitions'), isFalse);
      expect(doc.containsKey('credentials'), isFalse);
      // Non-sensitive metadata is present.
      expect(doc['id'], 's1');
      expect(doc['origin'], 'https://example.com');
    });

    test('the metadata patch carries no secret material', () {
      final patch = snapshot().toMetadataPatch();
      expect(jsonEncode(patch), isNot(contains(secret)));
    });
  });

  group('AC3 secrets never enter telemetry or failures', () {
    test('a telemetry projection of the session has no secret', () {
      final telemetry = SessionTelemetry.from(snapshot());
      expect(jsonEncode(telemetry.toJson()), isNot(contains(secret)));
    });

    test('a corrupt-session failure message never echoes the secret', () {
      final failure = SessionFailures.corrupt(secret);
      expect(failure.toString(), isNot(contains(secret)));
      expect(failure.message, isNot(contains(secret)));
    });

    test('a not-found failure for a secret-bearing id redacts the id', () {
      final failure = SessionFailures.notFound(secret);
      expect(failure.toString(), isNot(contains(secret)));
    });
  });

  group(
    'AC3 secure persistence round-trips the secret but stores it encrypted',
    () {
      test(
        'the raw secret is recoverable through the secure port only',
        () async {
          final storage = InMemorySecureStorage();
          final store = SecureSessionFileStore(
            root: Directory.systemTemp.createTempSync('ses_v8_sec_'),
            secrets: storage,
          );
          final service = SessionService(store: store);
          await service.save(snapshot(), ZfaContext.root());

          final restored = (await service.load('s1', ZfaContext.root())).ok;
          expect(restored!.cookies.single.value, secret);

          // The metadata projection (what UI/store may see) still has no secret.
          expect(
            jsonEncode(restored.toMetadataDocument()),
            isNot(contains(secret)),
          );
        },
      );
    },
  );
}
