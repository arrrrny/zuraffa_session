// dart format width=80
part of 'session_telemetry.dart';

// ignore_for_file: type=lint
final class SessionTelemetry
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const SessionTelemetry.fromTrusted({
    required this.id,
    required this.type,
    required this.origin,
    required this.profileId,
    required this.cookieCount,
    required this.partitionCount,
    required this.credentialCount,
  });

  final String id;

  final String type;

  final String origin;

  final String profileId;

  final int cookieCount;

  final int partitionCount;

  final int credentialCount;

  static const SessionTelemetryLenses lenses = SessionTelemetryLenses();

  static const ZorphyValueDescriptor<SessionTelemetry> descriptor =
      _SessionTelemetryDescriptor._();

  static const String idPointer = '/id';

  static const String typePointer = '/type';

  static const String originPointer = '/origin';

  static const String profileIdPointer = '/profileId';

  static const String cookieCountPointer = '/cookieCount';

  static const String partitionCountPointer = '/partitionCount';

  static const String credentialCountPointer = '/credentialCount';

  SessionTelemetryCopyWith get copyWith => _SessionTelemetryCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionTelemetry &&
        this.id == other.id &&
        this.type == other.type &&
        this.origin == other.origin &&
        this.profileId == other.profileId &&
        this.cookieCount == other.cookieCount &&
        this.partitionCount == other.partitionCount &&
        this.credentialCount == other.credentialCount;
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    origin,
    profileId,
    cookieCount,
    partitionCount,
    credentialCount,
  ]);

  @override
  String toString() =>
      'SessionTelemetry(id: ${id}, type: ${type}, origin: ${origin}, profileId: ${profileId}, cookieCount: ${cookieCount}, partitionCount: ${partitionCount}, credentialCount: ${credentialCount})';

  static ZorphyBoundaryResult<SessionTelemetry> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
    int depth = 0,
    int maxDepth = 64,
  }) {
    final violations = <FieldViolation>[];
    var rawMap = raw;
    final persistedVersion = rawMap['schemaVersion'] ?? 1;
    if (persistedVersion is! int) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion > 1) {
      violations.add(
        FieldViolation(
          path: '/schemaVersion',
          expected: 'int <= 1',
          actual: _boundaryDescribe(persistedVersion),
        ),
      );
    } else if (persistedVersion < 1) {
      rawMap = rawMap;
    }
    if (rawMap.containsKey('schemaVersion')) {
      rawMap = Map<String, Object?>.of(rawMap)..remove('schemaVersion');
    }
    if (depth > maxDepth) {
      return BoundaryErr<SessionTelemetry>(
        targetType: 'SessionTelemetry',
        violations: <FieldViolation>[
          FieldViolation(
            path: '',
            expected: 'depth <= $maxDepth',
            actual: 'depth $depth',
            code: 'max_depth_exceeded',
          ),
        ],
      );
    }
    if (mode == ZorphyWireMode.strict) {
      for (final key in rawMap.keys) {
        if (!<String>{
          'id',
          'type',
          'origin',
          'profileId',
          'cookieCount',
          'partitionCount',
          'credentialCount',
        }.contains(key)) {
          violations.add(
            FieldViolation(
              path: '/${ZorphyPatchWire.pointerToken(key)}',
              expected: 'a declared field',
              actual: 'unknown key',
              code: 'unknown_field',
            ),
          );
        }
      }
    }
    final Object? raw_id = rawMap['id'];
    final String? _id = _boundaryAs<String>(raw_id, idPointer, violations);
    final Object? raw_type = rawMap['type'];
    final String? _type = _boundaryAs<String>(
      raw_type,
      typePointer,
      violations,
    );
    final Object? raw_origin = rawMap['origin'];
    final String? _origin = _boundaryAs<String>(
      raw_origin,
      originPointer,
      violations,
    );
    final Object? raw_profileId = rawMap['profileId'];
    final String? _profileId = _boundaryAs<String>(
      raw_profileId,
      profileIdPointer,
      violations,
    );
    final Object? raw_cookieCount = rawMap['cookieCount'];
    final int? _cookieCount = _boundaryAs<int>(
      raw_cookieCount,
      cookieCountPointer,
      violations,
    );
    final Object? raw_partitionCount = rawMap['partitionCount'];
    final int? _partitionCount = _boundaryAs<int>(
      raw_partitionCount,
      partitionCountPointer,
      violations,
    );
    final Object? raw_credentialCount = rawMap['credentialCount'];
    final int? _credentialCount = _boundaryAs<int>(
      raw_credentialCount,
      credentialCountPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<SessionTelemetry>(
        targetType: 'SessionTelemetry',
        violations: violations,
      );
    }
    return BoundaryOk<SessionTelemetry>(
      SessionTelemetry.fromTrusted(
        id: _id!,
        type: _type!,
        origin: _origin!,
        profileId: _profileId!,
        cookieCount: _cookieCount!,
        partitionCount: _partitionCount!,
        credentialCount: _credentialCount!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding SessionTelemetry',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['type'] = this.type;
    map['origin'] = this.origin;
    map['profileId'] = this.profileId;
    map['cookieCount'] = this.cookieCount;
    map['partitionCount'] = this.partitionCount;
    map['credentialCount'] = this.credentialCount;
    return map;
  }

  static ZorphyBoundaryResult<SessionTelemetry> fromJson(
    Map<String, dynamic> json,
  ) {
    return SessionTelemetry.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [SessionTelemetry].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<SessionTelemetry, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      typePointer => ZorphyLens<SessionTelemetry, Object?>(
        path: typePointer,
        get: (root) => root.type,
        set: (root, value) => root.copyWith(type: value as String),
      ),
      originPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: originPointer,
        get: (root) => root.origin,
        set: (root, value) => root.copyWith(origin: value as String),
      ),
      profileIdPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: profileIdPointer,
        get: (root) => root.profileId,
        set: (root, value) => root.copyWith(profileId: value as String),
      ),
      cookieCountPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: cookieCountPointer,
        get: (root) => root.cookieCount,
        set: (root, value) => root.copyWith(cookieCount: value as int),
      ),
      partitionCountPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: partitionCountPointer,
        get: (root) => root.partitionCount,
        set: (root, value) => root.copyWith(partitionCount: value as int),
      ),
      credentialCountPointer => ZorphyLens<SessionTelemetry, Object?>(
        path: credentialCountPointer,
        get: (root) => root.credentialCount,
        set: (root, value) => root.copyWith(credentialCount: value as int),
      ),
      _ => null,
    };
  }
}

abstract interface class SessionTelemetryCopyWith {
  SessionTelemetry call({
    String? id,
    String? type,
    String? origin,
    String? profileId,
    int? cookieCount,
    int? partitionCount,
    int? credentialCount,
  });
}

final class _SessionTelemetryCopyWith implements SessionTelemetryCopyWith {
  const _SessionTelemetryCopyWith(this._value);

  final SessionTelemetry _value;

  @override
  SessionTelemetry call({
    Object? id,
    Object? type,
    Object? origin,
    Object? profileId,
    Object? cookieCount,
    Object? partitionCount,
    Object? credentialCount,
  }) {
    _value;
    return SessionTelemetry.fromTrusted(
      id: id == null ? _value.id : id as String,
      type: type == null ? _value.type : type as String,
      origin: origin == null ? _value.origin : origin as String,
      profileId: profileId == null ? _value.profileId : profileId as String,
      cookieCount: cookieCount == null
          ? _value.cookieCount
          : cookieCount as int,
      partitionCount: partitionCount == null
          ? _value.partitionCount
          : partitionCount as int,
      credentialCount: credentialCount == null
          ? _value.credentialCount
          : credentialCount as int,
    );
  }
}

class SessionTelemetryMockData {
  SessionTelemetryMockData._();

  static SessionTelemetry single({int seed = 0, int depth = 0}) {
    return SessionTelemetry.fromTrusted(
      id: 'id-${seed}',
      type: 'type-${seed}',
      origin: 'origin-${seed}',
      profileId: 'profileid-${seed}',
      cookieCount: seed % 97 + 35,
      partitionCount: seed % 97 + 797,
      credentialCount: seed % 97 + 672,
    );
  }

  static SessionTelemetry? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<SessionTelemetry> list({int count = 10}) {
    return List<SessionTelemetry>.generate(
      count,
      (index) => single(seed: index),
    );
  }
}

String _boundaryDescribe(Object? value) {
  if (value == null) {
    return 'null';
  }
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) {
    return value;
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: '$T',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [SessionTelemetry] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `SessionTelemetry.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class SessionTelemetryLenses {
  const SessionTelemetryLenses();

  ZorphyLens<SessionTelemetry, String> get id =>
      const ZorphyLens<SessionTelemetry, String>(
        path: SessionTelemetry.idPointer,
        get: _getId,
        set: _setId,
      );

  static String _getId(SessionTelemetry root) => root.id;

  static SessionTelemetry _setId(SessionTelemetry root, String value) =>
      root.copyWith(id: value);

  ZorphyLens<SessionTelemetry, String> get type =>
      const ZorphyLens<SessionTelemetry, String>(
        path: SessionTelemetry.typePointer,
        get: _getType,
        set: _setType,
      );

  static String _getType(SessionTelemetry root) => root.type;

  static SessionTelemetry _setType(SessionTelemetry root, String value) =>
      root.copyWith(type: value);

  ZorphyLens<SessionTelemetry, String> get origin =>
      const ZorphyLens<SessionTelemetry, String>(
        path: SessionTelemetry.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static String _getOrigin(SessionTelemetry root) => root.origin;

  static SessionTelemetry _setOrigin(SessionTelemetry root, String value) =>
      root.copyWith(origin: value);

  ZorphyLens<SessionTelemetry, String> get profileId =>
      const ZorphyLens<SessionTelemetry, String>(
        path: SessionTelemetry.profileIdPointer,
        get: _getProfileId,
        set: _setProfileId,
      );

  static String _getProfileId(SessionTelemetry root) => root.profileId;

  static SessionTelemetry _setProfileId(SessionTelemetry root, String value) =>
      root.copyWith(profileId: value);

  ZorphyLens<SessionTelemetry, int> get cookieCount =>
      const ZorphyLens<SessionTelemetry, int>(
        path: SessionTelemetry.cookieCountPointer,
        get: _getCookieCount,
        set: _setCookieCount,
      );

  static int _getCookieCount(SessionTelemetry root) => root.cookieCount;

  static SessionTelemetry _setCookieCount(SessionTelemetry root, int value) =>
      root.copyWith(cookieCount: value);

  ZorphyLens<SessionTelemetry, int> get partitionCount =>
      const ZorphyLens<SessionTelemetry, int>(
        path: SessionTelemetry.partitionCountPointer,
        get: _getPartitionCount,
        set: _setPartitionCount,
      );

  static int _getPartitionCount(SessionTelemetry root) => root.partitionCount;

  static SessionTelemetry _setPartitionCount(
    SessionTelemetry root,
    int value,
  ) => root.copyWith(partitionCount: value);

  ZorphyLens<SessionTelemetry, int> get credentialCount =>
      const ZorphyLens<SessionTelemetry, int>(
        path: SessionTelemetry.credentialCountPointer,
        get: _getCredentialCount,
        set: _setCredentialCount,
      );

  static int _getCredentialCount(SessionTelemetry root) => root.credentialCount;

  static SessionTelemetry _setCredentialCount(
    SessionTelemetry root,
    int value,
  ) => root.copyWith(credentialCount: value);
}

/// Typed field descriptors over [SessionTelemetry] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `SessionTelemetryFields.all`.
abstract final class SessionTelemetryFields {
  static const ZorphyField<SessionTelemetry, String> id =
      ZorphyField<SessionTelemetry, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: SessionTelemetry.idPointer,
        get: _getId,
        set: _setId,
      );

  static const ZorphyField<SessionTelemetry, String> type =
      ZorphyField<SessionTelemetry, String>(
        name: 'type',
        jsonKey: 'type',
        pointer: SessionTelemetry.typePointer,
        get: _getType,
        set: _setType,
      );

  static const ZorphyField<SessionTelemetry, String> origin =
      ZorphyField<SessionTelemetry, String>(
        name: 'origin',
        jsonKey: 'origin',
        pointer: SessionTelemetry.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static const ZorphyField<SessionTelemetry, String> profileId =
      ZorphyField<SessionTelemetry, String>(
        name: 'profileId',
        jsonKey: 'profileId',
        pointer: SessionTelemetry.profileIdPointer,
        get: _getProfileId,
        set: _setProfileId,
      );

  static const ZorphyField<SessionTelemetry, int> cookieCount =
      ZorphyField<SessionTelemetry, int>(
        name: 'cookieCount',
        jsonKey: 'cookieCount',
        pointer: SessionTelemetry.cookieCountPointer,
        get: _getCookieCount,
        set: _setCookieCount,
      );

  static const ZorphyField<SessionTelemetry, int> partitionCount =
      ZorphyField<SessionTelemetry, int>(
        name: 'partitionCount',
        jsonKey: 'partitionCount',
        pointer: SessionTelemetry.partitionCountPointer,
        get: _getPartitionCount,
        set: _setPartitionCount,
      );

  static const ZorphyField<SessionTelemetry, int> credentialCount =
      ZorphyField<SessionTelemetry, int>(
        name: 'credentialCount',
        jsonKey: 'credentialCount',
        pointer: SessionTelemetry.credentialCountPointer,
        get: _getCredentialCount,
        set: _setCredentialCount,
      );

  static final List<ZorphyField<SessionTelemetry, Object?>> all =
      List.unmodifiable([
        id.asObject,
        type.asObject,
        origin.asObject,
        profileId.asObject,
        cookieCount.asObject,
        partitionCount.asObject,
        credentialCount.asObject,
      ]);

  static String _getId(SessionTelemetry root) => root.id;

  static SessionTelemetry _setId(SessionTelemetry root, String value) =>
      root.copyWith(id: value);

  static String _getType(SessionTelemetry root) => root.type;

  static SessionTelemetry _setType(SessionTelemetry root, String value) =>
      root.copyWith(type: value);

  static String _getOrigin(SessionTelemetry root) => root.origin;

  static SessionTelemetry _setOrigin(SessionTelemetry root, String value) =>
      root.copyWith(origin: value);

  static String _getProfileId(SessionTelemetry root) => root.profileId;

  static SessionTelemetry _setProfileId(SessionTelemetry root, String value) =>
      root.copyWith(profileId: value);

  static int _getCookieCount(SessionTelemetry root) => root.cookieCount;

  static SessionTelemetry _setCookieCount(SessionTelemetry root, int value) =>
      root.copyWith(cookieCount: value);

  static int _getPartitionCount(SessionTelemetry root) => root.partitionCount;

  static SessionTelemetry _setPartitionCount(
    SessionTelemetry root,
    int value,
  ) => root.copyWith(partitionCount: value);

  static int _getCredentialCount(SessionTelemetry root) => root.credentialCount;

  static SessionTelemetry _setCredentialCount(
    SessionTelemetry root,
    int value,
  ) => root.copyWith(credentialCount: value);
}

/// The reflection-free value descriptor for [SessionTelemetry] (arrrrny/zorphy#1167).
final class _SessionTelemetryDescriptor
    implements ZorphyValueDescriptor<SessionTelemetry> {
  const _SessionTelemetryDescriptor._();

  String get typeName {
    return 'SessionTelemetry';
  }

  List<Field<SessionTelemetry, Object?>> get fields {
    return [
      Field<SessionTelemetry, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      Field<SessionTelemetry, Object?>(
        'type',
        (entity) => entity.type,
        (entity, value) => entity.copyWith(type: value as String),
      ),
      Field<SessionTelemetry, Object?>(
        'origin',
        (entity) => entity.origin,
        (entity, value) => entity.copyWith(origin: value as String),
      ),
      Field<SessionTelemetry, Object?>(
        'profileId',
        (entity) => entity.profileId,
        (entity, value) => entity.copyWith(profileId: value as String),
      ),
      Field<SessionTelemetry, Object?>(
        'cookieCount',
        (entity) => entity.cookieCount,
        (entity, value) => entity.copyWith(cookieCount: value as int),
      ),
      Field<SessionTelemetry, Object?>(
        'partitionCount',
        (entity) => entity.partitionCount,
        (entity, value) => entity.copyWith(partitionCount: value as int),
      ),
      Field<SessionTelemetry, Object?>(
        'credentialCount',
        (entity) => entity.credentialCount,
        (entity, value) => entity.copyWith(credentialCount: value as int),
      ),
    ];
  }

  Map<String, Object?> toWire(SessionTelemetry entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<SessionTelemetry> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return SessionTelemetry.fromWire(raw, mode: mode);
  }

  Field<SessionTelemetry, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
