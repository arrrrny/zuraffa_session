/// Sensitive session material: cookies, DOM-storage partitions and credentials
/// (SES-V8-000).
///
/// These types hold secret values and NEVER project into a `ZfaStore` or UI
/// document. They live behind the secure persistence port and are only ever
/// serialized into the encrypted secure store (AC3).
library;

/// One cookie in a session. [value] is sensitive.
class CookieRecord {
  final String name;
  final String value;
  final String domain;
  final String path;
  final int? expiresAt;
  final bool secure;
  final bool httpOnly;

  const CookieRecord({
    required this.name,
    required this.value,
    required this.domain,
    required this.path,
    this.expiresAt,
    required this.secure,
    required this.httpOnly,
  });

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'domain': domain,
    'path': path,
    if (expiresAt != null) 'expiresAt': expiresAt,
    'secure': secure,
    'httpOnly': httpOnly,
  };

  factory CookieRecord.fromJson(Map<String, dynamic> json) => CookieRecord(
    name: json['name'] as String,
    value: json['value'] as String,
    domain: json['domain'] as String,
    path: (json['path'] as String?) ?? '/',
    expiresAt: json['expiresAt'] == null
        ? null
        : (json['expiresAt'] as num).toInt(),
    secure: (json['secure'] as bool?) ?? false,
    httpOnly: (json['httpOnly'] as bool?) ?? false,
  );
}

/// One DOM-storage key/value. [value] is sensitive.
class StorageRecord {
  final String key;
  final String value;

  const StorageRecord({required this.key, required this.value});

  Map<String, dynamic> toJson() => {'key': key, 'value': value};

  factory StorageRecord.fromJson(Map<String, dynamic> json) =>
      StorageRecord(key: json['key'] as String, value: json['value'] as String);
}

/// A DOM-storage partition (localStorage / sessionStorage) for one origin.
class StoragePartition {
  final String area;
  final String origin;
  final List<StorageRecord> entries;

  const StoragePartition({
    required this.area,
    required this.origin,
    required this.entries,
  });

  Map<String, dynamic> toJson() => {
    'area': area,
    'origin': origin,
    'entries': entries.map((e) => e.toJson()).toList(),
  };

  factory StoragePartition.fromJson(Map<String, dynamic> json) =>
      StoragePartition(
        area: json['area'] as String,
        origin: json['origin'] as String,
        entries: (json['entries'] as List)
            .map((e) => StorageRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
