import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

import 'support/session_test_x.dart';

void main() {
  late Directory tempDir;
  late Directory storeDir;
  late SessionManager manager;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('zuraffa_session_mgr_');
    storeDir = Directory('${tempDir.path}/store');
    manager = SessionManager(port: FileSessionStore(storeDir));
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  PortableSession sessionFor(String id, String origin) =>
      PortableSession.fromTrusted(
        id: id,
        name: 'N-$id',
        origin: origin,
        createdAt: 1,
        updatedAt: 2,
        cookies: List.generate(
          2,
          (i) => CookieEntry.fromTrusted(
            name: 'c$i',
            value: 'v$i',
            domain: origin,
            path: '/',
            expiresAt: null,
            secure: true,
            httpOnly: false,
          ),
        ),
        storage: [
          StorageEntry.fromTrusted(
            key: 'k',
            value: 'v-$id',
            area: 'localStorage',
            origin: origin,
          ),
        ],
      );

  group('U19 — manager is a usable CRUD facade', () {
    test('manager_crud', () async {
      final s = sessionFor('a', 'https://a.test');
      await manager.saveOk(s);
      final loaded = await manager.loadOk('a');
      expect(loaded, isNotNull);
      expect(loaded!.id, 'a');
      expect((await manager.listOk()).length, 1);
      expect(await manager.deleteOk('a'), isTrue);
      expect(await manager.loadOk('a'), isNull);
    });
  });

  group('A1 — persist and restore after restart', () {
    test('persist_and_restore', () async {
      final original = sessionFor('s1', 'https://app.example.com');
      await manager.saveOk(original);
      // Simulated restart: a brand-new store over the same directory.
      final revived = SessionManager(port: FileSessionStore(storeDir));
      final restored = await revived.loadOk('s1');
      expect(restored, isNotNull);
      expect(restored!.toJson(), equals(original.toJson()));
    });
  });

  group('U21 — list surfaces metadata', () {
    test('manager_list_metadata', () async {
      await manager.saveOk(sessionFor('a', 'https://a.test'));
      await manager.saveOk(sessionFor('b', 'https://b.test'));
      final listed = await manager.listOk();
      expect(listed.map((s) => s.id), unorderedEquals(['a', 'b']));
      final a = listed.firstWhere((s) => s.id == 'a');
      expect(a.name, 'N-a');
      expect(a.origin, 'https://a.test');
      expect(a.updatedAt, 2);
    });
  });

  group('U22 — loading one session does not leak another\'s data', () {
    test('no_cross_leak', () async {
      await manager.saveOk(sessionFor('a', 'https://a.test'));
      await manager.saveOk(sessionFor('b', 'https://b.test'));
      final a = await manager.loadOk('a');
      final b = await manager.loadOk('b');
      expect(a!.storage.first.value, 'v-a');
      expect(b!.storage.first.value, 'v-b');
      expect(a.storage.any((e) => e.value == 'v-b'), isFalse);
      expect(b.storage.any((e) => e.value == 'v-a'), isFalse);
    });
  });

  group('U19b — validation failures carry wire-shape pointers', () {
    test('invalid fields map to JSON pointers', () async {
      final invalid = sessionFor('', 'https://a.test').copyWith(
        name: '',
        cookies: [
          CookieEntry.fromTrusted(
            name: '',
            value: 'v',
            domain: '',
            path: '/',
            expiresAt: null,
            secure: false,
            httpOnly: false,
          ),
        ],
      );

      final result = await manager.save(invalid, testContext);
      final failure = result.errorOrNull!;
      expect(failure.code, 'session.invalid');
      final violations = (failure as BoundaryViolationFailure).violations;
      expect(
        violations.map((violation) => violation.path),
        containsAll(<String>[
          '/id',
          '/name',
          '/cookies/0/name',
          '/cookies/0/domain',
        ]),
      );
    });
  });
}
