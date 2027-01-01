import 'dart:convert';

import 'package:zuraffa_core/runtime.dart';
import 'package:test/test.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

PortableSession sampleSession({String id = 's1', int cookieCount = 2}) =>
    PortableSession.fromTrusted(
      id: id,
      name: 'Sample',
      origin: 'https://example.com',
      createdAt: 1000,
      updatedAt: 2000,
      cookies: List.generate(
        cookieCount,
        (i) => CookieEntry.fromTrusted(
          name: 'c$i',
          value: 'v$i',
          domain: '.example.com',
          path: '/',
          expiresAt: null,
          secure: true,
          httpOnly: false,
        ),
      ),
      storage: [
        StorageEntry.fromTrusted(
          key: 'k',
          value: 'val',
          area: 'localStorage',
          origin: 'https://example.com',
        ),
      ],
    );

void main() {
  final codec = SessionArtifactCodec();

  group('U5 — PortableSessionArtifact round-trips', () {
    test('artifact_round_trip', () {
      final artifact = PortableSessionArtifact.fromTrusted(
        formatVersion: portableSessionArtifactVersion,
        exportedAt: 12345,
        checksum: 'abc',
        session: sampleSession(),
      );
      final json = artifact.toWire();
      final restored = PortableSessionArtifact.fromWire(json).getOrThrow();
      // Compare via toWire() because the generated PortableSession uses
      // identity-based list equality; toWire() maps deep-compare correctly.
      expect(restored.toWire(), equals(artifact.toWire()));
      expect(restored.session.toWire(), equals(artifact.session.toWire()));
    });
  });

  group('U1 — codec round-trip', () {
    test('codec_round_trip', () {
      final original = sampleSession();
      final artifact = codec.encodeSession(original);
      final decoded = codec.decode(codec.encode(artifact));
      expect(decoded.toWire(), equals(artifact.toWire()));
      expect(decoded.session.toWire(), equals(original.toWire()));
    });
  });

  group('U2 — checksum stability', () {
    test('checksum_stable', () {
      final s1 = sampleSession(id: 'a');
      final s2 = sampleSession(id: 'a');
      final s3 = sampleSession(id: 'a', cookieCount: 3);
      // Same content, different calls and different instances -> identical checksum.
      expect(codec.computeChecksum(s1), codec.computeChecksum(s1));
      expect(codec.computeChecksum(s1), codec.computeChecksum(s2));
      // Different content -> different checksum.
      expect(codec.computeChecksum(s1), isNot(codec.computeChecksum(s3)));
    });
  });

  group('U3 — tampered checksum rejected', () {
    test('checksum_mismatch', () {
      final artifact = codec.encodeSession(sampleSession());
      final tampered = PortableSessionArtifact.fromTrusted(
        formatVersion: artifact.formatVersion,
        exportedAt: artifact.exportedAt,
        checksum: artifact.checksum,
        session: artifact.session.copyWith(name: 'Changed'),
      );
      expect(
        () => codec.decode(codec.encode(tampered)),
        throwsA(isA<SessionChecksumException>()),
      );
    });
  });

  group('U3b — decodeResult maps every rejection to a typed Err', () {
    test('a tampered checksum is Err(session.malformed) at /checksum', () {
      final wire = jsonDecode(
        codec.encode(codec.encodeSession(sampleSession())),
      ) as Map<String, Object?>;
      wire['checksum'] = 'f' * 64;
      final r = codec.decodeResult(jsonEncode(wire));
      expect(r.errorOrNull?.code, SessionFailures.malformedCode);
      expect(
        (r.errorOrNull! as BoundaryViolationFailure).violations.single.path,
        '/checksum',
      );
    });

    test('an unsupported version is Err(session.unsupported)', () {
      final wire = jsonDecode(
        codec.encode(codec.encodeSession(sampleSession())),
      ) as Map<String, Object?>;
      wire['formatVersion'] = 999;
      final r = codec.decodeResult(jsonEncode(wire));
      expect(r.errorOrNull?.code, SessionFailures.unsupportedCode);
    });

    test('a non-object payload is Err(session.malformed) at /', () {
      final r = codec.decodeResult('[]');
      expect(r.errorOrNull?.code, SessionFailures.malformedCode);
      expect(
        (r.errorOrNull! as BoundaryViolationFailure).violations.single.path,
        '/',
      );
    });

    test('a valid wire decodes to the same artifact as decode', () {
      final artifact = codec.encodeSession(sampleSession());
      expect(
        codec.decodeResult(codec.encode(artifact)).valueOrNull?.toWire(),
        equals(artifact.toWire()),
      );
    });
  });

  group('U4 — unsupported version rejected', () {
    test('version_rejected', () {
      final artifact = codec.encodeSession(sampleSession());
      final bad = PortableSessionArtifact.fromTrusted(
        formatVersion: 999,
        exportedAt: artifact.exportedAt,
        checksum: artifact.checksum,
        session: artifact.session,
      );
      expect(
        () => codec.decode(codec.encode(bad)),
        throwsA(isA<SessionUnsupportedVersionException>()),
      );
    });
  });

  group('U6 — strict wire rejection', () {
    test('unknown_field_rejected', () {
      final artifact = codec.encodeSession(sampleSession());
      final wire = Map<String, Object?>.of(artifact.toWire())
        ..['unexpectedField'] = true;
      expect(
        () => codec.decode(jsonEncode(wire)),
        throwsA(isA<FormatException>()),
      );
    });

    test('wrong_typed_field_rejected', () {
      final artifact = codec.encodeSession(sampleSession());
      final wire = Map<String, Object?>.of(artifact.toWire())
        ..['checksum'] = 42;
      expect(
        () => codec.decode(jsonEncode(wire)),
        throwsA(isA<FormatException>()),
      );
    });

    test('non_object_json_rejected_as_format_exception', () {
      expect(() => codec.decode('[]'), throwsFormatException);
      expect(() => codec.decode('"x"'), throwsFormatException);
      expect(() => codec.decode('42'), throwsFormatException);
    });
  });
}
