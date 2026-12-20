/// Sensitive session material: cookies, DOM-storage partitions and credentials
/// (SES-V8-000).
///
/// These types hold secret values and NEVER project into a `ZfaStore` or UI
/// document. They live behind the secure persistence port and are only ever
/// serialized into the encrypted secure store (AC3) through their generated
/// strict Zorphy wire codecs.
library;

import 'package:zorphy_annotation/zorphy_annotation.dart';

part 'session_material.zorphy.dart';

/// One cookie in a session. [value] is sensitive.
@ZorphyValue()
abstract class $CookieRecord {
  String get name;
  String get value;
  String get domain;
  String get path;
  int? get expiresAt;
  bool get secure;
  bool get httpOnly;
}

/// One DOM-storage key/value. [value] is sensitive.
@ZorphyValue()
abstract class $StorageRecord {
  String get key;
  String get value;
}

/// A DOM-storage partition (localStorage / sessionStorage) for one origin.
@ZorphyValue()
abstract class $StoragePartition {
  String get area;
  String get origin;
  List<$StorageRecord> get entries;
}
