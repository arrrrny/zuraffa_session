/// Typed, non-sensitive session metadata (SES-V8-000).
///
/// [SessionMeta] is the ONLY part of a session that may project into a
/// `ZfaStore` document or a UI screen document: it carries identity,
/// origin, profile and expiry bookkeeping, and never a cookie value, storage
/// value or credential (AC3). The sensitive material lives behind the secure
/// persistence port in [SessionSnapshot].
library;

/// Non-sensitive identity + lifecycle bookkeeping for one session.
class SessionMeta {
  /// Stable session id.
  final String id;

  /// Preset/type identifier (e.g. `browser`).
  final String type;

  /// The origin/site the session is bound to.
  final String origin;

  /// The isolation profile this session belongs to (AC2 profile isolation).
  final String profileId;

  /// Creation time (epoch ms).
  final int createdAt;

  /// Last mutation time (epoch ms).
  final int updatedAt;

  /// Optional expiry (epoch ms); `null` = no expiry.
  final int? expiresAt;

  const SessionMeta({
    required this.id,
    required this.type,
    required this.origin,
    required this.profileId,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
  });

  /// Whether the session is expired as of [at] (epoch ms).
  bool isExpired({int? at}) {
    final expiresAt = this.expiresAt;
    if (expiresAt == null) return false;
    final now = at ?? DateTime.now().millisecondsSinceEpoch;
    return now >= expiresAt;
  }

  /// Sentinel distinguishing an omitted [copyWith] argument from an explicit
  /// `null`, so a caller CAN reset [expiresAt] back to `null`.
  static const Object _unset = Object();

  SessionMeta copyWith({
    String? id,
    String? type,
    String? origin,
    String? profileId,
    int? createdAt,
    int? updatedAt,
    Object? expiresAt = _unset,
  }) => SessionMeta(
    id: id ?? this.id,
    type: type ?? this.type,
    origin: origin ?? this.origin,
    profileId: profileId ?? this.profileId,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    expiresAt: identical(expiresAt, _unset)
        ? this.expiresAt
        : expiresAt as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'origin': origin,
    'profileId': profileId,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    if (expiresAt != null) 'expiresAt': expiresAt,
  };

  factory SessionMeta.fromJson(Map<String, dynamic> json) => SessionMeta(
    id: json['id'] as String,
    type: json['type'] as String,
    origin: json['origin'] as String,
    profileId: (json['profileId'] as String?) ?? 'default',
    createdAt: (json['createdAt'] as num).toInt(),
    updatedAt: (json['updatedAt'] as num).toInt(),
    expiresAt: json['expiresAt'] == null
        ? null
        : (json['expiresAt'] as num).toInt(),
  );
}
