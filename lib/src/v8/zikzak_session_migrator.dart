import 'package:zuraffa_core/runtime.dart';

import 'session_failure.dart';
import 'session_material.dart';
import 'session_metadata.dart';
import 'session_snapshot.dart';

/// Versioned migration from zikzak_session-era fixtures into the v8
/// [SessionSnapshot] shape (SES-V8-000, AC4).
///
/// A zikzak_session-era fixture is a flat JSON object: a schema `version`, an
/// `id`, an `origin`, a flat `cookies` list and a `storage` map keyed by area
/// (`localStorage`/`sessionStorage`) whose value is a key→value map. The
/// migrator lifts that into the typed v8 snapshot: non-sensitive metadata is
/// stamped with profile `default` and no expiry, cookies become [CookieRecord]s
/// and each storage area becomes a [StoragePartition].
///
/// The outcome is typed: an unsupported `version` is an `Err` carrying
/// `session.unsupported`, a structurally invalid fixture an `Err` carrying
/// `session.malformed` — never a raw cast error.
class ZikzakSessionMigrator {
  /// Highest zikzak_session-era fixture version this migrator reads.
  static const int supportedVersion = 1;

  const ZikzakSessionMigrator();

  Result<SessionSnapshot, AppFailure> migrate(Map<String, Object?> fixture) {
    try {
      return Ok<SessionSnapshot, AppFailure>(_migrate(fixture));
    } on AppFailure catch (failure) {
      return Err<SessionSnapshot, AppFailure>(failure);
    }
  }

  SessionSnapshot _migrate(Map<String, Object?> fixture) {
    final version = fixture['version'];
    if (version is! int || version < 1 || version > supportedVersion) {
      throw SessionFailures.unsupported();
    }
    final id = fixture['id'];
    if (id is! String || id.isEmpty) {
      throw SessionFailures.malformed('/id');
    }
    final origin = fixture['origin'];
    if (origin is! String || origin.isEmpty) {
      throw SessionFailures.malformed('/origin');
    }

    final cookies = <CookieRecord>[];
    final rawCookies = fixture['cookies'];
    // A present-but-wrong-type key is structurally invalid, not absent — it
    // fails `malformed` per the class contract instead of yielding empty.
    if (rawCookies != null && rawCookies is! List) {
      throw SessionFailures.malformed('/cookies');
    }
    if (rawCookies is List) {
      for (final raw in rawCookies) {
        if (raw is! Map<String, Object?>) {
          throw SessionFailures.malformed('/cookies');
        }
        cookies.add(_cookie(raw));
      }
    }

    final partitions = <StoragePartition>[];
    final rawStorage = fixture['storage'];
    if (rawStorage != null && rawStorage is! Map) {
      throw SessionFailures.malformed('/storage');
    }
    if (rawStorage is Map) {
      rawStorage.forEach((area, value) {
        if (area is! String || value is! Map) {
          throw SessionFailures.malformed('/storage');
        }
        final entries = value.entries.map((e) {
          if (e.key is! String || e.value is! String) {
            throw SessionFailures.malformed('/storage');
          }
          return StorageRecord.fromTrusted(
            key: e.key as String,
            value: e.value as String,
          );
        }).toList();
        partitions.add(
          StoragePartition.fromTrusted(
            area: area,
            origin: origin,
            entries: entries,
          ),
        );
      });
    }

    return SessionSnapshot.fromTrusted(
      metadata: SessionMeta.fromTrusted(
        id: id,
        type: 'browser',
        origin: origin,
        profileId: 'default',
        createdAt: _now(),
        updatedAt: _now(),
        expiresAt: null,
      ),
      cookies: cookies,
      partitions: partitions,
      credentials: const {},
    );
  }

  CookieRecord _cookie(Map<String, Object?> raw) {
    final name = raw['name'];
    if (name is! String) {
      throw SessionFailures.malformed('/cookies/name');
    }
    final value = raw['value'];
    if (value is! String) {
      throw SessionFailures.malformed('/cookies/value');
    }
    final domain = raw['domain'];
    if (domain is! String) {
      throw SessionFailures.malformed('/cookies/domain');
    }
    // Validate every optional field's type explicitly: a present-but-wrong-type
    // value is structurally invalid (malformed), never a raw cast TypeError.
    final pathRaw = raw['path'];
    if (pathRaw != null && pathRaw is! String) {
      throw SessionFailures.malformed('/cookies/path');
    }
    final expiresRaw = raw['expiresAt'];
    if (expiresRaw != null && (expiresRaw is! num || !expiresRaw.isFinite)) {
      throw SessionFailures.malformed('/cookies/expiresAt');
    }
    final secureRaw = raw['secure'];
    if (secureRaw != null && secureRaw is! bool) {
      throw SessionFailures.malformed('/cookies/secure');
    }
    final httpOnlyRaw = raw['httpOnly'];
    if (httpOnlyRaw != null && httpOnlyRaw is! bool) {
      throw SessionFailures.malformed('/cookies/httpOnly');
    }
    return CookieRecord.fromTrusted(
      name: name,
      value: value,
      domain: domain,
      path: pathRaw is String ? pathRaw : '/',
      expiresAt: expiresRaw is num ? expiresRaw.toInt() : null,
      secure: secureRaw is bool ? secureRaw : false,
      httpOnly: httpOnlyRaw is bool ? httpOnlyRaw : false,
    );
  }

  int _now() => DateTime.now().millisecondsSinceEpoch;
}
