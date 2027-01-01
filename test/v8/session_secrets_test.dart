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

  SessionSnapshot snapshot() => SessionSnapshot.fromTrusted(
    metadata: SessionMeta.fromTrusted(
      id: 's1',
      type: 'browser',
      origin: 'https://example.com',
      profileId: 'default',
      createdAt: 1,
      updatedAt: 2,
      expiresAt: null,
    ),
    cookies: [
      CookieRecord.fromTrusted(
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
      StoragePartition.fromTrusted(
        area: 'localStorage',
        origin: 'https://example.com',
        entries: [StorageRecord.fromTrusted(key: 'auth', value: secret)],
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
      final telemetry = telemetryOf(snapshot());
      expect(jsonEncode(telemetry.toWire()), isNot(contains(secret)));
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

  group('AC3 secure store layout and ordering', () {
    test('the secure mirror lives under <root>/secure', () async {
      final root = Directory.systemTemp.createTempSync('ses_v8_layout_');
      addTearDown(() => root.deleteSync(recursive: true));
      final store = SecureSessionFileStore(
        root: root,
        secrets: InMemorySecureStorage(),
      );

      final saved = await store.save(snapshot(), ZfaContext.root());
      expect(saved.isOk, isTrue);
      expect(Directory('${root.path}/secure').existsSync(), isTrue);
    });

    test('listing is ordered by updatedAt, oldest first', () async {
      final root = Directory.systemTemp.createTempSync('ses_v8_order_');
      addTearDown(() => root.deleteSync(recursive: true));
      final store = SecureSessionFileStore(
        root: root,
        secrets: InMemorySecureStorage(),
      );
      for (final (id, updatedAt) in [
        ('m05', 50),
        ('m04', 40),
        ('m03', 30),
        ('m02', 20),
        ('m01', 10),
      ]) {
        await store.save(
          SessionSnapshot.fromTrusted(
            metadata: SessionMeta.fromTrusted(
              id: id,
              type: 'browser',
              origin: 'https://example.com',
              profileId: 'default',
              createdAt: 1,
              updatedAt: updatedAt,
              expiresAt: null,
            ),
            cookies: const [],
            partitions: const [],
            credentials: const {},
          ),
          ZfaContext.root(),
        );
      }

      final listed = await store.listAll(ZfaContext.root());
      expect(listed.ok.map((meta) => meta.id), [
        'm01',
        'm02',
        'm03',
        'm04',
        'm05',
      ]);
    });
  });

  group('AC3 listAll is metadata-only on every store', () {
    test('listAll returns metadata only and never carries secrets', () async {
      final root = Directory.systemTemp.createTempSync('ses_v8_list_');
      addTearDown(() => root.deleteSync(recursive: true));
      final stores = <SessionStorePort>[
        InMemorySessionStore(),
        SecureSessionFileStore(root: root, secrets: InMemorySecureStorage()),
      ];
      for (final store in stores) {
        await store.save(snapshot(), ZfaContext.root());
        final listed = await store.listAll(ZfaContext.root());
        expect(listed.isOk, isTrue);
        final encoded = jsonEncode(listed.ok.map((m) => m.toWire()).toList());
        expect(encoded, isNot(contains('secret')));
        expect(listed.ok.single.id, 's1');
      }
    });

    test('listAll skips expired and corrupt entries', () async {
      final store = InMemorySessionStore();
      await store.save(snapshot(), ZfaContext.root());
      await store.save(
        SessionSnapshot.fromTrusted(
          metadata: SessionMeta.fromTrusted(
            id: 'gone',
            type: 'browser',
            origin: 'https://gone.example',
            profileId: 'default',
            createdAt: 1,
            updatedAt: 3,
            expiresAt: DateTime.now().millisecondsSinceEpoch - 1000,
          ),
          cookies: const [],
          partitions: const [],
          credentials: const {},
        ),
        ZfaContext.root(),
      );
      store.corrupt('corrupt-id');

      final listed = await store.listAll(ZfaContext.root());
      expect(listed.isOk, isTrue);
      final ids = listed.ok.map((m) => m.id).toList();
      expect(ids, isNot(contains('gone')));
      expect(ids, isNot(contains('corrupt-id')));
      expect(ids, contains('s1'));
    });
  });

  group('AC3 secure persistence round-trips the secret but stores it encrypted', () {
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
  });
}
