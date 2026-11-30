import 'dart:convert';

import 'session_snapshot.dart';

/// A secret-free telemetry projection of a session (SES-V8-000, AC3).
///
/// Carries only counts and non-sensitive metadata — never a cookie value,
/// storage value or credential — so it is safe to emit to logs/telemetry.
class SessionTelemetry {
  final String id;
  final String type;
  final String origin;
  final String profileId;
  final int cookieCount;
  final int partitionCount;
  final int credentialCount;

  const SessionTelemetry({
    required this.id,
    required this.type,
    required this.origin,
    required this.profileId,
    required this.cookieCount,
    required this.partitionCount,
    required this.credentialCount,
  });

  /// Builds a telemetry projection from [snapshot] without copying any secret.
  factory SessionTelemetry.from(SessionSnapshot snapshot) => SessionTelemetry(
    id: snapshot.metadata.id,
    type: snapshot.metadata.type,
    origin: snapshot.metadata.origin,
    profileId: snapshot.metadata.profileId,
    cookieCount: snapshot.cookies.length,
    partitionCount: snapshot.partitions.length,
    credentialCount: snapshot.credentials.length,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type,
    'origin': origin,
    'profileId': profileId,
    'cookieCount': cookieCount,
    'partitionCount': partitionCount,
    'credentialCount': credentialCount,
  };

  @override
  String toString() => jsonEncode(toJson());
}
