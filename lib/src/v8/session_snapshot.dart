import 'package:zorphy_annotation/zorphy_annotation.dart';

import 'session_material.dart';
import 'session_metadata.dart';

part 'session_snapshot.zorphy.dart';

/// The full session: non-sensitive [metadata] plus the sensitive material
/// (cookies, storage partitions, credentials) that lives behind the secure
/// persistence port (SES-V8-000).
///
/// A [SessionSnapshot] is what the secure store round-trips through its
/// generated strict Zorphy wire codecs. Only [toMetadataDocument] /
/// [toMetadataPatch] — never the raw fields — may be projected into a
/// `ZfaStore` or UI document (AC3).
@ZorphyValue()
abstract class $SessionSnapshot {
  $SessionMeta get metadata;
  List<$CookieRecord> get cookies;
  List<$StoragePartition> get partitions;
  Map<String, String> get credentials;
}

/// Non-sensitive projections of a [SessionSnapshot] (AC3).
extension SessionSnapshotProjection on SessionSnapshot {
  /// The non-sensitive projection a `ZfaStore`/UI document may hold. Carries
  /// identity, origin, profile and expiry ONLY — no secret material (AC3).
  Map<String, Object?> toMetadataDocument() => metadata.toWire();

  /// A non-sensitive patch (the metadata delta) a UI may apply. Carries no
  /// secret material (AC3).
  Map<String, Object?> toMetadataPatch() => <String, Object?>{
    'id': metadata.id,
    'origin': metadata.origin,
    'profileId': metadata.profileId,
    'updatedAt': metadata.updatedAt,
    if (metadata.expiresAt != null) 'expiresAt': metadata.expiresAt,
  };
}
