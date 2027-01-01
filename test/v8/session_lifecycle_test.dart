import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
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
      final first = SecureSessionService(store: store);
      await first.save(_snapshot('s1'), ZfaContext.root());

      // Simulate a crash/reopen: a brand-new service over the same store.
      final second = SecureSessionService(store: store);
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
        final service = SecureSessionService(store: store);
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
      final service = SecureSessionService(store: store);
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
      final service = SecureSessionService(store: store);
      await service.save(_snapshot('s'), ZfaContext.root());
      await service.logout('s', ZfaContext.root());
      expect((await service.load('s', ZfaContext.root())).ok, isNull);
    });
  });

  group('AC2 profile isolation', () {
    test('sessions in one profile never leak into another', () async {
      final store = InMemorySessionStore();
      final service = SecureSessionService(store: store);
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
        final service = SecureSessionService(store: store);
        final result = await service.load('bad', ZfaContext.root());
        expect(result.errorOrNull?.code, SessionFailures.corruptCode);
      },
    );
  });

  group('AC2 store semantics', () {
    test('saving over a corrupt id clears the corrupt marker', () async {
      final store = InMemorySessionStore();
      store.corrupt('x');
      final saved = await store.save(_snapshot('x'), ZfaContext.root());
      expect(saved.isOk, isTrue);

      final loaded = await store.load('x', ZfaContext.root());
      expect(loaded.errorOrNull, isNull);
      expect(loaded.valueOrNull, isNotNull);
    });

    test('deleting clears the corrupt marker and reports existence', () async {
      final store = InMemorySessionStore();
      store.corrupt('x');
      final missing = await store.delete('x', ZfaContext.root());
      expect(missing.valueOrNull, isFalse);
      final after = await store.load('x', ZfaContext.root());
      expect(after.errorOrNull, isNull, reason: 'the corrupt marker is gone');
      expect(after.valueOrNull, isNull);

      await store.save(_snapshot('y'), ZfaContext.root());
      expect((await store.delete('y', ZfaContext.root())).valueOrNull, isTrue);
      expect((await store.delete('y', ZfaContext.root())).valueOrNull, isFalse);
    });

    test('listing is ordered by updatedAt, oldest first', () async {
      final store = InMemorySessionStore();
      await store.save(_snapshot('newer', updatedAt: 20), ZfaContext.root());
      await store.save(_snapshot('older', updatedAt: 10), ZfaContext.root());
      final listed = await store.listAll(ZfaContext.root());
      expect(listed.ok.map((session) => session.metadata.id), [
        'older',
        'newer',
      ]);
    });

    test('expiry is inclusive of the expiry instant', () {
      final meta = SessionMeta.fromTrusted(
        id: 'e',
        type: 'browser',
        origin: 'https://e.example',
        profileId: 'default',
        createdAt: 1,
        updatedAt: 2,
        expiresAt: 100,
      );
      expect(meta.isExpired(at: 99), isFalse);
      expect(meta.isExpired(at: 100), isTrue);
    });

    test('the metadata patch carries expiresAt only when set', () {
      expect(
        _snapshot('e', expiresAt: 123).toMetadataPatch()['expiresAt'],
        123,
      );
      expect(
        _snapshot('n').toMetadataPatch().containsKey('expiresAt'),
        isFalse,
      );
    });
  });

  group('AC3 envelope integrity (issue #37)', () {
    test('a failed mirror write rolls back the secure envelope', () async {
      final root = _tempDir();
      Directory('${root.path}/secure').createSync(recursive: true);
      Directory('${root.path}/secure/s1.meta.json.tmp')
          .createSync(recursive: true);
      final secrets = InMemorySecureStorage();
      final store = SecureSessionFileStore(root: root, secrets: secrets);

      final res = await store.save(_snapshot('s1'), ZfaContext.root());

      expect(res.isErr, isTrue);
      expect(res.errorOrNull?.code, 'session.write');
      expect(
        (await secrets.read('session:s1')).valueOrNull,
        isNull,
        reason: 'the envelope is rolled back when the mirror write fails',
      );
    });

    test('load rejects an envelope whose metadata.id does not match the requested id', () async {
      final root = _tempDir();
      final secrets = InMemorySecureStorage();
      final store = SecureSessionFileStore(root: root, secrets: secrets);

      final saved = await store.save(_snapshot('real'), ZfaContext.root());
      expect(saved.isOk, isTrue);

      final envelope = Map<String, Object?>.from(
        (await secrets.read('session:real')).valueOrNull!,
      );
      final metadata = Map<String, Object?>.from(envelope['metadata']! as Map);
      metadata['id'] = 'other';
      envelope['metadata'] = metadata;
      await secrets.write('session:real', envelope);

      final res = await store.load('real', ZfaContext.root());

      expect(res.errorOrNull?.code, SessionFailures.corruptCode);
    });
  });

  group('AC3 delete consistency (issue #50)', () {
    test('a failed envelope removal drops the mirror so the session cannot be listed as a ghost', () async {
      final root = _tempDir();
      final store = SecureSessionFileStore(
        root: root,
        secrets: _FailingRemoveStorage(),
      );

      // seed: the failing store's write is inherited and succeeds
      final saved = await store.save(_snapshot('s1'), ZfaContext.root());
      expect(saved.isOk, isTrue);

      final res = await store.delete('s1', ZfaContext.root());

      expect(res.isErr, isTrue);
      // The mirror is the index and is removed first, so a failed envelope
      // removal can never leave a listed session without its secret half.
      expect(File('${root.path}/secure/s1.meta.json').existsSync(), isFalse);
      expect((await store.listAll(ZfaContext.root())).ok, isEmpty);
    });

    test(
      'an orphaned mirror under a missing envelope reads as session.corrupt',
      () async {
        final root = _tempDir();
        final secrets = InMemorySecureStorage();
        final store = SecureSessionFileStore(root: root, secrets: secrets);

        final saved = await store.save(_snapshot('s1'), ZfaContext.root());
        expect(saved.isOk, isTrue);

        // drop the envelope, keep the mirror
        await secrets.remove('session:s1');

        final r = await store.load('s1', ZfaContext.root());
        expect(r.errorOrNull?.code, SessionFailures.corruptCode);
      },
    );

    test('a never-saved id still reads as Ok(null)', () async {
      final root = _tempDir();
      final store = SecureSessionFileStore(
        root: root,
        secrets: InMemorySecureStorage(),
      );
      expect((await store.load('nope', ZfaContext.root())).valueOrNull, isNull);
    });
  });
}

SessionSnapshot _snapshot(
  String id, {
  String profile = 'default',
  int? expiresAt,
  int updatedAt = 2,
}) => SessionSnapshot.fromTrusted(
  metadata: SessionMeta.fromTrusted(
    id: id,
    type: 'browser',
    origin: 'https://example.com',
    profileId: profile,
    createdAt: 1,
    updatedAt: updatedAt,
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

/// Fails every envelope removal so a delete can be observed mid-flight; its
/// [write] is inherited and succeeds, so it can seed a store on a real root.
final class _FailingRemoveStorage extends InMemorySecureStorage {
  @override
  Future<Result<bool, AppFailure>> remove(String key) async =>
      Err<bool, AppFailure>(
        AppFailure.storage(message: 'refused', code: 'session.backend'),
      );
}
