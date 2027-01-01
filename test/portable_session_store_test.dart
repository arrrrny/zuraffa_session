import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

import 'support/session_test_x.dart';

/// Spec `001-portable-browser-sessions` — the port surface (SC-004) drives
/// everything: CRUD, restart portability (US1), named-session isolation
/// (US2), cross-consumer/cross-path portability (US3), and corruption
/// fail-safety (FR-009/SC-005).
void main() {
  late Directory tempDir;
  late Directory storeDir;
  late List<String> readErrors;
  late FileSessionStore store;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('zuraffa_session_');
    storeDir = Directory('${tempDir.path}/store');
    readErrors = <String>[];
    store = FileSessionStore(storeDir, onReadError: readErrors.add);
  });

  tearDown(() async {
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  PortableSession sessionFor(
    String id,
    String name,
    String origin, {
    int cookieCount = 1,
  }) => PortableSession.fromTrusted(
    id: id,
    name: name,
    origin: origin,
    createdAt: 1000,
    updatedAt: 2000,
    cookies: List.generate(
      cookieCount,
      (i) => CookieEntry.fromTrusted(
        name: 'cookie-$i',
        value: 'value-$i-$id',
        domain: origin,
        path: '/',
        expiresAt: null,
        secure: true,
        httpOnly: false,
      ),
    ),
    storage: [
      StorageEntry.fromTrusted(
        key: 'auth',
        value: 'token-$id',
        area: 'localStorage',
        origin: origin,
      ),
      StorageEntry.fromTrusted(
        key: 'draft',
        value: 'note-$id',
        area: 'sessionStorage',
        origin: origin,
      ),
    ],
  );

  group('US1 — persist and restore across restarts', () {
    test(
      'save → fresh store instance (restart) → load restores exactly',
      () async {
        final session = sessionFor(
          's1',
          'Primary',
          'https://app.example.com',
          cookieCount: 3,
        );
        await store.saveOk(session);

        // Simulated restart: a brand-new store over the same directory.
        final revived = FileSessionStore(storeDir);
        final restored = await revived.loadOk('s1');

        expect(restored, isNotNull);
        expect(restored!.id, 's1');
        expect(restored.name, 'Primary');
        expect(restored.origin, 'https://app.example.com');
        expect(restored.cookies, hasLength(3));
        expect(restored.cookies.first.name, 'cookie-0');
        expect(restored.cookies.first.secure, isTrue);
        expect(restored.storage, hasLength(2));
        expect(
          restored.storage
              .firstWhere((entry) => entry.area == 'localStorage')
              .value,
          'token-s1',
        );
      },
    );

    test('an empty store reports zero sessions without error', () async {
      expect(await store.listOk(), isEmpty);
      expect(await store.loadOk('missing'), isNull);
      expect(await store.deleteOk('missing'), isFalse);
    });
  });

  group('US2 — named sessions load onto specific sites', () {
    test(
      'four distinct sessions coexist and load independently (forklift)',
      () async {
        final sessions = [
          sessionFor('browser-a', 'Account A', 'https://alpha.test'),
          sessionFor('browser-b', 'Account B', 'https://beta.test'),
          sessionFor('browser-c', 'Account C', 'https://gamma.test'),
          sessionFor('browser-d', 'Account D', 'https://delta.test'),
        ];
        for (final session in sessions) {
          await store.saveOk(session);
        }

        final listed = await store.listOk();
        expect(listed, hasLength(4));

        final a = await store.loadOk('browser-a');
        final d = await store.loadOk('browser-d');
        expect(a!.origin, 'https://alpha.test');
        expect(a.storage.first.value, 'token-browser-a');
        expect(d!.origin, 'https://delta.test');
        expect(d.storage.first.value, 'token-browser-d');
        expect(a.cookies.first.value, 'value-0-browser-a');
        expect(d.cookies.first.value, 'value-0-browser-d');
      },
    );

    test('loading a session onto a different site applies without '
        'corrupting others', () async {
      final x = sessionFor('for-x', 'X profile', 'https://x.test');
      await store.saveOk(x);
      await store.saveOk(sessionFor('for-y', 'Y profile', 'https://y.test'));

      // Re-key the same session data at another id/site (the "load onto
      // site Z" flow: the session unit itself is self-contained).
      final reloaded = x.copyWith(id: 'for-z', origin: 'https://z.test');
      await store.saveOk(reloaded);

      expect((await store.loadOk('for-z'))!.origin, 'https://z.test');
      expect((await store.loadOk('for-x'))!.origin, 'https://x.test');
      expect((await store.loadOk('for-y'))!.origin, 'https://y.test');
      expect(await store.listOk(), hasLength(3));
    });
  });

  group('US3 — portability across consumers and paths', () {
    test('a second consumer (new process model) sees saved sessions', () async {
      await store.saveOk(sessionFor('shared', 'Shared', 'https://shared.test'));

      // A separate consumer = another store instance at the same path.
      final consumer2 = FileSessionStore(storeDir);
      final listed = await consumer2.listOk();
      expect(listed, hasLength(1));
      expect(listed.first.id, 'shared');
      expect(await consumer2.loadOk('shared'), isNotNull);
    });

    test('a relocated store path lists and loads the same sessions', () async {
      await store.saveOk(sessionFor('moved', 'Movable', 'https://move.test'));

      // Relocate the whole directory; the sessions are plain files.
      final relocated = Directory('${tempDir.path}/relocated');
      await storeDir.rename(relocated.path);

      final storeAtNewPath = FileSessionStore(relocated);
      final listed = await storeAtNewPath.listOk();
      expect(listed, hasLength(1));
      expect(listed.first.name, 'Movable');
    });
  });

  group('FR-009/SC-005 — corruption fail-safety', () {
    test('a corrupt session file is skipped; others stay intact', () async {
      await store.saveOk(sessionFor('good-1', 'Good 1', 'https://one.test'));
      await store.saveOk(sessionFor('bad', 'Bad', 'https://bad.test'));
      await store.saveOk(sessionFor('good-2', 'Good 2', 'https://two.test'));

      // Simulate a mid-write kill: garbage bytes in one session file.
      final badFile = File('${storeDir.path}/sessions/bad.json');
      await badFile.writeAsString('{ this is not valid json !!');

      final listed = await store.listOk();
      expect(
        listed.map((s) => s.id),
        unorderedEquals(['good-1', 'good-2']),
        reason: 'corrupt session is skipped',
      );
      expect(readErrors, hasLength(1));
      expect(readErrors.single, contains('bad'));

      expect(await store.loadOk('good-1'), isNotNull);
      expect(await store.loadOk('good-2'), isNotNull);
      expect(
        await store.loadOk('bad'),
        isNull,
        reason: 'direct load of a corrupt session is not-found, no throw',
      );
    });

    test(
      'a half-written temp file from an interrupted save is ignored',
      () async {
        await store.saveOk(sessionFor('done', 'Done', 'https://done.test'));
        // The atomic-save leftover: a .tmp file that never got renamed.
        await File('${storeDir.path}/sessions/pending.json.tmp')
            .writeAsString('{"id":"pending","nam');

        final listed = await store.listOk();
        expect(listed.map((s) => s.id), ['done']);
        expect(
          readErrors,
          isEmpty,
          reason: 'tmp files are ignored, not reported as corruption',
        );
      },
    );

    test('load reports a corrupt wire payload through onReadError', () async {
      // Valid JSON with an id, but the body cannot be decoded as a session:
      // _decode throws SessionFileException and load reports it.
      await Directory('${storeDir.path}/sessions').create(recursive: true);
      await File('${storeDir.path}/sessions/bad-wire.json')
          .writeAsString('{"id":"bad-wire"}');

      expect(await store.loadOk('bad-wire'), isNull);
      expect(readErrors, hasLength(1));
      expect(readErrors.single, contains('corrupt'));
    });

    test('load reports malformed JSON through onReadError', () async {
      await Directory('${storeDir.path}/sessions').create(recursive: true);
      await File('${storeDir.path}/sessions/bad-json.json')
          .writeAsString('{ not json');

      expect(await store.loadOk('bad-json'), isNull);
      expect(readErrors, hasLength(1));
      expect(readErrors.single, contains('corrupt'));
    });

    test(
      'an unreadable file is reported by load and list, never thrown',
      () async {
        await store.saveOk(sessionFor('locked', 'Locked', 'https://l.test'));
        final file = File('${storeDir.path}/sessions/locked.json');
        await Process.run('chmod', ['000', file.path]);

        try {
          // Root reads through chmod 000; the mutant is only killable as
          // an unprivileged user (CI runners are).
          if (await _canRead(file)) {
            markTestSkipped('the file stayed readable after chmod 000');
            return;
          }

          expect(await store.loadOk('locked'), isNull);
          expect(readErrors, hasLength(1));
          expect(readErrors.single, contains('could not be read'));

          readErrors.clear();
          expect(await store.listOk(), isEmpty);
          expect(readErrors, hasLength(1));
          expect(readErrors.single, contains('could not be read'));
        } finally {
          await Process.run('chmod', ['600', file.path]);
        }
      },
      skip: Platform.environment['USER'] == 'root'
          ? 'root reads chmod 000 files'
          : false,
    );

    test('list is ordered by updatedAt, oldest first', () async {
      // Ten distinct updatedAt values in an order unrelated to the ids, so
      // the assertion does not depend on filesystem readdir order.
      const stamps = [700, 100, 900, 300, 500, 200, 800, 400, 1000, 600];
      for (var i = 0; i < stamps.length; i++) {
        final saved = sessionFor('s$i', 'S$i', 'https://s$i.test');
        await store.saveOk(saved.copyWith.call(updatedAt: stamps[i]));
      }

      final listed = await store.listOk();
      expect(listed, hasLength(stamps.length));
      for (var i = 1; i < listed.length; i++) {
        expect(
          listed[i - 1].updatedAt,
          lessThanOrEqualTo(listed[i].updatedAt),
          reason: 'list() returns sessions sorted by updatedAt',
        );
      }
      expect(listed.first.updatedAt, 100);
      expect(listed.last.updatedAt, 1000);
    });

    test('a session file missing its id is treated as corrupt', () async {
      await store.saveOk(sessionFor('ok', 'OK', 'https://ok.test'));
      await File('${storeDir.path}/sessions/no-id.json')
          .writeAsString('{"name":"idless"}');

      final listed = await store.listOk();
      expect(listed.map((s) => s.id), ['ok']);
      expect(readErrors, hasLength(1));
    });
  });

  group('typed boundary — filesystem errors never escape raw', () {
    test('an uncreatable store path is an Err, not a throw', () async {
      // A file where the sessions directory's parent should be: create()
      // fails with a FileSystemException, which must surface as AppFailure.
      final blocker = File('${tempDir.path}/blocked');
      await blocker.writeAsString('not a directory');
      final uncreatable = FileSessionStore(Directory(blocker.path));

      final saved = await uncreatable.save(
        sessionFor('x', 'X', 'https://x.test'),
        testContext,
      );
      expect(saved.isErr, isTrue, reason: 'the raw exception was normalized');
      expect(saved.errorOrNull?.code, 'session.write');
    });

    test(
      'a delete that cannot remove the file is an Err, not Ok(false)',
      () async {
        // chmod 500 on the sessions directory: still traversable (exists()
        // succeeds) but the owner cannot unlink entries, so file.delete()
        // throws FileSystemException — which must surface as AppFailure.storage,
        // not Ok(false) (issue #47).
        await store.saveOk(sessionFor('locked', 'Locked', 'https://l.test'));
        final file = File('${storeDir.path}/sessions/locked.json');
        await Process.run('chmod', ['500', file.parent.path]);
        try {
          final result = await store.delete('locked', testContext);
          expect(result.isErr, isTrue);
          expect(result.errorOrNull?.code, 'session.delete');
          expect(file.existsSync(), isTrue);
        } finally {
          await Process.run('chmod', ['755', file.parent.path]);
        }
      },
      skip: Platform.isWindows || Platform.environment['USER'] == 'root'
          ? 'chmod mode bits do not apply on Windows and root bypasses them'
          : false,
    );

    test('deleting an absent id is still Ok(false)', () async {
      expect(await store.deleteOk('missing'), isFalse);
    });
  });

  group('CRUD through the port (SC-004)', () {
    test('save/load/list/delete with no file internals in the test', () async {
      final SessionPort port = store;

      await port.saveOk(sessionFor('p1', 'Port One', 'https://port.test'));
      await port.saveOk(sessionFor('p2', 'Port Two', 'https://port2.test'));

      final loaded = await port.loadOk('p1');
      expect(loaded!.name, 'Port One');
      expect((await port.listOk()).length, 2);

      expect(await port.deleteOk('p1'), isTrue);
      expect(await port.loadOk('p1'), isNull);
      expect((await port.listOk()).length, 1);
      expect(await port.deleteOk('p1'), isFalse, reason: 'already deleted');
    });

    test('overwriting a session keeps a single copy', () async {
      await store.saveOk(sessionFor('dup', 'First', 'https://dup.test'));
      await store.saveOk(sessionFor('dup', 'Second', 'https://dup2.test'));

      expect(await store.listOk(), hasLength(1));
      expect((await store.loadOk('dup'))!.name, 'Second');
    });

    test('concurrent saves of the same id all succeed and leave one complete session', () async {
      for (var i = 0; i < 20; i++) {
        final a = sessionFor('same', 'A$i', 'https://a.test');
        final b = sessionFor('same', 'B$i', 'https://b.test');
        final results = await Future.wait([
          store.save(a, testContext),
          store.save(b, testContext),
        ]);
        expect(
          results.every((r) => r.isOk),
          isTrue,
          reason: 'iteration $i: concurrent saves of one id must all succeed',
        );

        final loaded = await store.loadOk('same');
        expect(loaded, isNotNull);
        expect(
          loaded!.name == 'A$i' || loaded.name == 'B$i',
          isTrue,
          reason: 'iteration $i: the stored session must be one of the two',
        );
        expect(loaded.cookies, hasLength(1));
        expect(loaded.storage, hasLength(2));
      }

      // No temp files may remain: every save cleans up after itself.
      final sessions = Directory('${storeDir.path}/sessions');
      final leftovers = <String>[];
      await for (final entity in sessions.list(recursive: true)) {
        if (entity is File && entity.path.endsWith('.tmp')) {
          leftovers.add(entity.path);
        }
      }
      expect(
        leftovers,
        isEmpty,
        reason: 'no .tmp temp files left behind after concurrent saves',
      );
    });
  });
}

/// Whether the current user can still read [file] despite its mode.
Future<bool> _canRead(File file) async {
  try {
    await file.readAsString();
    return true;
  } on FileSystemException {
    return false;
  }
}
