import 'dart:io';

import 'package:test/test.dart';
import 'package:zuraffa_core/durable.dart';
import 'package:zuraffa_core/runtime.dart' show AppFailure, Err, Ok, Result;
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// AC2 (module half) — [SessionModule] registers its descriptors, starts the
/// file-backed store, serves traffic through its typed scope, and stops
/// idempotently.
void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('zuraffa_session_module_');
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  test('startup registers descriptors and opens the store', () async {
    final registry = ZfaTypeRegistry();
    final module = SessionModule(
      storeDir: tempDir,
      secrets: InMemorySecureStorage(),
    );

    expect(module.id, 'zuraffa_session');
    module.registerDescriptors(registry);
    expect(
      registry.contains(PortableSession.descriptor.typeName),
      isTrue,
      reason: 'the session entity descriptor is registered',
    );

    final started = await module.start(testContext);
    expect(started.isOk, isTrue, reason: '${started.errorOrNull}');
    expect(Directory('${tempDir.path}/sessions').existsSync(), isTrue);
    expect(module.scope, isNotNull);

    await module.stop();
  });

  test(
    'usage round-trips through the scope without a global locator',
    () async {
      final module = SessionModule(
        storeDir: tempDir,
        secrets: InMemorySecureStorage(),
      );
      await module.start(testContext);
      final scope = module.scope!;
      final session = PortableSession.fromTrusted(
        id: 'm1',
        name: 'Module One',
        origin: 'https://module.test',
        createdAt: 1,
        updatedAt: 2,
        cookies: const [],
        storage: const [],
      );

      await scope.port.saveOk(session);
      final loaded = await scope.port.loadOk('m1');
      expect(loaded, isNotNull);
      expect(loaded!.origin, 'https://module.test');
      expect(await scope.port.listOk(), hasLength(1));

      await module.stop();
    },
  );

  test('start is idempotent and stop is idempotent', () async {
    final module = SessionModule(
      storeDir: tempDir,
      secrets: InMemorySecureStorage(),
    );
    final first = await module.start(testContext);
    expect(first.isOk, isTrue);
    final again = await module.start(testContext);
    expect(again.isOk, isTrue);

    await module.stop();
    expect(module.scope, isNull);
    // A second stop releases nothing and never throws.
    await module.stop();
    expect(module.scope, isNull);
  });

  test(
    'stop flushes/closes the injected secure storage exactly once',
    () async {
      final secrets = _CountingStorage();
      final module = SessionModule(storeDir: tempDir, secrets: secrets);
      await module.start(testContext);

      await module.stop();
      expect(secrets.closes, 1, reason: 'stop releases the at-rest seam');
      expect(module.scope, isNull);

      await module.stop();
      expect(secrets.closes, 1, reason: 'idempotent stop never closes twice');
    },
  );

  test('start after stop is a typed Err over the closed seam', () async {
    final module = SessionModule(
      storeDir: tempDir,
      secrets: InMemorySecureStorage(),
    );
    await module.start(testContext);
    await module.stop();

    final restarted = await module.start(testContext);
    expect(restarted.isErr, isTrue, reason: 'the backend was closed');
    expect(restarted.errorOrNull?.code, 'session.start');
    expect(module.scope, isNull);
  });

  test('a failed close stays observable instead of vanishing', () async {
    final secrets = _FailingCloseStorage();
    final module = SessionModule(storeDir: tempDir, secrets: secrets);
    await module.start(testContext);

    await module.stop();
    expect(module.lastStopError, isNotNull);
    expect(module.lastStopError?.message, contains('flush'));

    await module.stop();
    expect(secrets.closes, 1, reason: 'the failing close is not retried');
  });

  test(
    'a corrupt session file is reported through the module onReadError sink',
    () async {
      final readErrors = <String>[];
      final module = SessionModule(
        storeDir: tempDir,
        secrets: InMemorySecureStorage(),
        onReadError: readErrors.add,
      );
      expect((await module.start(testContext)).isOk, isTrue);
      await File('${tempDir.path}/sessions/bad.json').writeAsString('{ nope');
      final listed = await module.scope!.port.list(testContext);
      expect(listed.valueOrNull, isEmpty);
      expect(readErrors.single, contains('bad'));
      await module.stop();
    },
  );

  test('a store without corrupt files never calls onReadError', () async {
    final readErrors = <String>[];
    final module = SessionModule(
      storeDir: tempDir,
      secrets: InMemorySecureStorage(),
      onReadError: readErrors.add,
    );
    expect((await module.start(testContext)).isOk, isTrue);
    final session = PortableSession.fromTrusted(
      id: 'clean1',
      name: 'Clean One',
      origin: 'https://clean.test',
      createdAt: 1,
      updatedAt: 2,
      cookies: const [],
      storage: const [],
    );
    await module.scope!.port.saveOk(session);
    expect(
      (await module.scope!.port.list(testContext)).valueOrNull,
      hasLength(1),
    );
    expect(readErrors, isEmpty);
    await module.stop();
  });

  test('stop closes the secrets seam after a failed start', () async {
    final blocker = File('${tempDir.path}/blocker');
    await blocker.writeAsString('block the store');
    final secrets = _CountingStorage();
    final module = SessionModule(
      storeDir: Directory(blocker.path),
      secrets: secrets,
    );
    final started = await module.start(testContext);
    expect(started.isErr, isTrue);
    await module.stop();
    expect(secrets.closes, 1);
  });

  test(
    'a throwing close is normalized into lastStopError and never escapes',
    () async {
      final secrets = _ThrowingCloseStorage();
      final module = SessionModule(storeDir: tempDir, secrets: secrets);
      final started = await module.start(testContext);
      expect(started.isOk, isTrue);

      await expectLater(module.stop(), completes);
      expect(module.lastStopError, isA<AppFailure>());
    },
  );
}

/// Counts [SecureStoragePort.close] calls so teardown is observable.
final class _CountingStorage extends InMemorySecureStorage {
  int closes = 0;

  @override
  Future<Result<void, AppFailure>> close() async {
    closes++;
    return const Ok<void, AppFailure>(null);
  }
}

/// Fails its one [SecureStoragePort.close] flush so teardown errors are
/// observable.
final class _FailingCloseStorage extends InMemorySecureStorage {
  int closes = 0;

  @override
  Future<Result<void, AppFailure>> close() async {
    closes++;
    return Err<void, AppFailure>(
      AppFailure.storage(message: 'the flush failed', code: 'session.backend'),
    );
  }
}

/// Throws from its one [SecureStoragePort.close] so a throwing teardown is
/// observable instead of escaping.
final class _ThrowingCloseStorage extends InMemorySecureStorage {
  int closes = 0;

  @override
  Future<Result<void, AppFailure>> close() async {
    closes++;
    throw StateError('close exploded');
  }
}
