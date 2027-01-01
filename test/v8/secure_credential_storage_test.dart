import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// The bridge half of AC2: the session at-rest seam backed by zuraffa_core's
/// async [SecureCredentialService] (zuraffa_core#346) round-trips maps as
/// encoded secrets and propagates the credential store's typed failures.
void main() {
  test(
    'write/read/remove round-trip a map through the credential store',
    () async {
      final credentials = _FakeCredentialService();
      final storage = SecureCredentialStorage(credentials);

      final written = await storage.write('session:s1', {
        'id': 's1',
        'cookies': [
          {'name': 'sid', 'value': 'abc'},
        ],
      });
      expect(written.isOk, isTrue, reason: '${written.errorOrNull}');
      expect(credentials.values['session:s1'], isA<String>());

      final read = (await storage.read('session:s1')).ok;
      expect(read, isNotNull);
      expect(read!['id'], 's1');
      expect(read['cookies'], [
        {'name': 'sid', 'value': 'abc'},
      ]);

      expect((await storage.remove('session:s1')).ok, isTrue);
      expect((await storage.read('session:s1')).ok, isNull);
      expect((await storage.remove('session:s1')).ok, isFalse);
    },
  );

  test('a refused credential read/write surfaces as the same Err', () async {
    final credentials = _FakeCredentialService(fail: true);
    final storage = SecureCredentialStorage(credentials);
    final failure = AppFailure.storage(message: 'keychain refused', code: 'kc');

    expect(
      (await storage.write('k', {'a': 1})).errorOrNull?.message,
      failure.message,
    );
    expect((await storage.read('k')).errorOrNull?.message, failure.message);
    expect((await storage.remove('k')).errorOrNull?.message, failure.message);
  });

  test('a corrupt stored payload is a typed Err, never a throw', () async {
    final credentials = _FakeCredentialService();
    credentials.values['session:SECRET-ID'] = 'not json';
    final storage = SecureCredentialStorage(credentials);
    final read = await storage.read('session:SECRET-ID');
    expect(read.isErr, isTrue);
    expect(read.errorOrNull!.code, 'session.backend');
    expect(
      read.errorOrNull!.message,
      isNot(contains('SECRET-ID')),
      reason: 'the message never carries the storage key/session id (AC3)',
    );
    expect(
      read.errorOrNull!.message,
      'The stored session envelope is corrupt.',
      reason: 'fixed, secret-free message',
    );
  });

  test('a non-encodable map is a typed Err, never a throw', () async {
    final storage = SecureCredentialStorage(_FakeCredentialService());
    final written = await storage.write('session:SECRET-ID', {
      'when': DateTime(2026),
    });
    expect(written.isErr, isTrue, reason: 'write keeps the Result contract');
    expect(written.errorOrNull?.code, 'session.backend');
    expect(
      written.errorOrNull?.message,
      isNot(contains('SECRET-ID')),
      reason: 'the message never carries the storage key/session id (AC3)',
    );
    expect(
      written.errorOrNull?.message,
      'The session envelope is not encodable.',
      reason: 'fixed, secret-free message',
    );
  });

  test('the in-memory port reports whether remove changed anything', () async {
    final storage = InMemorySecureStorage();
    await storage.write('k', {'a': 1});
    expect((await storage.remove('k')).ok, isTrue);
    expect(
      (await storage.remove('k')).ok,
      isFalse,
      reason: 'removing an absent key is false, not an error',
    );
  });

  test(
    'in-memory storage deep-copies nested maps and lists on write and read',
    () async {
      final mem = InMemorySecureStorage();
      final source = <String, Object?>{
        'cookies': [
          <String, Object?>{'value': 'a'},
        ],
      };
      await mem.write('k', source);
      ((source['cookies'] as List).first as Map)['value'] = 'mutated';
      expect(((await mem.read('k')).valueOrNull!['cookies'] as List).first, {
        'value': 'a',
      }, reason: 'mutating the written map must not reach the stored envelope');

      final returned = (await mem.read('k')).valueOrNull!;
      ((returned['cookies'] as List).first as Map)['value'] = 'mutated';
      (returned['cookies'] as List).add('extra');
      final again = (await mem.read('k')).valueOrNull!;
      expect((again['cookies'] as List).first, {'value': 'a'});
      expect((again['cookies'] as List).length, 1);
    },
  );
}

final class _FakeCredentialService implements SecureCredentialService {
  _FakeCredentialService({this.fail = false});

  final bool fail;
  final Map<String, String> values = {};

  AppFailure get _failure =>
      AppFailure.storage(message: 'keychain refused', code: 'kc');

  @override
  Future<Result<String?, AppFailure>> read(String key) async => fail
      ? Err<String?, AppFailure>(_failure)
      : Ok<String?, AppFailure>(values[key]);

  @override
  Future<Result<void, AppFailure>> write(String key, String secret) async {
    if (fail) return Err<void, AppFailure>(_failure);
    values[key] = secret;
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> delete(String key) async {
    if (fail) return Err<void, AppFailure>(_failure);
    values.remove(key);
    return const Ok<void, AppFailure>(null);
  }
}
