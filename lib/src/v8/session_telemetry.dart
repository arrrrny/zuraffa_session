import 'dart:convert';

import 'package:zorphy_annotation/zorphy_annotation.dart';

import 'session_snapshot.dart';

part 'session_telemetry.zorphy.dart';

/// A secret-free telemetry projection of a session (SES-V8-000, AC3).
///
/// Carries only counts and non-sensitive metadata — never a cookie value,
/// storage value or credential — so it is safe to emit to logs/telemetry.
@ZorphyValue()
abstract class $SessionTelemetry {
  String get id;
  String get type;
  String get origin;
  String get profileId;
  int get cookieCount;
  int get partitionCount;
  int get credentialCount;
}

/// Builds the telemetry projection from [snapshot] without copying any secret.
SessionTelemetry telemetryOf(SessionSnapshot snapshot) =>
    SessionTelemetry.fromTrusted(
      id: snapshot.metadata.id,
      type: snapshot.metadata.type,
      origin: snapshot.metadata.origin,
      profileId: snapshot.metadata.profileId,
      cookieCount: snapshot.cookies.length,
      partitionCount: snapshot.partitions.length,
      credentialCount: snapshot.credentials.length,
    );

/// One-line log form of a [SessionTelemetry] over its generated wire codec.
extension SessionTelemetryLog on SessionTelemetry {
  /// The secret-free wire document as a single log line.
  String toLogLine() => jsonEncode(toWire());
}
