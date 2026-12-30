// dart format width=80
part of 'session_metadata.dart';

// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

final class SessionMeta implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const SessionMeta.fromTrusted({
    required this.id,
    required this.type,
    required this.origin,
    required this.profileId,
    required this.createdAt,
    required this.updatedAt,
    this.expiresAt,
  });

  final String id;

  final String type;

  final String origin;

  final String profileId;

  final int createdAt;

  final int updatedAt;

  final int? expiresAt;

  static const SessionMetaLenses lenses = SessionMetaLenses();

  static const ZorphyValueDescriptor<SessionMeta> descriptor =
      _SessionMetaDescriptor._();

  static const String idPointer = '/id';

  static const String typePointer = '/type';

  static const String originPointer = '/origin';

  static const String profileIdPointer = '/profileId';

  static const String createdAtPointer = '/createdAt';

  static const String updatedAtPointer = '/updatedAt';

  static const String expiresAtPointer = '/expiresAt';

  SessionMetaCopyWith get copyWith => _SessionMetaCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionMeta &&
        this.id == other.id &&
        this.type == other.type &&
        this.origin == other.origin &&
        this.profileId == other.profileId &&
        this.createdAt == other.createdAt &&
        this.updatedAt == other.updatedAt &&
        this.expiresAt == other.expiresAt;
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    type,
    origin,
    profileId,
    createdAt,
    updatedAt,
    expiresAt,
  ]);

  @override
  String toString() =>
      'SessionMeta(id: ${id}, type: ${type}, origin: ${origin}, profileId: ${profileId}, createdAt: ${createdAt}, updatedAt: ${updatedAt}, expiresAt: ${expiresAt})';

  static ZorphyBoundaryResult<SessionMeta> fromWire(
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
      return BoundaryErr<SessionMeta>(
        targetType: 'SessionMeta',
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
          'createdAt',
          'updatedAt',
          'expiresAt',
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
    final Object? raw_createdAt = rawMap['createdAt'];
    final int? _createdAt = _boundaryAs<int>(
      raw_createdAt,
      createdAtPointer,
      violations,
    );
    final Object? raw_updatedAt = rawMap['updatedAt'];
    final int? _updatedAt = _boundaryAs<int>(
      raw_updatedAt,
      updatedAtPointer,
      violations,
    );
    final Object? raw_expiresAt = rawMap['expiresAt'];
    int? _expiresAt;
    if (raw_expiresAt != null) {
      _expiresAt = _boundaryAs<int>(
        raw_expiresAt,
        expiresAtPointer,
        violations,
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<SessionMeta>(
        targetType: 'SessionMeta',
        violations: violations,
      );
    }
    return BoundaryOk<SessionMeta>(
      SessionMeta.fromTrusted(
        id: _id!,
        type: _type!,
        origin: _origin!,
        profileId: _profileId!,
        createdAt: _createdAt!,
        updatedAt: _updatedAt!,
        expiresAt: _expiresAt,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding SessionMeta',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['type'] = this.type;
    map['origin'] = this.origin;
    map['profileId'] = this.profileId;
    map['createdAt'] = this.createdAt;
    map['updatedAt'] = this.updatedAt;
    final _expiresAt = this.expiresAt;
    if (_expiresAt != null) {
      map['expiresAt'] = _expiresAt;
    }
    return map;
  }

  static ZorphyBoundaryResult<SessionMeta> fromJson(Map<String, dynamic> json) {
    return SessionMeta.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [SessionMeta].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<SessionMeta, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<SessionMeta, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      typePointer => ZorphyLens<SessionMeta, Object?>(
        path: typePointer,
        get: (root) => root.type,
        set: (root, value) => root.copyWith(type: value as String),
      ),
      originPointer => ZorphyLens<SessionMeta, Object?>(
        path: originPointer,
        get: (root) => root.origin,
        set: (root, value) => root.copyWith(origin: value as String),
      ),
      profileIdPointer => ZorphyLens<SessionMeta, Object?>(
        path: profileIdPointer,
        get: (root) => root.profileId,
        set: (root, value) => root.copyWith(profileId: value as String),
      ),
      createdAtPointer => ZorphyLens<SessionMeta, Object?>(
        path: createdAtPointer,
        get: (root) => root.createdAt,
        set: (root, value) => root.copyWith(createdAt: value as int),
      ),
      updatedAtPointer => ZorphyLens<SessionMeta, Object?>(
        path: updatedAtPointer,
        get: (root) => root.updatedAt,
        set: (root, value) => root.copyWith(updatedAt: value as int),
      ),
      expiresAtPointer => ZorphyLens<SessionMeta, Object?>(
        path: expiresAtPointer,
        get: (root) => root.expiresAt,
        set: (root, value) => root.copyWith(expiresAt: value as int?),
      ),
      _ => null,
    };
  }
}

abstract interface class SessionMetaCopyWith {
  SessionMeta call({
    String? id,
    String? type,
    String? origin,
    String? profileId,
    int? createdAt,
    int? updatedAt,
    Object? expiresAt = _sentinel,
  });
}

final class _SessionMetaCopyWith implements SessionMetaCopyWith {
  const _SessionMetaCopyWith(this._value);

  final SessionMeta _value;

  @override
  SessionMeta call({
    Object? id,
    Object? type,
    Object? origin,
    Object? profileId,
    Object? createdAt,
    Object? updatedAt,
    Object? expiresAt = _sentinel,
  }) {
    _value;
    return SessionMeta.fromTrusted(
      id: id == null ? _value.id : id as String,
      type: type == null ? _value.type : type as String,
      origin: origin == null ? _value.origin : origin as String,
      profileId: profileId == null ? _value.profileId : profileId as String,
      createdAt: createdAt == null ? _value.createdAt : createdAt as int,
      updatedAt: updatedAt == null ? _value.updatedAt : updatedAt as int,
      expiresAt: _zorphyCopyWithIdentical(expiresAt, _sentinel)
          ? _value.expiresAt
          : expiresAt as int?,
    );
  }
}

class SessionMetaMockData {
  SessionMetaMockData._();

  static SessionMeta single({int seed = 0, int depth = 0}) {
    return SessionMeta.fromTrusted(
      id: 'id-${seed}',
      type: 'type-${seed}',
      origin: 'origin-${seed}',
      profileId: 'profileid-${seed}',
      createdAt: seed % 97 + 299,
      updatedAt: seed % 97 + 334,
      expiresAt: seed % 97 + 919,
    );
  }

  static SessionMeta? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<SessionMeta> list({int count = 10}) {
    return List<SessionMeta>.generate(count, (index) => single(seed: index));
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

/// Typed lenses over [SessionMeta] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `SessionMeta.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class SessionMetaLenses {
  const SessionMetaLenses();

  ZorphyLens<SessionMeta, String> get id =>
      const ZorphyLens<SessionMeta, String>(
        path: SessionMeta.idPointer,
        get: _getId,
        set: _setId,
      );

  static String _getId(SessionMeta root) => root.id;

  static SessionMeta _setId(SessionMeta root, String value) =>
      root.copyWith(id: value);

  ZorphyLens<SessionMeta, String> get type =>
      const ZorphyLens<SessionMeta, String>(
        path: SessionMeta.typePointer,
        get: _getType,
        set: _setType,
      );

  static String _getType(SessionMeta root) => root.type;

  static SessionMeta _setType(SessionMeta root, String value) =>
      root.copyWith(type: value);

  ZorphyLens<SessionMeta, String> get origin =>
      const ZorphyLens<SessionMeta, String>(
        path: SessionMeta.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static String _getOrigin(SessionMeta root) => root.origin;

  static SessionMeta _setOrigin(SessionMeta root, String value) =>
      root.copyWith(origin: value);

  ZorphyLens<SessionMeta, String> get profileId =>
      const ZorphyLens<SessionMeta, String>(
        path: SessionMeta.profileIdPointer,
        get: _getProfileId,
        set: _setProfileId,
      );

  static String _getProfileId(SessionMeta root) => root.profileId;

  static SessionMeta _setProfileId(SessionMeta root, String value) =>
      root.copyWith(profileId: value);

  ZorphyLens<SessionMeta, int> get createdAt =>
      const ZorphyLens<SessionMeta, int>(
        path: SessionMeta.createdAtPointer,
        get: _getCreatedAt,
        set: _setCreatedAt,
      );

  static int _getCreatedAt(SessionMeta root) => root.createdAt;

  static SessionMeta _setCreatedAt(SessionMeta root, int value) =>
      root.copyWith(createdAt: value);

  ZorphyLens<SessionMeta, int> get updatedAt =>
      const ZorphyLens<SessionMeta, int>(
        path: SessionMeta.updatedAtPointer,
        get: _getUpdatedAt,
        set: _setUpdatedAt,
      );

  static int _getUpdatedAt(SessionMeta root) => root.updatedAt;

  static SessionMeta _setUpdatedAt(SessionMeta root, int value) =>
      root.copyWith(updatedAt: value);

  ZorphyLens<SessionMeta, int?> get expiresAt =>
      const ZorphyLens<SessionMeta, int?>(
        path: SessionMeta.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static int? _getExpiresAt(SessionMeta root) => root.expiresAt;

  static SessionMeta _setExpiresAt(SessionMeta root, int? value) =>
      root.copyWith(expiresAt: value);
}

/// Typed field descriptors over [SessionMeta] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `SessionMetaFields.all`.
abstract final class SessionMetaFields {
  static const ZorphyField<SessionMeta, String> id =
      ZorphyField<SessionMeta, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: SessionMeta.idPointer,
        get: _getId,
        set: _setId,
      );

  static const ZorphyField<SessionMeta, String> type =
      ZorphyField<SessionMeta, String>(
        name: 'type',
        jsonKey: 'type',
        pointer: SessionMeta.typePointer,
        get: _getType,
        set: _setType,
      );

  static const ZorphyField<SessionMeta, String> origin =
      ZorphyField<SessionMeta, String>(
        name: 'origin',
        jsonKey: 'origin',
        pointer: SessionMeta.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static const ZorphyField<SessionMeta, String> profileId =
      ZorphyField<SessionMeta, String>(
        name: 'profileId',
        jsonKey: 'profileId',
        pointer: SessionMeta.profileIdPointer,
        get: _getProfileId,
        set: _setProfileId,
      );

  static const ZorphyField<SessionMeta, int> createdAt =
      ZorphyField<SessionMeta, int>(
        name: 'createdAt',
        jsonKey: 'createdAt',
        pointer: SessionMeta.createdAtPointer,
        get: _getCreatedAt,
        set: _setCreatedAt,
      );

  static const ZorphyField<SessionMeta, int> updatedAt =
      ZorphyField<SessionMeta, int>(
        name: 'updatedAt',
        jsonKey: 'updatedAt',
        pointer: SessionMeta.updatedAtPointer,
        get: _getUpdatedAt,
        set: _setUpdatedAt,
      );

  static const ZorphyField<SessionMeta, int?> expiresAt =
      ZorphyField<SessionMeta, int?>(
        name: 'expiresAt',
        jsonKey: 'expiresAt',
        pointer: SessionMeta.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static final List<ZorphyField<SessionMeta, Object?>> all = List.unmodifiable([
    id.asObject,
    type.asObject,
    origin.asObject,
    profileId.asObject,
    createdAt.asObject,
    updatedAt.asObject,
    expiresAt.asObject,
  ]);

  static String _getId(SessionMeta root) => root.id;

  static SessionMeta _setId(SessionMeta root, String value) =>
      root.copyWith(id: value);

  static String _getType(SessionMeta root) => root.type;

  static SessionMeta _setType(SessionMeta root, String value) =>
      root.copyWith(type: value);

  static String _getOrigin(SessionMeta root) => root.origin;

  static SessionMeta _setOrigin(SessionMeta root, String value) =>
      root.copyWith(origin: value);

  static String _getProfileId(SessionMeta root) => root.profileId;

  static SessionMeta _setProfileId(SessionMeta root, String value) =>
      root.copyWith(profileId: value);

  static int _getCreatedAt(SessionMeta root) => root.createdAt;

  static SessionMeta _setCreatedAt(SessionMeta root, int value) =>
      root.copyWith(createdAt: value);

  static int _getUpdatedAt(SessionMeta root) => root.updatedAt;

  static SessionMeta _setUpdatedAt(SessionMeta root, int value) =>
      root.copyWith(updatedAt: value);

  static int? _getExpiresAt(SessionMeta root) => root.expiresAt;

  static SessionMeta _setExpiresAt(SessionMeta root, int? value) =>
      root.copyWith(expiresAt: value);
}

/// The reflection-free value descriptor for [SessionMeta] (arrrrny/zorphy#1167).
final class _SessionMetaDescriptor
    implements ZorphyValueDescriptor<SessionMeta> {
  const _SessionMetaDescriptor._();

  String get typeName {
    return 'SessionMeta';
  }

  List<Field<SessionMeta, Object?>> get fields {
    return [
      Field<SessionMeta, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      Field<SessionMeta, Object?>(
        'type',
        (entity) => entity.type,
        (entity, value) => entity.copyWith(type: value as String),
      ),
      Field<SessionMeta, Object?>(
        'origin',
        (entity) => entity.origin,
        (entity, value) => entity.copyWith(origin: value as String),
      ),
      Field<SessionMeta, Object?>(
        'profileId',
        (entity) => entity.profileId,
        (entity, value) => entity.copyWith(profileId: value as String),
      ),
      Field<SessionMeta, Object?>(
        'createdAt',
        (entity) => entity.createdAt,
        (entity, value) => entity.copyWith(createdAt: value as int),
      ),
      Field<SessionMeta, Object?>(
        'updatedAt',
        (entity) => entity.updatedAt,
        (entity, value) => entity.copyWith(updatedAt: value as int),
      ),
      Field<SessionMeta, Object?>(
        'expiresAt',
        (entity) => entity.expiresAt,
        (entity, value) => entity.copyWith(expiresAt: value as int?),
      ),
    ];
  }

  Map<String, Object?> toWire(SessionMeta entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<SessionMeta> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return SessionMeta.fromWire(raw, mode: mode);
  }

  Field<SessionMeta, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
