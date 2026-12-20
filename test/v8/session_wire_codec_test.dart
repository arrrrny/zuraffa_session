import 'package:test/test.dart';
import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

SessionMeta meta() => SessionMeta.fromTrusted(
  id: 's1',
  type: 'browser',
  origin: 'https://example.com',
  profileId: 'default',
  createdAt: 1,
  updatedAt: 2,
  expiresAt: null,
);

void main() {
  group('v8 wire codecs are strict Zorphy archetypes', () {
    test('SessionMeta round-trips through its generated wire codec', () {
      final original = meta();
      final wire = original.toWire();
      expect(wire['id'], 's1');
      expect(wire['origin'], 'https://example.com');
      expect(SessionMeta.fromWire(wire).getOrThrow(), original);
    });

    test('storage material round-trips as nested archetypes', () {
      final record = StorageRecord.fromTrusted(key: 'auth', value: 'token');
      final partition = StoragePartition.fromTrusted(
        area: 'localStorage',
        origin: 'https://example.com',
        entries: [record],
      );
      final restored = StoragePartition.fromWire(partition.toWire())
          .getOrThrow();
      expect(restored.area, 'localStorage');
      expect(restored.entries.single, record);
    });

    test('SessionSnapshot round-trips secrets and credentials', () {
      final snapshot = SessionSnapshot.fromTrusted(
        metadata: meta(),
        cookies: [
          CookieRecord.fromTrusted(
            name: 'sid',
            value: 'secret',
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
            entries: [StorageRecord.fromTrusted(key: 'k', value: 'v')],
          ),
        ],
        credentials: const {'password': 'hunter2'},
      );
      final restored = SessionSnapshot.fromWire(snapshot.toWire()).getOrThrow();
      expect(restored.metadata, snapshot.metadata);
      expect(restored.cookies.single, snapshot.cookies.single);
      expect(
        restored.partitions.single.entries.single,
        snapshot.partitions.single.entries.single,
      );
      expect(restored.credentials, snapshot.credentials);
    });

    test('strict decoding rejects an unknown field', () {
      final wire = meta().toWire()..['legacyField'] = true;
      expect(
        () => SessionMeta.fromWire(
          wire,
          mode: ZorphyWireMode.strict,
        ).getOrThrow(),
        throwsStateError,
      );
    });

    test('telemetry projects counts over the generated codec', () {
      final telemetry = telemetryOf(
        SessionSnapshot.fromTrusted(
          metadata: meta(),
          cookies: [
            CookieRecord.fromTrusted(
              name: 'n',
              value: 'v',
              domain: '.example.com',
              path: '/',
              expiresAt: null,
              secure: false,
              httpOnly: false,
            ),
          ],
          partitions: const [],
          credentials: const {},
        ),
      );
      expect(telemetry.cookieCount, 1);
      expect(telemetry.credentialCount, 0);
      expect(
        SessionTelemetry.fromWire(telemetry.toWire()).getOrThrow(),
        telemetry,
      );
    });
  });
}
