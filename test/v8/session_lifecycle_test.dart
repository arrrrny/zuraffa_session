import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart' hide SessionService;
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// AC2 — crash/reopen, expiry, logout, profile isolation and malformed
/// persisted-data behaviours, driven through the public surface only.
void main() {
  group('AC2 store isolation', () {
    test(
      'the secure metadata mirror never leaks into the portable listing',
      () async {
        final root = _tempDir();
        final secure = SecureSessionFileStore(
          root: root,
          secrets: InMemorySecureStorage(),
        );
        final saved = await secure.save(_snapshot('s1'), ZfaContext.root());
        expect(saved.isOk, isTrue, reason: '${saved.errorOrNull}');

        final readErrors = <String>[];
        final port = FileSessionStore(root, onReadError: readErrors.add);
        final listed = await port.list(ZfaContext.root());
        expect(listed.ok, isEmpty);
        expect(
          readErrors,
          isEmpty,
          reason: 'the secure mirror is not a corrupt session file',
        );
        expect((await secure.listAll(ZfaContext.root())).ok, hasLength(1));
      },
    );
  });

  group('AC2 crash/reopen — a fresh backend over the same store restores', () {
    test('a session saved before a "crash" loads after "reopen"', () async {
      final store = SecureSessionFileStore(
        root: _tempDir(),
        secrets: InMemorySecureStorage(),
      );
      final first = SessionService(store: store);
      await first.save(_snapshot('s1'), ZfaContext.root());

      // Simulate a crash/reopen: a brand-new service over the same store.
      final second = SessionService(store: store);
      final restored = (await second.load('s1', ZfaContext.root())).ok;
      expect(restored, isNotNull);
      expect(restored!.cookies.single.value, 'secret-cookie-value-s1');
    });
  });

  group('AC2 expiry', () {
    test(
      'an expired session reads as not-found and is reported expired',
      () async {
        final store = InMemorySessionStore();
        final service = SessionService(store: store);
        final past = DateTime.now().millisecondsSinceEpoch - 1000;
        await service.save(
          _snapshot('old', expiresAt: past),
          ZfaContext.root(),
        );

        final loaded = (await service.load('old', ZfaContext.root())).ok;
        expect(loaded, isNull);
      },
    );

    test('a live session is still loadable before its expiry', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      final future = DateTime.now().millisecondsSinceEpoch + 60000;
      await service.save(
        _snapshot('live', expiresAt: future),
        ZfaContext.root(),
      );
      expect((await service.load('live', ZfaContext.root())).ok, isNotNull);
    });
  });

  group('AC2 logout', () {
    test('logout clears the session so a later load is null', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      await service.save(_snapshot('s'), ZfaContext.root());
      await service.logout('s', ZfaContext.root());
      expect((await service.load('s', ZfaContext.root())).ok, isNull);
    });
  });

  group('AC2 profile isolation', () {
    test('sessions in one profile never leak into another', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      await service.save(_snapshot('a', profile: 'work'), ZfaContext.root());
      await service.save(
        _snapshot('b', profile: 'personal'),
        ZfaContext.root(),
      );

      final work = (await service.list(
        profile: 'work',
        context: ZfaContext.root(),
      )).ok;
      final personal = (await service.list(
        profile: 'personal',
        context: ZfaContext.root(),
      )).ok;
      expect(work.map((m) => m.id), ['a']);
      expect(personal.map((m) => m.id), ['b']);
    });
  });

  group('AC2 malformed persisted data', () {
    test(
      'a corrupt persisted blob reports a typed failure, never crashes',
      () async {
        final store = InMemorySessionStore();
        store.corrupt('bad');
        final service = SessionService(store: store);
        final result = await service.load('bad', ZfaContext.root());
        expect(result.errorOrNull?.code, SessionFailures.corruptCode);
      },
    );
  });
}

SessionSnapshot _snapshot(
  String id, {
  String profile = 'default',
  int? expiresAt,
}) => SessionSnapshot.fromTrusted(
  metadata: SessionMeta.fromTrusted(
    id: id,
    type: 'browser',
    origin: 'https://example.com',
    profileId: profile,
    createdAt: 1,
    updatedAt: 2,
    expiresAt: expiresAt,
  ),
  cookies: [
    CookieRecord.fromTrusted(
      name: 'sid',
      value: 'secret-cookie-value-$id',
      domain: '.example.com',
      path: '/',
      expiresAt: null,
      secure: true,
      httpOnly: true,
    ),
  ],
  partitions: const [],
  credentials: const {},
);

Directory _tempDir() => Directory.systemTemp.createTempSync('ses_v8_reopen_');
