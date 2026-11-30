import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa/zuraffa.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

/// AC2 — crash/reopen, expiry, logout, profile isolation and malformed
/// persisted-data behaviours, driven through the public surface only.
void main() {
  group('AC2 crash/reopen — a fresh backend over the same store restores', () {
    test('a session saved before a "crash" loads after "reopen"', () async {
      final store = SecureSessionFileStore(
        root: _tempDir(),
        secrets: InMemorySecureStorage(),
      );
      final first = SessionService(store: store);
      await first.save(_snapshot('s1'), ctx: ZfaContext.root());

      // Simulate a crash/reopen: a brand-new service over the same store.
      final second = SessionService(store: store);
      final restored = await second.load('s1', ctx: ZfaContext.root());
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
          ctx: ZfaContext.root(),
        );

        final loaded = await service.load('old', ctx: ZfaContext.root());
        expect(loaded, isNull);
      },
    );

    test('a live session is still loadable before its expiry', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      final future = DateTime.now().millisecondsSinceEpoch + 60000;
      await service.save(
        _snapshot('live', expiresAt: future),
        ctx: ZfaContext.root(),
      );
      expect(await service.load('live', ctx: ZfaContext.root()), isNotNull);
    });
  });

  group('AC2 logout', () {
    test('logout clears the session so a later load is null', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      await service.save(_snapshot('s'), ctx: ZfaContext.root());
      await service.logout('s', ctx: ZfaContext.root());
      expect(await service.load('s', ctx: ZfaContext.root()), isNull);
    });
  });

  group('AC2 profile isolation', () {
    test('sessions in one profile never leak into another', () async {
      final store = InMemorySessionStore();
      final service = SessionService(store: store);
      await service.save(
        _snapshot('a', profile: 'work'),
        ctx: ZfaContext.root(),
      );
      await service.save(
        _snapshot('b', profile: 'personal'),
        ctx: ZfaContext.root(),
      );

      final work = await service.list(profile: 'work', ctx: ZfaContext.root());
      final personal = await service.list(
        profile: 'personal',
        ctx: ZfaContext.root(),
      );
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
        await expectLater(
          service.load('bad', ctx: ZfaContext.root()),
          throwsA(
            isA<SessionFailure>().having((f) => f.code, 'code', 'corrupt'),
          ),
        );
      },
    );
  });
}

SessionSnapshot _snapshot(
  String id, {
  String profile = 'default',
  int? expiresAt,
}) => SessionSnapshot(
  metadata: SessionMeta(
    id: id,
    type: 'browser',
    origin: 'https://example.com',
    profileId: profile,
    createdAt: 1,
    updatedAt: 2,
    expiresAt: expiresAt,
  ),
  cookies: [
    CookieRecord(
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
