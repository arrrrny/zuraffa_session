// dart format width=80
part of 'cookie_entry.dart';

// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

final class CookieEntry implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const CookieEntry.fromTrusted({
    required this.name,
    required this.value,
    required this.domain,
    required this.path,
    this.expiresAt,
    required this.secure,
    required this.httpOnly,
  });

  final String name;

  final String value;

  final String domain;

  final String path;

  final int? expiresAt;

  final bool secure;

  final bool httpOnly;

  static const CookieEntryLenses lenses = CookieEntryLenses();

  static const ZorphyValueDescriptor<CookieEntry> descriptor =
      _CookieEntryDescriptor._();

  static const String namePointer = '/name';

  static const String valuePointer = '/value';

  static const String domainPointer = '/domain';

  static const String pathPointer = '/path';

  static const String expiresAtPointer = '/expiresAt';

  static const String securePointer = '/secure';

  static const String httpOnlyPointer = '/httpOnly';

  CookieEntryCopyWith get copyWith => _CookieEntryCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CookieEntry &&
        this.name == other.name &&
        this.value == other.value &&
        this.domain == other.domain &&
        this.path == other.path &&
        this.expiresAt == other.expiresAt &&
        this.secure == other.secure &&
        this.httpOnly == other.httpOnly;
  }

  @override
  int get hashCode =>
      Object.hashAll([name, value, domain, path, expiresAt, secure, httpOnly]);

  @override
  String toString() =>
      'CookieEntry(name: ${name}, value: ${value}, domain: ${domain}, path: ${path}, expiresAt: ${expiresAt}, secure: ${secure}, httpOnly: ${httpOnly})';

  static ZorphyBoundaryResult<CookieEntry> fromWire(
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
      return BoundaryErr<CookieEntry>(
        targetType: 'CookieEntry',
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
          'name',
          'value',
          'domain',
          'path',
          'expiresAt',
          'secure',
          'httpOnly',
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
    final Object? raw_name = rawMap['name'];
    final String? _name = _boundaryAs<String>(
      raw_name,
      namePointer,
      violations,
    );
    final Object? raw_value = rawMap['value'];
    final String? _value = _boundaryAs<String>(
      raw_value,
      valuePointer,
      violations,
    );
    final Object? raw_domain = rawMap['domain'];
    final String? _domain = _boundaryAs<String>(
      raw_domain,
      domainPointer,
      violations,
    );
    final Object? raw_path = rawMap['path'];
    final String? _path = _boundaryAs<String>(
      raw_path,
      pathPointer,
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
    final Object? raw_secure = rawMap['secure'];
    final bool? _secure = _boundaryAs<bool>(
      raw_secure,
      securePointer,
      violations,
    );
    final Object? raw_httpOnly = rawMap['httpOnly'];
    final bool? _httpOnly = _boundaryAs<bool>(
      raw_httpOnly,
      httpOnlyPointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<CookieEntry>(
        targetType: 'CookieEntry',
        violations: violations,
      );
    }
    return BoundaryOk<CookieEntry>(
      CookieEntry.fromTrusted(
        name: _name!,
        value: _value!,
        domain: _domain!,
        path: _path!,
        expiresAt: _expiresAt,
        secure: _secure!,
        httpOnly: _httpOnly!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding CookieEntry',
      );
    }
    final map = <String, Object?>{};
    map['name'] = this.name;
    map['value'] = this.value;
    map['domain'] = this.domain;
    map['path'] = this.path;
    final _expiresAt = this.expiresAt;
    if (_expiresAt != null) {
      map['expiresAt'] = _expiresAt;
    }
    map['secure'] = this.secure;
    map['httpOnly'] = this.httpOnly;
    return map;
  }

  static ZorphyBoundaryResult<CookieEntry> fromJson(Map<String, dynamic> json) {
    return CookieEntry.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [CookieEntry].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<CookieEntry, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      namePointer => ZorphyLens<CookieEntry, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      valuePointer => ZorphyLens<CookieEntry, Object?>(
        path: valuePointer,
        get: (root) => root.value,
        set: (root, value) => root.copyWith(value: value as String),
      ),
      domainPointer => ZorphyLens<CookieEntry, Object?>(
        path: domainPointer,
        get: (root) => root.domain,
        set: (root, value) => root.copyWith(domain: value as String),
      ),
      pathPointer => ZorphyLens<CookieEntry, Object?>(
        path: pathPointer,
        get: (root) => root.path,
        set: (root, value) => root.copyWith(path: value as String),
      ),
      expiresAtPointer => ZorphyLens<CookieEntry, Object?>(
        path: expiresAtPointer,
        get: (root) => root.expiresAt,
        set: (root, value) => root.copyWith(expiresAt: value as int?),
      ),
      securePointer => ZorphyLens<CookieEntry, Object?>(
        path: securePointer,
        get: (root) => root.secure,
        set: (root, value) => root.copyWith(secure: value as bool),
      ),
      httpOnlyPointer => ZorphyLens<CookieEntry, Object?>(
        path: httpOnlyPointer,
        get: (root) => root.httpOnly,
        set: (root, value) => root.copyWith(httpOnly: value as bool),
      ),
      _ => null,
    };
  }
}

abstract interface class CookieEntryCopyWith {
  CookieEntry call({
    String? name,
    String? value,
    String? domain,
    String? path,
    Object? expiresAt = _sentinel,
    bool? secure,
    bool? httpOnly,
  });
}

final class _CookieEntryCopyWith implements CookieEntryCopyWith {
  const _CookieEntryCopyWith(this._value);

  final CookieEntry _value;

  @override
  CookieEntry call({
    Object? name,
    Object? value,
    Object? domain,
    Object? path,
    Object? expiresAt = _sentinel,
    Object? secure,
    Object? httpOnly,
  }) {
    _value;
    return CookieEntry.fromTrusted(
      name: name == null ? _value.name : name as String,
      value: value == null ? _value.value : value as String,
      domain: domain == null ? _value.domain : domain as String,
      path: path == null ? _value.path : path as String,
      expiresAt: _zorphyCopyWithIdentical(expiresAt, _sentinel)
          ? _value.expiresAt
          : expiresAt as int?,
      secure: secure == null ? _value.secure : secure as bool,
      httpOnly: httpOnly == null ? _value.httpOnly : httpOnly as bool,
    );
  }
}

class CookieEntryMockData {
  CookieEntryMockData._();

  static CookieEntry single({int seed = 0, int depth = 0}) {
    return CookieEntry.fromTrusted(
      name: 'name-${seed}',
      value: 'value-${seed}',
      domain: 'domain-${seed}',
      path: 'path-${seed}',
      expiresAt: seed % 97 + 919,
      secure: (seed + 367) % 2 == 0,
      httpOnly: seed.isEven,
    );
  }

  static CookieEntry? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<CookieEntry> list({int count = 10}) {
    return List<CookieEntry>.generate(count, (index) => single(seed: index));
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

/// Typed lenses over [CookieEntry] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `CookieEntry.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class CookieEntryLenses {
  const CookieEntryLenses();

  ZorphyLens<CookieEntry, String> get name =>
      const ZorphyLens<CookieEntry, String>(
        path: CookieEntry.namePointer,
        get: _getName,
        set: _setName,
      );

  static String _getName(CookieEntry root) => root.name;

  static CookieEntry _setName(CookieEntry root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<CookieEntry, String> get value =>
      const ZorphyLens<CookieEntry, String>(
        path: CookieEntry.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static String _getValue(CookieEntry root) => root.value;

  static CookieEntry _setValue(CookieEntry root, String value) =>
      root.copyWith(value: value);

  ZorphyLens<CookieEntry, String> get domain =>
      const ZorphyLens<CookieEntry, String>(
        path: CookieEntry.domainPointer,
        get: _getDomain,
        set: _setDomain,
      );

  static String _getDomain(CookieEntry root) => root.domain;

  static CookieEntry _setDomain(CookieEntry root, String value) =>
      root.copyWith(domain: value);

  ZorphyLens<CookieEntry, String> get path =>
      const ZorphyLens<CookieEntry, String>(
        path: CookieEntry.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static String _getPath(CookieEntry root) => root.path;

  static CookieEntry _setPath(CookieEntry root, String value) =>
      root.copyWith(path: value);

  ZorphyLens<CookieEntry, int?> get expiresAt =>
      const ZorphyLens<CookieEntry, int?>(
        path: CookieEntry.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static int? _getExpiresAt(CookieEntry root) => root.expiresAt;

  static CookieEntry _setExpiresAt(CookieEntry root, int? value) =>
      root.copyWith(expiresAt: value);

  ZorphyLens<CookieEntry, bool> get secure =>
      const ZorphyLens<CookieEntry, bool>(
        path: CookieEntry.securePointer,
        get: _getSecure,
        set: _setSecure,
      );

  static bool _getSecure(CookieEntry root) => root.secure;

  static CookieEntry _setSecure(CookieEntry root, bool value) =>
      root.copyWith(secure: value);

  ZorphyLens<CookieEntry, bool> get httpOnly =>
      const ZorphyLens<CookieEntry, bool>(
        path: CookieEntry.httpOnlyPointer,
        get: _getHttpOnly,
        set: _setHttpOnly,
      );

  static bool _getHttpOnly(CookieEntry root) => root.httpOnly;

  static CookieEntry _setHttpOnly(CookieEntry root, bool value) =>
      root.copyWith(httpOnly: value);
}

/// Typed field descriptors over [CookieEntry] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `CookieEntryFields.all`.
abstract final class CookieEntryFields {
  static const ZorphyField<CookieEntry, String> name =
      ZorphyField<CookieEntry, String>(
        name: 'name',
        jsonKey: 'name',
        pointer: CookieEntry.namePointer,
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<CookieEntry, String> value =
      ZorphyField<CookieEntry, String>(
        name: 'value',
        jsonKey: 'value',
        pointer: CookieEntry.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static const ZorphyField<CookieEntry, String> domain =
      ZorphyField<CookieEntry, String>(
        name: 'domain',
        jsonKey: 'domain',
        pointer: CookieEntry.domainPointer,
        get: _getDomain,
        set: _setDomain,
      );

  static const ZorphyField<CookieEntry, String> path =
      ZorphyField<CookieEntry, String>(
        name: 'path',
        jsonKey: 'path',
        pointer: CookieEntry.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static const ZorphyField<CookieEntry, int?> expiresAt =
      ZorphyField<CookieEntry, int?>(
        name: 'expiresAt',
        jsonKey: 'expiresAt',
        pointer: CookieEntry.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static const ZorphyField<CookieEntry, bool> secure =
      ZorphyField<CookieEntry, bool>(
        name: 'secure',
        jsonKey: 'secure',
        pointer: CookieEntry.securePointer,
        get: _getSecure,
        set: _setSecure,
      );

  static const ZorphyField<CookieEntry, bool> httpOnly =
      ZorphyField<CookieEntry, bool>(
        name: 'httpOnly',
        jsonKey: 'httpOnly',
        pointer: CookieEntry.httpOnlyPointer,
        get: _getHttpOnly,
        set: _setHttpOnly,
      );

  static final List<ZorphyField<CookieEntry, Object?>> all = List.unmodifiable([
    name.asObject,
    value.asObject,
    domain.asObject,
    path.asObject,
    expiresAt.asObject,
    secure.asObject,
    httpOnly.asObject,
  ]);

  static String _getName(CookieEntry root) => root.name;

  static CookieEntry _setName(CookieEntry root, String value) =>
      root.copyWith(name: value);

  static String _getValue(CookieEntry root) => root.value;

  static CookieEntry _setValue(CookieEntry root, String value) =>
      root.copyWith(value: value);

  static String _getDomain(CookieEntry root) => root.domain;

  static CookieEntry _setDomain(CookieEntry root, String value) =>
      root.copyWith(domain: value);

  static String _getPath(CookieEntry root) => root.path;

  static CookieEntry _setPath(CookieEntry root, String value) =>
      root.copyWith(path: value);

  static int? _getExpiresAt(CookieEntry root) => root.expiresAt;

  static CookieEntry _setExpiresAt(CookieEntry root, int? value) =>
      root.copyWith(expiresAt: value);

  static bool _getSecure(CookieEntry root) => root.secure;

  static CookieEntry _setSecure(CookieEntry root, bool value) =>
      root.copyWith(secure: value);

  static bool _getHttpOnly(CookieEntry root) => root.httpOnly;

  static CookieEntry _setHttpOnly(CookieEntry root, bool value) =>
      root.copyWith(httpOnly: value);
}

/// The reflection-free value descriptor for [CookieEntry] (arrrrny/zorphy#1167).
final class _CookieEntryDescriptor
    implements ZorphyValueDescriptor<CookieEntry> {
  const _CookieEntryDescriptor._();

  String get typeName {
    return 'CookieEntry';
  }

  List<Field<CookieEntry, Object?>> get fields {
    return [
      Field<CookieEntry, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      Field<CookieEntry, Object?>(
        'value',
        (entity) => entity.value,
        (entity, value) => entity.copyWith(value: value as String),
      ),
      Field<CookieEntry, Object?>(
        'domain',
        (entity) => entity.domain,
        (entity, value) => entity.copyWith(domain: value as String),
      ),
      Field<CookieEntry, Object?>(
        'path',
        (entity) => entity.path,
        (entity, value) => entity.copyWith(path: value as String),
      ),
      Field<CookieEntry, Object?>(
        'expiresAt',
        (entity) => entity.expiresAt,
        (entity, value) => entity.copyWith(expiresAt: value as int?),
      ),
      Field<CookieEntry, Object?>(
        'secure',
        (entity) => entity.secure,
        (entity, value) => entity.copyWith(secure: value as bool),
      ),
      Field<CookieEntry, Object?>(
        'httpOnly',
        (entity) => entity.httpOnly,
        (entity, value) => entity.copyWith(httpOnly: value as bool),
      ),
    ];
  }

  Map<String, Object?> toWire(CookieEntry entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<CookieEntry> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return CookieEntry.fromWire(raw, mode: mode);
  }

  Field<CookieEntry, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
