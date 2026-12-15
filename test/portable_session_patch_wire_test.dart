import 'dart:convert';

import 'package:test/test.dart';
import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

/// Pins the nested `cookies` / `storage` decode of `PortableSessionPatch`.
///
/// The generated patch codec used to cast nested wire elements straight to the
/// entry type, which only worked while the list still held live instances: a
/// patch that crossed a JSON hop decoded to a violation every time. These
/// tests keep the decode honest across a regeneration.
void main() {
  CookieEntry cookie(String name) => CookieEntry.fromTrusted(
    name: name,
    value: 'value-$name',
    domain: 'https://example.com',
    path: '/',
    expiresAt: 1700000000,
    secure: true,
    httpOnly: false,
  );

  StorageEntry storage(String key) => StorageEntry.fromTrusted(
    key: key,
    value: 'value-$key',
    area: 'localStorage',
    origin: 'https://example.com',
  );

  PortableSession session({
    required List<CookieEntry> cookies,
    required List<StorageEntry> storage,
  }) => PortableSession.fromTrusted(
    id: 'session-1',
    name: 'session one',
    origin: 'https://example.com',
    createdAt: 1000,
    updatedAt: 2000,
    cookies: cookies,
    storage: storage,
  );

  Map<String, Object?> jsonHop(Map<String, Object?> wire) =>
      jsonDecode(jsonEncode(wire)) as Map<String, Object?>;

  test('patch cookies/storage survive a JSON hop and apply', () {
    final before = session(cookies: [cookie('old')], storage: [storage('old')]);
    final after = session(
      cookies: [cookie('a'), cookie('b')],
      storage: [storage('a'), storage('b')],
    );

    final patch = PortableSessionPatch.diff(before, after);
    final decoded = PortableSessionPatch.fromWire(jsonHop(patch.toEnvelope()));

    expect(decoded, isA<BoundaryOk<PortableSessionPatch>>());
    expect(decoded.getOrThrow().apply(before), equals(after));
  });

  test('bare toWire map decodes without an envelope', () {
    final before = session(cookies: [cookie('old')], storage: [storage('old')]);
    final after = session(cookies: [cookie('new')], storage: [storage('new')]);

    final patch = PortableSessionPatch.diff(before, after);
    final decoded = PortableSessionPatch.fromWire(jsonHop(patch.toWire()));

    expect(decoded.getOrThrow().apply(before), equals(after));
  });

  test('malformed cookie element reports its nested path, never throws', () {
    final bad = <String, Object?>{
      'entityType': 'PortableSession',
      'patchKind': 'PortableSession',
      'ops': <String, Object?>{
        'cookies': <Object?>[
          cookie('ok').toWire(),
          <String, Object?>{'name': 42, 'value': 'v'},
        ],
      },
    };

    late ZorphyBoundaryResult<PortableSessionPatch> result;
    expect(() => result = PortableSessionPatch.fromWire(bad), returnsNormally);
    expect(result, isA<BoundaryErr<PortableSessionPatch>>());
    final error = result as BoundaryErr<PortableSessionPatch>;
    expect(
      error.violations.map((violation) => violation.path),
      anyElement(contains('/cookies/1')),
    );
  });

  test('malformed storage element reports its nested path, never throws', () {
    final bad = <String, Object?>{
      'entityType': 'PortableSession',
      'patchKind': 'PortableSession',
      'ops': <String, Object?>{
        'storage': <Object?>[
          storage('ok').toWire(),
          <String, Object?>{'key': 7, 'value': 'v'},
        ],
      },
    };

    late ZorphyBoundaryResult<PortableSessionPatch> result;
    expect(() => result = PortableSessionPatch.fromWire(bad), returnsNormally);
    expect(result, isA<BoundaryErr<PortableSessionPatch>>());
    final error = result as BoundaryErr<PortableSessionPatch>;
    expect(
      error.violations.map((violation) => violation.path),
      anyElement(contains('/storage/1')),
    );
  });
}
