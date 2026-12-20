/// Typed, non-sensitive session metadata (SES-V8-000).
///
/// [SessionMeta] is the ONLY part of a session that may project into a
/// `ZfaStore` document or a UI screen document: it carries identity,
/// origin, profile and expiry bookkeeping, and never a cookie value, storage
/// value or credential (AC3). The sensitive material lives behind the secure
/// persistence port in [SessionSnapshot].
library;

import 'package:zorphy_annotation/zorphy_annotation.dart';

part 'session_metadata.zorphy.dart';

/// Non-sensitive identity + lifecycle bookkeeping for one session.
///
/// A persisted wire type: it crosses every boundary through the generated
/// strict Zorphy codecs ([SessionMeta.fromWire] / [SessionMeta.toWire]),
/// never through hand-written JSON.
@ZorphyValue()
abstract class $SessionMeta {
  /// Stable session id.
  String get id;

  /// Preset/type identifier (e.g. `browser`).
  String get type;

  /// The origin/site the session is bound to.
  String get origin;

  /// The isolation profile this session belongs to (AC2 profile isolation).
  String get profileId;

  /// Creation time (epoch ms).
  int get createdAt;

  /// Last mutation time (epoch ms).
  int get updatedAt;

  /// Optional expiry (epoch ms); `null` = no expiry.
  int? get expiresAt;
}

/// Expiry helper on the generated [SessionMeta] archetype.
extension SessionMetaExpiry on SessionMeta {
  /// Whether the session is expired as of [at] (epoch ms).
  bool isExpired({int? at}) {
    final expiresAt = this.expiresAt;
    if (expiresAt == null) return false;
    final now = at ?? DateTime.now().millisecondsSinceEpoch;
    return now >= expiresAt;
  }
}
