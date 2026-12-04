part of 'cookie_entry.dart';

// ignore_for_file: UNNECESSARY_CAST
// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

final class CookieEntry implements ZorphyValueBase {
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
    final String? _name = _boundaryAs<String>(raw_name, '/name', violations);
    final Object? raw_value = rawMap['value'];
    final String? _value = _boundaryAs<String>(raw_value, '/value', violations);
    final Object? raw_domain = rawMap['domain'];
    final String? _domain = _boundaryAs<String>(
      raw_domain,
      '/domain',
      violations,
    );
    final Object? raw_path = rawMap['path'];
    final String? _path = _boundaryAs<String>(raw_path, '/path', violations);
    final Object? raw_expiresAt = rawMap['expiresAt'];
    int? _expiresAt;
    if (raw_expiresAt != null) {
      _expiresAt = _boundaryAs<int>(raw_expiresAt, '/expiresAt', violations);
    }
    final Object? raw_secure = rawMap['secure'];
    final bool? _secure = _boundaryAs<bool>(raw_secure, '/secure', violations);
    final Object? raw_httpOnly = rawMap['httpOnly'];
    final bool? _httpOnly = _boundaryAs<bool>(
      raw_httpOnly,
      '/httpOnly',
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
        'max_depth_exceeded: depth $depth > maxDepth 64 while encoding CookieEntry',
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
      '/name' => ZorphyLens<CookieEntry, Object?>(
        path: '/name',
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      '/value' => ZorphyLens<CookieEntry, Object?>(
        path: '/value',
        get: (root) => root.value,
        set: (root, value) => root.copyWith(value: value as String),
      ),
      '/domain' => ZorphyLens<CookieEntry, Object?>(
        path: '/domain',
        get: (root) => root.domain,
        set: (root, value) => root.copyWith(domain: value as String),
      ),
      '/path' => ZorphyLens<CookieEntry, Object?>(
        path: '/path',
        get: (root) => root.path,
        set: (root, value) => root.copyWith(path: value as String),
      ),
      '/expiresAt' => ZorphyLens<CookieEntry, Object?>(
        path: '/expiresAt',
        get: (root) => root.expiresAt,
        set: (root, value) => root.copyWith(expiresAt: value as int?),
      ),
      '/secure' => ZorphyLens<CookieEntry, Object?>(
        path: '/secure',
        get: (root) => root.secure,
        set: (root, value) => root.copyWith(secure: value as bool),
      ),
      '/httpOnly' => ZorphyLens<CookieEntry, Object?>(
        path: '/httpOnly',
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
    int? expiresAt,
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

  static CookieEntry single({int seed = 0}) {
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

  static List<CookieEntry> list({int count = 10}) {
    return List<CookieEntry>.generate(count, (index) => single(seed: index));
  }
}


String _boundaryDescribe(Object? value) {
  if (value == null) return 'null';
  final text = value.toString();
  final clipped = text.length > 60 ? '${text.substring(0, 60)}…' : text;
  return '${value.runtimeType} ("$clipped")';
}

T? _boundaryAs<T>(Object? value, String path, List<FieldViolation> violations) {
  if (value is T) return value;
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
        path: '/name',
        get: _getName,
        set: _setName,
      );

  static String _getName(CookieEntry root) => root.name;

  static CookieEntry _setName(CookieEntry root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<CookieEntry, String> get value =>
      const ZorphyLens<CookieEntry, String>(
        path: '/value',
        get: _getValue,
        set: _setValue,
      );

  static String _getValue(CookieEntry root) => root.value;

  static CookieEntry _setValue(CookieEntry root, String value) =>
      root.copyWith(value: value);

  ZorphyLens<CookieEntry, String> get domain =>
      const ZorphyLens<CookieEntry, String>(
        path: '/domain',
        get: _getDomain,
        set: _setDomain,
      );

  static String _getDomain(CookieEntry root) => root.domain;

  static CookieEntry _setDomain(CookieEntry root, String value) =>
      root.copyWith(domain: value);

  ZorphyLens<CookieEntry, String> get path =>
      const ZorphyLens<CookieEntry, String>(
        path: '/path',
        get: _getPath,
        set: _setPath,
      );

  static String _getPath(CookieEntry root) => root.path;

  static CookieEntry _setPath(CookieEntry root, String value) =>
      root.copyWith(path: value);

  ZorphyLens<CookieEntry, int?> get expiresAt =>
      const ZorphyLens<CookieEntry, int?>(
        path: '/expiresAt',
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static int? _getExpiresAt(CookieEntry root) => root.expiresAt;

  static CookieEntry _setExpiresAt(CookieEntry root, int? value) =>
      root.copyWith(expiresAt: value);

  ZorphyLens<CookieEntry, bool> get secure =>
      const ZorphyLens<CookieEntry, bool>(
        path: '/secure',
        get: _getSecure,
        set: _setSecure,
      );

  static bool _getSecure(CookieEntry root) => root.secure;

  static CookieEntry _setSecure(CookieEntry root, bool value) =>
      root.copyWith(secure: value);

  ZorphyLens<CookieEntry, bool> get httpOnly =>
      const ZorphyLens<CookieEntry, bool>(
        path: '/httpOnly',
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
        pointer: '/name',
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<CookieEntry, String> value =
      ZorphyField<CookieEntry, String>(
        name: 'value',
        jsonKey: 'value',
        pointer: '/value',
        get: _getValue,
        set: _setValue,
      );

  static const ZorphyField<CookieEntry, String> domain =
      ZorphyField<CookieEntry, String>(
        name: 'domain',
        jsonKey: 'domain',
        pointer: '/domain',
        get: _getDomain,
        set: _setDomain,
      );

  static const ZorphyField<CookieEntry, String> path =
      ZorphyField<CookieEntry, String>(
        name: 'path',
        jsonKey: 'path',
        pointer: '/path',
        get: _getPath,
        set: _setPath,
      );

  static const ZorphyField<CookieEntry, int?> expiresAt =
      ZorphyField<CookieEntry, int?>(
        name: 'expiresAt',
        jsonKey: 'expiresAt',
        pointer: '/expiresAt',
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static const ZorphyField<CookieEntry, bool> secure =
      ZorphyField<CookieEntry, bool>(
        name: 'secure',
        jsonKey: 'secure',
        pointer: '/secure',
        get: _getSecure,
        set: _setSecure,
      );

  static const ZorphyField<CookieEntry, bool> httpOnly =
      ZorphyField<CookieEntry, bool>(
        name: 'httpOnly',
        jsonKey: 'httpOnly',
        pointer: '/httpOnly',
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
