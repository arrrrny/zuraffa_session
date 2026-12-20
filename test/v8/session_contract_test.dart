import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

import '../support/session_test_x.dart';

/// AC1 — the SAME mock contract passes HTTP, browser-core and WebView adapter
/// consumers without any private implementation import.
///
/// Every adapter is constructed over the same [MockSessionBackend] and driven
/// through the public [SessionContract] surface only. The test imports nothing
/// but `package:zuraffa_session/zuraffa_session.dart` plus the kernel context,
/// so a private symbol cannot be referenced even by accident.
void main() {
  final adapters = <String, SessionContract Function(MockSessionBackend)>{
    'http': (backend) => HttpSessionAdapter(backend: backend),
    'browser-core': (backend) => BrowserCoreSessionAdapter(backend: backend),
    'webview': (backend) => WebViewSessionAdapter(backend: backend),
  };

  for (final entry in adapters.entries) {
    group('AC1 mock contract — ${entry.key} adapter', () {
      late MockSessionBackend backend;
      late SessionContract contract;

      setUp(() {
        backend = MockSessionBackend();
        contract = entry.value(backend);
      });

      test('save then restore round-trips the full snapshot', () async {
        final ctx = ZfaContext.root();
        final snapshot = _snapshot(id: 's-${entry.key}');
        final saved = await contract.persist(snapshot, ctx);
        expect(saved.isOk, isTrue, reason: '${saved.errorOrNull}');

        final restored = (await contract.restore(snapshot.metadata.id, ctx)).ok;
        expect(restored, isNotNull);
        expect(restored!.metadata.id, snapshot.metadata.id);
        expect(restored.cookies.single.value, snapshot.cookies.single.value);
        expect(
          restored.partitions.single.entries.single.value,
          snapshot.partitions.single.entries.single.value,
        );
      });

      test('sessions() lists non-sensitive metadata for the profile', () async {
        final ctx = ZfaContext.root();
        await contract.persist(_snapshot(id: 'a', profile: 'p1'), ctx);
        await contract.persist(_snapshot(id: 'b', profile: 'p1'), ctx);
        await contract.persist(_snapshot(id: 'c', profile: 'p2'), ctx);

        final p1 = (await contract.sessions(ctx, profile: 'p1')).ok;
        expect(p1.map((m) => m.id).toSet(), {'a', 'b'});
      });

      test('clear removes the session from the contract surface', () async {
        final ctx = ZfaContext.root();
        await contract.persist(_snapshot(id: 'gone'), ctx);
        await contract.clear('gone', ctx);
        expect((await contract.restore('gone', ctx)).ok, isNull);
      });

      test(
        'a cancelled context aborts the write (cooperative cancel)',
        () async {
          final token = CancellationToken();
          final ctx = ZfaContext.root(cancellation: token);
          token.cancel('test');
          final result = await contract.persist(_snapshot(id: 'x'), ctx);
          expect(result.errorOrNull, isA<CancelledFailure>());
          expect(
            (await contract.restore('x', ZfaContext.root())).valueOrNull,
            isNull,
          );
        },
      );
    });
  }
}

SessionSnapshot _snapshot({
  required String id,
  String profile = 'default',
  int expiresAt = 0,
}) => SessionSnapshot.fromTrusted(
  metadata: SessionMeta.fromTrusted(
    id: id,
    type: 'browser',
    origin: 'https://example.com',
    profileId: profile,
    createdAt: 1000,
    updatedAt: 2000,
    expiresAt: expiresAt == 0 ? null : expiresAt,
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
  partitions: [
    StoragePartition.fromTrusted(
      area: 'localStorage',
      origin: 'https://example.com',
      entries: [
        StorageRecord.fromTrusted(key: 'token', value: 'secret-storage-$id'),
      ],
    ),
  ],
  credentials: {'password': 'hunter2-$id'},
);
