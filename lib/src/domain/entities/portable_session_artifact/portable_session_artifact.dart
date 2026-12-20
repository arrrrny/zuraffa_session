import 'package:zorphy_annotation/zorphy_annotation.dart';

import '../portable_session/portable_session.dart';

part 'portable_session_artifact.zorphy.dart';

/// Current schema version emitted by this package (spec FR-011).
///
/// A static member of a Zorphy archetype is not carried into its generated
/// class, so the version lives beside the type as a library constant.
const int portableSessionArtifactVersion = 1;

/// A self-contained, relocatable transport bundle produced by `export` and
/// consumed by `import` (spec FR-007 / FR-008 / FR-010 / FR-011).
///
/// Wraps exactly one [PortableSession]. The wire form is the generated strict
/// Zorphy codec ([PortableSessionArtifact.fromWire] /
/// [PortableSessionArtifact.toWire]) so the format stays stable and typed.
@ZorphyValue()
abstract class $PortableSessionArtifact {
  /// Schema version of the wrapped session. Unsupported versions are rejected
  /// on import.
  int get formatVersion;

  /// Epoch milliseconds when the artifact was exported.
  int get exportedAt;

  /// Integrity hash over the canonical [session] JSON (spec FR-010).
  String get checksum;

  /// The exactly one wrapped session.
  $PortableSession get session;
}
