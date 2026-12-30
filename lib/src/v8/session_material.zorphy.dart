// dart format width=80
part of 'session_material.dart';

// ignore_for_file: type=lint
final class _ZorphyCopyWithSentinel {
  const _ZorphyCopyWithSentinel();
}

const Object _sentinel = _ZorphyCopyWithSentinel();
bool _zorphyCopyWithIdentical(Object? a, Object? b) {
  return identical(a, b);
}

final class CookieRecord
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const CookieRecord.fromTrusted({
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

  static const CookieRecordLenses lenses = CookieRecordLenses();

  static const ZorphyValueDescriptor<CookieRecord> descriptor =
      _CookieRecordDescriptor._();

  static const String namePointer = '/name';

  static const String valuePointer = '/value';

  static const String domainPointer = '/domain';

  static const String pathPointer = '/path';

  static const String expiresAtPointer = '/expiresAt';

  static const String securePointer = '/secure';

  static const String httpOnlyPointer = '/httpOnly';

  CookieRecordCopyWith get copyWith => _CookieRecordCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CookieRecord &&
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
      'CookieRecord(name: ${name}, value: ${value}, domain: ${domain}, path: ${path}, expiresAt: ${expiresAt}, secure: ${secure}, httpOnly: ${httpOnly})';

  static ZorphyBoundaryResult<CookieRecord> fromWire(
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
      return BoundaryErr<CookieRecord>(
        targetType: 'CookieRecord',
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
      return BoundaryErr<CookieRecord>(
        targetType: 'CookieRecord',
        violations: violations,
      );
    }
    return BoundaryOk<CookieRecord>(
      CookieRecord.fromTrusted(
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
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding CookieRecord',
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

  static ZorphyBoundaryResult<CookieRecord> fromJson(
    Map<String, dynamic> json,
  ) {
    return CookieRecord.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [CookieRecord].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<CookieRecord, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      namePointer => ZorphyLens<CookieRecord, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      valuePointer => ZorphyLens<CookieRecord, Object?>(
        path: valuePointer,
        get: (root) => root.value,
        set: (root, value) => root.copyWith(value: value as String),
      ),
      domainPointer => ZorphyLens<CookieRecord, Object?>(
        path: domainPointer,
        get: (root) => root.domain,
        set: (root, value) => root.copyWith(domain: value as String),
      ),
      pathPointer => ZorphyLens<CookieRecord, Object?>(
        path: pathPointer,
        get: (root) => root.path,
        set: (root, value) => root.copyWith(path: value as String),
      ),
      expiresAtPointer => ZorphyLens<CookieRecord, Object?>(
        path: expiresAtPointer,
        get: (root) => root.expiresAt,
        set: (root, value) => root.copyWith(expiresAt: value as int?),
      ),
      securePointer => ZorphyLens<CookieRecord, Object?>(
        path: securePointer,
        get: (root) => root.secure,
        set: (root, value) => root.copyWith(secure: value as bool),
      ),
      httpOnlyPointer => ZorphyLens<CookieRecord, Object?>(
        path: httpOnlyPointer,
        get: (root) => root.httpOnly,
        set: (root, value) => root.copyWith(httpOnly: value as bool),
      ),
      _ => null,
    };
  }
}

abstract interface class CookieRecordCopyWith {
  CookieRecord call({
    String? name,
    String? value,
    String? domain,
    String? path,
    Object? expiresAt = _sentinel,
    bool? secure,
    bool? httpOnly,
  });
}

final class _CookieRecordCopyWith implements CookieRecordCopyWith {
  const _CookieRecordCopyWith(this._value);

  final CookieRecord _value;

  @override
  CookieRecord call({
    Object? name,
    Object? value,
    Object? domain,
    Object? path,
    Object? expiresAt = _sentinel,
    Object? secure,
    Object? httpOnly,
  }) {
    _value;
    return CookieRecord.fromTrusted(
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

class CookieRecordMockData {
  CookieRecordMockData._();

  static CookieRecord single({int seed = 0, int depth = 0}) {
    return CookieRecord.fromTrusted(
      name: 'name-${seed}',
      value: 'value-${seed}',
      domain: 'domain-${seed}',
      path: 'path-${seed}',
      expiresAt: seed % 97 + 919,
      secure: (seed + 367) % 2 == 0,
      httpOnly: seed.isEven,
    );
  }

  static CookieRecord? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<CookieRecord> list({int count = 10}) {
    return List<CookieRecord>.generate(count, (index) => single(seed: index));
  }
}

final class StorageRecord
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const StorageRecord.fromTrusted({required this.key, required this.value});

  final String key;

  final String value;

  static const StorageRecordLenses lenses = StorageRecordLenses();

  static const ZorphyValueDescriptor<StorageRecord> descriptor =
      _StorageRecordDescriptor._();

  static const String keyPointer = '/key';

  static const String valuePointer = '/value';

  StorageRecordCopyWith get copyWith => _StorageRecordCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StorageRecord &&
        this.key == other.key &&
        this.value == other.value;
  }

  @override
  int get hashCode => Object.hashAll([key, value]);

  @override
  String toString() => 'StorageRecord(key: ${key}, value: ${value})';

  static ZorphyBoundaryResult<StorageRecord> fromWire(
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
      return BoundaryErr<StorageRecord>(
        targetType: 'StorageRecord',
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
        if (!<String>{'key', 'value'}.contains(key)) {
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
    final Object? raw_key = rawMap['key'];
    final String? _key = _boundaryAs<String>(raw_key, keyPointer, violations);
    final Object? raw_value = rawMap['value'];
    final String? _value = _boundaryAs<String>(
      raw_value,
      valuePointer,
      violations,
    );
    if (violations.isNotEmpty) {
      return BoundaryErr<StorageRecord>(
        targetType: 'StorageRecord',
        violations: violations,
      );
    }
    return BoundaryOk<StorageRecord>(
      StorageRecord.fromTrusted(key: _key!, value: _value!),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding StorageRecord',
      );
    }
    final map = <String, Object?>{};
    map['key'] = this.key;
    map['value'] = this.value;
    return map;
  }

  static ZorphyBoundaryResult<StorageRecord> fromJson(
    Map<String, dynamic> json,
  ) {
    return StorageRecord.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [StorageRecord].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<StorageRecord, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      keyPointer => ZorphyLens<StorageRecord, Object?>(
        path: keyPointer,
        get: (root) => root.key,
        set: (root, value) => root.copyWith(key: value as String),
      ),
      valuePointer => ZorphyLens<StorageRecord, Object?>(
        path: valuePointer,
        get: (root) => root.value,
        set: (root, value) => root.copyWith(value: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class StorageRecordCopyWith {
  StorageRecord call({String? key, String? value});
}

final class _StorageRecordCopyWith implements StorageRecordCopyWith {
  const _StorageRecordCopyWith(this._value);

  final StorageRecord _value;

  @override
  StorageRecord call({Object? key, Object? value}) {
    _value;
    return StorageRecord.fromTrusted(
      key: key == null ? _value.key : key as String,
      value: value == null ? _value.value : value as String,
    );
  }
}

class StorageRecordMockData {
  StorageRecordMockData._();

  static StorageRecord single({int seed = 0, int depth = 0}) {
    return StorageRecord.fromTrusted(
      key: 'key-${seed}',
      value: 'value-${seed}',
    );
  }

  static StorageRecord? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<StorageRecord> list({int count = 10}) {
    return List<StorageRecord>.generate(count, (index) => single(seed: index));
  }
}

final class StoragePartition
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  StoragePartition.fromTrusted({
    required this.area,
    required this.origin,
    required List<StorageRecord> entries,
  }) : entries = List<StorageRecord>.unmodifiable(entries);

  final String area;

  final String origin;

  final List<StorageRecord> entries;

  static const StoragePartitionLenses lenses = StoragePartitionLenses();

  static const ZorphyValueDescriptor<StoragePartition> descriptor =
      _StoragePartitionDescriptor._();

  static const String areaPointer = '/area';

  static const String originPointer = '/origin';

  static const String entriesPointer = '/entries';

  StoragePartitionCopyWith get copyWith => _StoragePartitionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StoragePartition &&
        this.area == other.area &&
        this.origin == other.origin &&
        ZorphyCollections.equals(this.entries, other.entries);
  }

  @override
  int get hashCode =>
      Object.hashAll([area, origin, ZorphyCollections.hash(entries)]);

  @override
  String toString() =>
      'StoragePartition(area: ${area}, origin: ${origin}, entries: ${entries})';

  static ZorphyBoundaryResult<StoragePartition> fromWire(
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
      return BoundaryErr<StoragePartition>(
        targetType: 'StoragePartition',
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
        if (!<String>{'area', 'origin', 'entries'}.contains(key)) {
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
    final Object? raw_area = rawMap['area'];
    final String? _area = _boundaryAs<String>(
      raw_area,
      areaPointer,
      violations,
    );
    final Object? raw_origin = rawMap['origin'];
    final String? _origin = _boundaryAs<String>(
      raw_origin,
      originPointer,
      violations,
    );
    final Object? raw_entries = rawMap['entries'];
    List<StorageRecord>? _entries;
    final list_entries = _boundaryList(raw_entries, entriesPointer, violations);
    if (list_entries != null) {
      final decoded_entries = <StorageRecord>[];
      for (var i = 0; i < list_entries.length; i++) {
        final path_entries = entriesPointer + '[$i]';
        final element_entries = _boundaryObject(
          list_entries[i],
          path_entries,
          violations,
        );
        if (element_entries != null) {
          StorageRecord.fromWire(
            element_entries,
            mode: mode,
            depth: depth + 1,
            maxDepth: maxDepth,
          ).fold(
            (value) => decoded_entries.add(value),
            (error) => violations.addAll(
              _boundaryPrefix(error.violations, path_entries),
            ),
          );
        }
      }
      _entries = decoded_entries;
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<StoragePartition>(
        targetType: 'StoragePartition',
        violations: violations,
      );
    }
    return BoundaryOk<StoragePartition>(
      StoragePartition.fromTrusted(
        area: _area!,
        origin: _origin!,
        entries: _entries!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding StoragePartition',
      );
    }
    final map = <String, Object?>{};
    map['area'] = this.area;
    map['origin'] = this.origin;
    map['entries'] = this.entries
        .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
        .toList();
    return map;
  }

  static ZorphyBoundaryResult<StoragePartition> fromJson(
    Map<String, dynamic> json,
  ) {
    return StoragePartition.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [StoragePartition].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<StoragePartition, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      areaPointer => ZorphyLens<StoragePartition, Object?>(
        path: areaPointer,
        get: (root) => root.area,
        set: (root, value) => root.copyWith(area: value as String),
      ),
      originPointer => ZorphyLens<StoragePartition, Object?>(
        path: originPointer,
        get: (root) => root.origin,
        set: (root, value) => root.copyWith(origin: value as String),
      ),
      entriesPointer => ZorphyLens<StoragePartition, Object?>(
        path: entriesPointer,
        get: (root) => root.entries,
        set: (root, value) =>
            root.copyWith(entries: value as List<StorageRecord>),
      ),
      _ => null,
    };
  }
}

abstract interface class StoragePartitionCopyWith {
  StoragePartition call({
    String? area,
    String? origin,
    List<StorageRecord>? entries,
  });
}

final class _StoragePartitionCopyWith implements StoragePartitionCopyWith {
  const _StoragePartitionCopyWith(this._value);

  final StoragePartition _value;

  @override
  StoragePartition call({Object? area, Object? origin, Object? entries}) {
    _value;
    return StoragePartition.fromTrusted(
      area: area == null ? _value.area : area as String,
      origin: origin == null ? _value.origin : origin as String,
      entries: entries == null
          ? _value.entries
          : entries as List<StorageRecord>,
    );
  }
}

class StoragePartitionMockData {
  StoragePartitionMockData._();

  static StoragePartition single({int seed = 0, int depth = 0}) {
    if (depth > 8) {
      throw UnsupportedError(
        'StoragePartitionMockData cannot seed a cyclic contract graph: the nested chain is deeper than 8 levels',
      );
    }
    return StoragePartition.fromTrusted(
      area: 'area-${seed}',
      origin: 'origin-${seed}',
      entries: [
        ?StorageRecordMockData.maybeSingle(seed: seed, depth: depth + 1),
      ],
    );
  }

  static StoragePartition? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<StoragePartition> list({int count = 10}) {
    return List<StoragePartition>.generate(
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

List<FieldViolation> _boundaryPrefix(
  List<FieldViolation> violations,
  String path,
) {
  return violations
      .map(
        (violation) => FieldViolation(
          path: path + violation.path,
          expected: violation.expected,
          actual: violation.actual,
          code: violation.code,
        ),
      )
      .toList();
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

Map<String, Object?>? _boundaryObject(
  Object? value,
  String path,
  List<FieldViolation> violations,
) {
  if (value is Map<String, Object?>) {
    return value;
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: 'Map<String, Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

List<Object?>? _boundaryList(
  Object? value,
  String path,
  List<FieldViolation> violations,
) {
  if (value is List<Object?>) {
    return value;
  }
  if (value is List) {
    return List<Object?>.of(value);
  }
  violations.add(
    FieldViolation(
      path: path,
      expected: 'List<Object?>',
      actual: _boundaryDescribe(value),
    ),
  );
  return null;
}

/// Typed lenses over [CookieRecord] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `CookieRecord.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class CookieRecordLenses {
  const CookieRecordLenses();

  ZorphyLens<CookieRecord, String> get name =>
      const ZorphyLens<CookieRecord, String>(
        path: CookieRecord.namePointer,
        get: _getName,
        set: _setName,
      );

  static String _getName(CookieRecord root) => root.name;

  static CookieRecord _setName(CookieRecord root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<CookieRecord, String> get value =>
      const ZorphyLens<CookieRecord, String>(
        path: CookieRecord.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static String _getValue(CookieRecord root) => root.value;

  static CookieRecord _setValue(CookieRecord root, String value) =>
      root.copyWith(value: value);

  ZorphyLens<CookieRecord, String> get domain =>
      const ZorphyLens<CookieRecord, String>(
        path: CookieRecord.domainPointer,
        get: _getDomain,
        set: _setDomain,
      );

  static String _getDomain(CookieRecord root) => root.domain;

  static CookieRecord _setDomain(CookieRecord root, String value) =>
      root.copyWith(domain: value);

  ZorphyLens<CookieRecord, String> get path =>
      const ZorphyLens<CookieRecord, String>(
        path: CookieRecord.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static String _getPath(CookieRecord root) => root.path;

  static CookieRecord _setPath(CookieRecord root, String value) =>
      root.copyWith(path: value);

  ZorphyLens<CookieRecord, int?> get expiresAt =>
      const ZorphyLens<CookieRecord, int?>(
        path: CookieRecord.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static int? _getExpiresAt(CookieRecord root) => root.expiresAt;

  static CookieRecord _setExpiresAt(CookieRecord root, int? value) =>
      root.copyWith(expiresAt: value);

  ZorphyLens<CookieRecord, bool> get secure =>
      const ZorphyLens<CookieRecord, bool>(
        path: CookieRecord.securePointer,
        get: _getSecure,
        set: _setSecure,
      );

  static bool _getSecure(CookieRecord root) => root.secure;

  static CookieRecord _setSecure(CookieRecord root, bool value) =>
      root.copyWith(secure: value);

  ZorphyLens<CookieRecord, bool> get httpOnly =>
      const ZorphyLens<CookieRecord, bool>(
        path: CookieRecord.httpOnlyPointer,
        get: _getHttpOnly,
        set: _setHttpOnly,
      );

  static bool _getHttpOnly(CookieRecord root) => root.httpOnly;

  static CookieRecord _setHttpOnly(CookieRecord root, bool value) =>
      root.copyWith(httpOnly: value);
}

/// Typed lenses over [StorageRecord] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `StorageRecord.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class StorageRecordLenses {
  const StorageRecordLenses();

  ZorphyLens<StorageRecord, String> get key =>
      const ZorphyLens<StorageRecord, String>(
        path: StorageRecord.keyPointer,
        get: _getKey,
        set: _setKey,
      );

  static String _getKey(StorageRecord root) => root.key;

  static StorageRecord _setKey(StorageRecord root, String value) =>
      root.copyWith(key: value);

  ZorphyLens<StorageRecord, String> get value =>
      const ZorphyLens<StorageRecord, String>(
        path: StorageRecord.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static String _getValue(StorageRecord root) => root.value;

  static StorageRecord _setValue(StorageRecord root, String value) =>
      root.copyWith(value: value);
}

/// Typed lenses over [StoragePartition] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `StoragePartition.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class StoragePartitionLenses {
  const StoragePartitionLenses();

  ZorphyLens<StoragePartition, String> get area =>
      const ZorphyLens<StoragePartition, String>(
        path: StoragePartition.areaPointer,
        get: _getArea,
        set: _setArea,
      );

  static String _getArea(StoragePartition root) => root.area;

  static StoragePartition _setArea(StoragePartition root, String value) =>
      root.copyWith(area: value);

  ZorphyLens<StoragePartition, String> get origin =>
      const ZorphyLens<StoragePartition, String>(
        path: StoragePartition.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static String _getOrigin(StoragePartition root) => root.origin;

  static StoragePartition _setOrigin(StoragePartition root, String value) =>
      root.copyWith(origin: value);

  ZorphyLens<StoragePartition, List<StorageRecord>> get entries =>
      const ZorphyLens<StoragePartition, List<StorageRecord>>(
        path: StoragePartition.entriesPointer,
        get: _getEntries,
        set: _setEntries,
      );

  static List<StorageRecord> _getEntries(StoragePartition root) => root.entries;

  static StoragePartition _setEntries(
    StoragePartition root,
    List<StorageRecord> value,
  ) => root.copyWith(entries: value);
}

/// Typed field descriptors over [CookieRecord] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `CookieRecordFields.all`.
abstract final class CookieRecordFields {
  static const ZorphyField<CookieRecord, String> name =
      ZorphyField<CookieRecord, String>(
        name: 'name',
        jsonKey: 'name',
        pointer: CookieRecord.namePointer,
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<CookieRecord, String> value =
      ZorphyField<CookieRecord, String>(
        name: 'value',
        jsonKey: 'value',
        pointer: CookieRecord.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static const ZorphyField<CookieRecord, String> domain =
      ZorphyField<CookieRecord, String>(
        name: 'domain',
        jsonKey: 'domain',
        pointer: CookieRecord.domainPointer,
        get: _getDomain,
        set: _setDomain,
      );

  static const ZorphyField<CookieRecord, String> path =
      ZorphyField<CookieRecord, String>(
        name: 'path',
        jsonKey: 'path',
        pointer: CookieRecord.pathPointer,
        get: _getPath,
        set: _setPath,
      );

  static const ZorphyField<CookieRecord, int?> expiresAt =
      ZorphyField<CookieRecord, int?>(
        name: 'expiresAt',
        jsonKey: 'expiresAt',
        pointer: CookieRecord.expiresAtPointer,
        get: _getExpiresAt,
        set: _setExpiresAt,
      );

  static const ZorphyField<CookieRecord, bool> secure =
      ZorphyField<CookieRecord, bool>(
        name: 'secure',
        jsonKey: 'secure',
        pointer: CookieRecord.securePointer,
        get: _getSecure,
        set: _setSecure,
      );

  static const ZorphyField<CookieRecord, bool> httpOnly =
      ZorphyField<CookieRecord, bool>(
        name: 'httpOnly',
        jsonKey: 'httpOnly',
        pointer: CookieRecord.httpOnlyPointer,
        get: _getHttpOnly,
        set: _setHttpOnly,
      );

  static final List<ZorphyField<CookieRecord, Object?>> all = List.unmodifiable(
    [
      name.asObject,
      value.asObject,
      domain.asObject,
      path.asObject,
      expiresAt.asObject,
      secure.asObject,
      httpOnly.asObject,
    ],
  );

  static String _getName(CookieRecord root) => root.name;

  static CookieRecord _setName(CookieRecord root, String value) =>
      root.copyWith(name: value);

  static String _getValue(CookieRecord root) => root.value;

  static CookieRecord _setValue(CookieRecord root, String value) =>
      root.copyWith(value: value);

  static String _getDomain(CookieRecord root) => root.domain;

  static CookieRecord _setDomain(CookieRecord root, String value) =>
      root.copyWith(domain: value);

  static String _getPath(CookieRecord root) => root.path;

  static CookieRecord _setPath(CookieRecord root, String value) =>
      root.copyWith(path: value);

  static int? _getExpiresAt(CookieRecord root) => root.expiresAt;

  static CookieRecord _setExpiresAt(CookieRecord root, int? value) =>
      root.copyWith(expiresAt: value);

  static bool _getSecure(CookieRecord root) => root.secure;

  static CookieRecord _setSecure(CookieRecord root, bool value) =>
      root.copyWith(secure: value);

  static bool _getHttpOnly(CookieRecord root) => root.httpOnly;

  static CookieRecord _setHttpOnly(CookieRecord root, bool value) =>
      root.copyWith(httpOnly: value);
}

/// Typed field descriptors over [StorageRecord] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `StorageRecordFields.all`.
abstract final class StorageRecordFields {
  static const ZorphyField<StorageRecord, String> key =
      ZorphyField<StorageRecord, String>(
        name: 'key',
        jsonKey: 'key',
        pointer: StorageRecord.keyPointer,
        get: _getKey,
        set: _setKey,
      );

  static const ZorphyField<StorageRecord, String> value =
      ZorphyField<StorageRecord, String>(
        name: 'value',
        jsonKey: 'value',
        pointer: StorageRecord.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static final List<ZorphyField<StorageRecord, Object?>> all =
      List.unmodifiable([key.asObject, value.asObject]);

  static String _getKey(StorageRecord root) => root.key;

  static StorageRecord _setKey(StorageRecord root, String value) =>
      root.copyWith(key: value);

  static String _getValue(StorageRecord root) => root.value;

  static StorageRecord _setValue(StorageRecord root, String value) =>
      root.copyWith(value: value);
}

/// Typed field descriptors over [StoragePartition] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `StoragePartitionFields.all`.
abstract final class StoragePartitionFields {
  static const ZorphyField<StoragePartition, String> area =
      ZorphyField<StoragePartition, String>(
        name: 'area',
        jsonKey: 'area',
        pointer: StoragePartition.areaPointer,
        get: _getArea,
        set: _setArea,
      );

  static const ZorphyField<StoragePartition, String> origin =
      ZorphyField<StoragePartition, String>(
        name: 'origin',
        jsonKey: 'origin',
        pointer: StoragePartition.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static const ZorphyField<StoragePartition, List<StorageRecord>> entries =
      ZorphyField<StoragePartition, List<StorageRecord>>(
        name: 'entries',
        jsonKey: 'entries',
        pointer: StoragePartition.entriesPointer,
        get: _getEntries,
        set: _setEntries,
      );

  static final List<ZorphyField<StoragePartition, Object?>> all =
      List.unmodifiable([area.asObject, origin.asObject, entries.asObject]);

  static String _getArea(StoragePartition root) => root.area;

  static StoragePartition _setArea(StoragePartition root, String value) =>
      root.copyWith(area: value);

  static String _getOrigin(StoragePartition root) => root.origin;

  static StoragePartition _setOrigin(StoragePartition root, String value) =>
      root.copyWith(origin: value);

  static List<StorageRecord> _getEntries(StoragePartition root) => root.entries;

  static StoragePartition _setEntries(
    StoragePartition root,
    List<StorageRecord> value,
  ) => root.copyWith(entries: value);
}

/// The reflection-free value descriptor for [CookieRecord] (arrrrny/zorphy#1167).
final class _CookieRecordDescriptor
    implements ZorphyValueDescriptor<CookieRecord> {
  const _CookieRecordDescriptor._();

  String get typeName {
    return 'CookieRecord';
  }

  List<Field<CookieRecord, Object?>> get fields {
    return [
      Field<CookieRecord, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      Field<CookieRecord, Object?>(
        'value',
        (entity) => entity.value,
        (entity, value) => entity.copyWith(value: value as String),
      ),
      Field<CookieRecord, Object?>(
        'domain',
        (entity) => entity.domain,
        (entity, value) => entity.copyWith(domain: value as String),
      ),
      Field<CookieRecord, Object?>(
        'path',
        (entity) => entity.path,
        (entity, value) => entity.copyWith(path: value as String),
      ),
      Field<CookieRecord, Object?>(
        'expiresAt',
        (entity) => entity.expiresAt,
        (entity, value) => entity.copyWith(expiresAt: value as int?),
      ),
      Field<CookieRecord, Object?>(
        'secure',
        (entity) => entity.secure,
        (entity, value) => entity.copyWith(secure: value as bool),
      ),
      Field<CookieRecord, Object?>(
        'httpOnly',
        (entity) => entity.httpOnly,
        (entity, value) => entity.copyWith(httpOnly: value as bool),
      ),
    ];
  }

  Map<String, Object?> toWire(CookieRecord entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<CookieRecord> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return CookieRecord.fromWire(raw, mode: mode);
  }

  Field<CookieRecord, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}

/// The reflection-free value descriptor for [StorageRecord] (arrrrny/zorphy#1167).
final class _StorageRecordDescriptor
    implements ZorphyValueDescriptor<StorageRecord> {
  const _StorageRecordDescriptor._();

  String get typeName {
    return 'StorageRecord';
  }

  List<Field<StorageRecord, Object?>> get fields {
    return [
      Field<StorageRecord, Object?>(
        'key',
        (entity) => entity.key,
        (entity, value) => entity.copyWith(key: value as String),
      ),
      Field<StorageRecord, Object?>(
        'value',
        (entity) => entity.value,
        (entity, value) => entity.copyWith(value: value as String),
      ),
    ];
  }

  Map<String, Object?> toWire(StorageRecord entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<StorageRecord> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return StorageRecord.fromWire(raw, mode: mode);
  }

  Field<StorageRecord, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}

/// The reflection-free value descriptor for [StoragePartition] (arrrrny/zorphy#1167).
final class _StoragePartitionDescriptor
    implements ZorphyValueDescriptor<StoragePartition> {
  const _StoragePartitionDescriptor._();

  String get typeName {
    return 'StoragePartition';
  }

  List<Field<StoragePartition, Object?>> get fields {
    return [
      Field<StoragePartition, Object?>(
        'area',
        (entity) => entity.area,
        (entity, value) => entity.copyWith(area: value as String),
      ),
      Field<StoragePartition, Object?>(
        'origin',
        (entity) => entity.origin,
        (entity, value) => entity.copyWith(origin: value as String),
      ),
      Field<StoragePartition, Object?>(
        'entries',
        (entity) => entity.entries,
        (entity, value) =>
            entity.copyWith(entries: value as List<StorageRecord>),
      ),
    ];
  }

  Map<String, Object?> toWire(StoragePartition entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<StoragePartition> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return StoragePartition.fromWire(raw, mode: mode);
  }

  Field<StoragePartition, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
