// dart format width=80
part of 'storage_entry.dart';

// ignore_for_file: type=lint
final class StorageEntry
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const StorageEntry.fromTrusted({
    required this.key,
    required this.value,
    required this.area,
    required this.origin,
  });

  final String key;

  final String value;

  final String area;

  final String origin;

  static const StorageEntryLenses lenses = StorageEntryLenses();

  static const ZorphyValueDescriptor<StorageEntry> descriptor =
      _StorageEntryDescriptor._();

  static const String keyPointer = '/key';

  static const String valuePointer = '/value';

  static const String areaPointer = '/area';

  static const String originPointer = '/origin';

  StorageEntryCopyWith get copyWith => _StorageEntryCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is StorageEntry &&
        this.key == other.key &&
        this.value == other.value &&
        this.area == other.area &&
        this.origin == other.origin;
  }

  @override
  int get hashCode => Object.hashAll([key, value, area, origin]);

  @override
  String toString() =>
      'StorageEntry(key: ${key}, value: ${value}, area: ${area}, origin: ${origin})';

  static ZorphyBoundaryResult<StorageEntry> fromWire(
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
      return BoundaryErr<StorageEntry>(
        targetType: 'StorageEntry',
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
        if (!<String>{'key', 'value', 'area', 'origin'}.contains(key)) {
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
    if (violations.isNotEmpty) {
      return BoundaryErr<StorageEntry>(
        targetType: 'StorageEntry',
        violations: violations,
      );
    }
    return BoundaryOk<StorageEntry>(
      StorageEntry.fromTrusted(
        key: _key!,
        value: _value!,
        area: _area!,
        origin: _origin!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding StorageEntry',
      );
    }
    final map = <String, Object?>{};
    map['key'] = this.key;
    map['value'] = this.value;
    map['area'] = this.area;
    map['origin'] = this.origin;
    return map;
  }

  static ZorphyBoundaryResult<StorageEntry> fromJson(
    Map<String, dynamic> json,
  ) {
    return StorageEntry.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [StorageEntry].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<StorageEntry, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      keyPointer => ZorphyLens<StorageEntry, Object?>(
        path: keyPointer,
        get: (root) => root.key,
        set: (root, value) => root.copyWith(key: value as String),
      ),
      valuePointer => ZorphyLens<StorageEntry, Object?>(
        path: valuePointer,
        get: (root) => root.value,
        set: (root, value) => root.copyWith(value: value as String),
      ),
      areaPointer => ZorphyLens<StorageEntry, Object?>(
        path: areaPointer,
        get: (root) => root.area,
        set: (root, value) => root.copyWith(area: value as String),
      ),
      originPointer => ZorphyLens<StorageEntry, Object?>(
        path: originPointer,
        get: (root) => root.origin,
        set: (root, value) => root.copyWith(origin: value as String),
      ),
      _ => null,
    };
  }
}

abstract interface class StorageEntryCopyWith {
  StorageEntry call({String? key, String? value, String? area, String? origin});
}

final class _StorageEntryCopyWith implements StorageEntryCopyWith {
  const _StorageEntryCopyWith(this._value);

  final StorageEntry _value;

  @override
  StorageEntry call({
    Object? key,
    Object? value,
    Object? area,
    Object? origin,
  }) {
    _value;
    return StorageEntry.fromTrusted(
      key: key == null ? _value.key : key as String,
      value: value == null ? _value.value : value as String,
      area: area == null ? _value.area : area as String,
      origin: origin == null ? _value.origin : origin as String,
    );
  }
}

class StorageEntryMockData {
  StorageEntryMockData._();

  static StorageEntry single({int seed = 0, int depth = 0}) {
    return StorageEntry.fromTrusted(
      key: 'key-${seed}',
      value: 'value-${seed}',
      area: 'area-${seed}',
      origin: 'origin-${seed}',
    );
  }

  static StorageEntry? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<StorageEntry> list({int count = 10}) {
    return List<StorageEntry>.generate(count, (index) => single(seed: index));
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

/// Typed lenses over [StorageEntry] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `StorageEntry.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class StorageEntryLenses {
  const StorageEntryLenses();

  ZorphyLens<StorageEntry, String> get key =>
      const ZorphyLens<StorageEntry, String>(
        path: StorageEntry.keyPointer,
        get: _getKey,
        set: _setKey,
      );

  static String _getKey(StorageEntry root) => root.key;

  static StorageEntry _setKey(StorageEntry root, String value) =>
      root.copyWith(key: value);

  ZorphyLens<StorageEntry, String> get value =>
      const ZorphyLens<StorageEntry, String>(
        path: StorageEntry.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static String _getValue(StorageEntry root) => root.value;

  static StorageEntry _setValue(StorageEntry root, String value) =>
      root.copyWith(value: value);

  ZorphyLens<StorageEntry, String> get area =>
      const ZorphyLens<StorageEntry, String>(
        path: StorageEntry.areaPointer,
        get: _getArea,
        set: _setArea,
      );

  static String _getArea(StorageEntry root) => root.area;

  static StorageEntry _setArea(StorageEntry root, String value) =>
      root.copyWith(area: value);

  ZorphyLens<StorageEntry, String> get origin =>
      const ZorphyLens<StorageEntry, String>(
        path: StorageEntry.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static String _getOrigin(StorageEntry root) => root.origin;

  static StorageEntry _setOrigin(StorageEntry root, String value) =>
      root.copyWith(origin: value);
}

/// Typed field descriptors over [StorageEntry] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `StorageEntryFields.all`.
abstract final class StorageEntryFields {
  static const ZorphyField<StorageEntry, String> key =
      ZorphyField<StorageEntry, String>(
        name: 'key',
        jsonKey: 'key',
        pointer: StorageEntry.keyPointer,
        get: _getKey,
        set: _setKey,
      );

  static const ZorphyField<StorageEntry, String> value =
      ZorphyField<StorageEntry, String>(
        name: 'value',
        jsonKey: 'value',
        pointer: StorageEntry.valuePointer,
        get: _getValue,
        set: _setValue,
      );

  static const ZorphyField<StorageEntry, String> area =
      ZorphyField<StorageEntry, String>(
        name: 'area',
        jsonKey: 'area',
        pointer: StorageEntry.areaPointer,
        get: _getArea,
        set: _setArea,
      );

  static const ZorphyField<StorageEntry, String> origin =
      ZorphyField<StorageEntry, String>(
        name: 'origin',
        jsonKey: 'origin',
        pointer: StorageEntry.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static final List<ZorphyField<StorageEntry, Object?>> all = List.unmodifiable(
    [key.asObject, value.asObject, area.asObject, origin.asObject],
  );

  static String _getKey(StorageEntry root) => root.key;

  static StorageEntry _setKey(StorageEntry root, String value) =>
      root.copyWith(key: value);

  static String _getValue(StorageEntry root) => root.value;

  static StorageEntry _setValue(StorageEntry root, String value) =>
      root.copyWith(value: value);

  static String _getArea(StorageEntry root) => root.area;

  static StorageEntry _setArea(StorageEntry root, String value) =>
      root.copyWith(area: value);

  static String _getOrigin(StorageEntry root) => root.origin;

  static StorageEntry _setOrigin(StorageEntry root, String value) =>
      root.copyWith(origin: value);
}

/// The reflection-free value descriptor for [StorageEntry] (arrrrny/zorphy#1167).
final class _StorageEntryDescriptor
    implements ZorphyValueDescriptor<StorageEntry> {
  const _StorageEntryDescriptor._();

  String get typeName {
    return 'StorageEntry';
  }

  List<Field<StorageEntry, Object?>> get fields {
    return [
      Field<StorageEntry, Object?>(
        'key',
        (entity) => entity.key,
        (entity, value) => entity.copyWith(key: value as String),
      ),
      Field<StorageEntry, Object?>(
        'value',
        (entity) => entity.value,
        (entity, value) => entity.copyWith(value: value as String),
      ),
      Field<StorageEntry, Object?>(
        'area',
        (entity) => entity.area,
        (entity, value) => entity.copyWith(area: value as String),
      ),
      Field<StorageEntry, Object?>(
        'origin',
        (entity) => entity.origin,
        (entity, value) => entity.copyWith(origin: value as String),
      ),
    ];
  }

  Map<String, Object?> toWire(StorageEntry entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<StorageEntry> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return StorageEntry.fromWire(raw, mode: mode);
  }

  Field<StorageEntry, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
