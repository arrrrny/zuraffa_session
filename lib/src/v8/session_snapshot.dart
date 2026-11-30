import 'session_material.dart';
import 'session_metadata.dart';

/// The full session: non-sensitive [metadata] plus the sensitive material
/// (cookies, storage partitions, credentials) that lives behind the secure
/// persistence port (SES-V8-000).
///
/// A [SessionSnapshot] is what the secure store round-trips. Only
/// [toMetadataDocument] / [toMetadataPatch] — never the raw fields — may be
/// projected into a `ZfaStore` or UI document (AC3).
class SessionSnapshot {
  final SessionMeta metadata;
  final List<CookieRecord> cookies;
  final List<StoragePartition> partitions;
  final Map<String, String> credentials;

  const SessionSnapshot({
    required this.metadata,
    required this.cookies,
    required this.partitions,
    required this.credentials,
  });

  /// The non-sensitive projection a `ZfaStore`/UI document may hold. Carries
  /// identity, origin, profile and expiry ONLY — no secret material (AC3).
  Map<String, dynamic> toMetadataDocument() => metadata.toJson();

  /// A non-sensitive patch (the metadata delta) a UI may apply. Carries no
  /// secret material (AC3).
  Map<String, dynamic> toMetadataPatch() => {
    'id': metadata.id,
    'origin': metadata.origin,
    'profileId': metadata.profileId,
    'updatedAt': metadata.updatedAt,
    if (metadata.expiresAt != null) 'expiresAt': metadata.expiresAt,
  };

  /// The full wire form, serialized ONLY into the encrypted secure store.
  Map<String, dynamic> toSecureJson() => {
    'metadata': metadata.toJson(),
    'cookies': cookies.map((c) => c.toJson()).toList(),
    'partitions': partitions.map((p) => p.toJson()).toList(),
    'credentials': credentials,
  };

  factory SessionSnapshot.fromSecureJson(Map<String, dynamic> json) =>
      SessionSnapshot(
        metadata: SessionMeta.fromJson(
          json['metadata'] as Map<String, dynamic>,
        ),
        cookies: (json['cookies'] as List)
            .map((c) => CookieRecord.fromJson(c as Map<String, dynamic>))
            .toList(),
        partitions: (json['partitions'] as List)
            .map((p) => StoragePartition.fromJson(p as Map<String, dynamic>))
            .toList(),
        credentials: (json['credentials'] as Map).map(
          (k, v) => MapEntry(k as String, v as String),
        ),
      );
}
