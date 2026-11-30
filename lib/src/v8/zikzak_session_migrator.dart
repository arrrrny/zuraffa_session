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
/// An unsupported `version` throws a typed [SessionFailure] (`unsupported`);
/// a structurally invalid fixture throws `malformed` — never a raw cast error.
class ZikzakSessionMigrator {
  /// Highest zikzak_session-era fixture version this migrator reads.
  static const int supportedVersion = 1;

  const ZikzakSessionMigrator();

  SessionSnapshot migrate(Map<String, dynamic> fixture) {
    final version = fixture['version'];
    if (version is! int || version > supportedVersion) {
      throw SessionFailure.unsupported('version ${version ?? 'missing'}');
    }
    final id = fixture['id'];
    final origin = fixture['origin'];
    if (id is! String || id.isEmpty || origin is! String || origin.isEmpty) {
      throw SessionFailure.malformed('missing id or origin');
    }

    final cookies = <CookieRecord>[];
    final rawCookies = fixture['cookies'];
    // A present-but-wrong-type key is structurally invalid, not absent — it
    // throws `malformed` per the class contract instead of yielding empty.
    if (rawCookies != null && rawCookies is! List) {
      throw SessionFailure.malformed('cookies is not a list');
    }
    if (rawCookies is List) {
      for (final raw in rawCookies) {
        if (raw is! Map<String, dynamic>) {
          throw SessionFailure.malformed('cookie is not an object');
        }
        cookies.add(_cookie(raw));
      }
    }

    final partitions = <StoragePartition>[];
    final rawStorage = fixture['storage'];
    if (rawStorage != null && rawStorage is! Map) {
      throw SessionFailure.malformed('storage is not a map');
    }
    if (rawStorage is Map) {
      rawStorage.forEach((area, value) {
        if (area is! String || value is! Map) {
          throw SessionFailure.malformed('storage area is malformed');
        }
        final entries = value.entries
            .map((e) => StorageRecord(key: '${e.key}', value: '${e.value}'))
            .toList();
        partitions.add(
          StoragePartition(area: area, origin: origin, entries: entries),
        );
      });
    }

    return SessionSnapshot(
      metadata: SessionMeta(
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

  CookieRecord _cookie(Map<String, dynamic> raw) {
    final name = raw['name'];
    final value = raw['value'];
    final domain = raw['domain'];
    if (name is! String || value is! String || domain is! String) {
      throw SessionFailure.malformed('cookie missing name/value/domain');
    }
    return CookieRecord(
      name: name,
      value: value,
      domain: domain,
      path: (raw['path'] as String?) ?? '/',
      expiresAt: raw['expiresAt'] == null
          ? null
          : (raw['expiresAt'] as num).toInt(),
      secure: (raw['secure'] as bool?) ?? false,
      httpOnly: (raw['httpOnly'] as bool?) ?? false,
    );
  }

  int _now() => DateTime.now().millisecondsSinceEpoch;
}
