// dart format width=80
part of 'portable_session_artifact.dart';

// ignore_for_file: type=lint
final class PortableSessionArtifact
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  const PortableSessionArtifact.fromTrusted({
    required this.formatVersion,
    required this.exportedAt,
    required this.checksum,
    required this.session,
  });

  final int formatVersion;

  final int exportedAt;

  final String checksum;

  final PortableSession session;

  static const PortableSessionArtifactLenses lenses =
      PortableSessionArtifactLenses();

  static const ZorphyValueDescriptor<PortableSessionArtifact> descriptor =
      _PortableSessionArtifactDescriptor._();

  static const String formatVersionPointer = '/formatVersion';

  static const String exportedAtPointer = '/exportedAt';

  static const String checksumPointer = '/checksum';

  static const String sessionPointer = '/session';

  PortableSessionArtifactCopyWith get copyWith =>
      _PortableSessionArtifactCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PortableSessionArtifact &&
        this.formatVersion == other.formatVersion &&
        this.exportedAt == other.exportedAt &&
        this.checksum == other.checksum &&
        this.session == other.session;
  }

  @override
  int get hashCode =>
      Object.hashAll([formatVersion, exportedAt, checksum, session]);

  @override
  String toString() =>
      'PortableSessionArtifact(formatVersion: ${formatVersion}, exportedAt: ${exportedAt}, checksum: ${checksum}, session: ${session})';

  static ZorphyBoundaryResult<PortableSessionArtifact> fromWire(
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
      return BoundaryErr<PortableSessionArtifact>(
        targetType: 'PortableSessionArtifact',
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
          'formatVersion',
          'exportedAt',
          'checksum',
          'session',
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
    final Object? raw_formatVersion = rawMap['formatVersion'];
    final int? _formatVersion = _boundaryAs<int>(
      raw_formatVersion,
      formatVersionPointer,
      violations,
    );
    final Object? raw_exportedAt = rawMap['exportedAt'];
    final int? _exportedAt = _boundaryAs<int>(
      raw_exportedAt,
      exportedAtPointer,
      violations,
    );
    final Object? raw_checksum = rawMap['checksum'];
    final String? _checksum = _boundaryAs<String>(
      raw_checksum,
      checksumPointer,
      violations,
    );
    final Object? raw_session = rawMap['session'];
    PortableSession? _session;
    final map_session = _boundaryObject(
      raw_session,
      sessionPointer,
      violations,
    );
    if (map_session != null) {
      PortableSession.fromWire(
        map_session,
        mode: mode,
        depth: depth + 1,
        maxDepth: maxDepth,
      ).fold(
        (value) {
          _session = value;
        },
        (error) => violations.addAll(
          _boundaryPrefix(error.violations, sessionPointer),
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<PortableSessionArtifact>(
        targetType: 'PortableSessionArtifact',
        violations: violations,
      );
    }
    return BoundaryOk<PortableSessionArtifact>(
      PortableSessionArtifact.fromTrusted(
        formatVersion: _formatVersion!,
        exportedAt: _exportedAt!,
        checksum: _checksum!,
        session: _session!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding PortableSessionArtifact',
      );
    }
    final map = <String, Object?>{};
    map['formatVersion'] = this.formatVersion;
    map['exportedAt'] = this.exportedAt;
    map['checksum'] = this.checksum;
    map['session'] = this.session.toWire(depth: depth + 1, maxDepth: maxDepth);
    return map;
  }

  static ZorphyBoundaryResult<PortableSessionArtifact> fromJson(
    Map<String, dynamic> json,
  ) {
    return PortableSessionArtifact.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [PortableSessionArtifact].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<PortableSessionArtifact, Object?>? resolvePath(
    String pointer,
  ) {
    final separator = pointer.indexOf('/', 1);
    if (separator > 0) {
      final remainder = pointer.substring(separator);
      if (pointer.startsWith('/session/')) {
        final nested = PortableSession.resolvePath(remainder);
        if (nested == null) return null;
        return ZorphyLens<PortableSessionArtifact, PortableSession>(
          path: sessionPointer,
          get: (root) => root.session,
          set: (root, value) => root.copyWith(session: value),
        ).then(nested);
      }
    }
    return switch (pointer) {
      formatVersionPointer => ZorphyLens<PortableSessionArtifact, Object?>(
        path: formatVersionPointer,
        get: (root) => root.formatVersion,
        set: (root, value) => root.copyWith(formatVersion: value as int),
      ),
      exportedAtPointer => ZorphyLens<PortableSessionArtifact, Object?>(
        path: exportedAtPointer,
        get: (root) => root.exportedAt,
        set: (root, value) => root.copyWith(exportedAt: value as int),
      ),
      checksumPointer => ZorphyLens<PortableSessionArtifact, Object?>(
        path: checksumPointer,
        get: (root) => root.checksum,
        set: (root, value) => root.copyWith(checksum: value as String),
      ),
      sessionPointer => ZorphyLens<PortableSessionArtifact, Object?>(
        path: sessionPointer,
        get: (root) => root.session,
        set: (root, value) => root.copyWith(session: value as PortableSession),
      ),
      _ => null,
    };
  }
}

abstract interface class PortableSessionArtifactCopyWith {
  PortableSessionArtifact call({
    int? formatVersion,
    int? exportedAt,
    String? checksum,
    PortableSession? session,
  });
}

final class _PortableSessionArtifactCopyWith
    implements PortableSessionArtifactCopyWith {
  const _PortableSessionArtifactCopyWith(this._value);

  final PortableSessionArtifact _value;

  @override
  PortableSessionArtifact call({
    Object? formatVersion,
    Object? exportedAt,
    Object? checksum,
    Object? session,
  }) {
    _value;
    return PortableSessionArtifact.fromTrusted(
      formatVersion: formatVersion == null
          ? _value.formatVersion
          : formatVersion as int,
      exportedAt: exportedAt == null ? _value.exportedAt : exportedAt as int,
      checksum: checksum == null ? _value.checksum : checksum as String,
      session: session == null ? _value.session : session as PortableSession,
    );
  }
}

class PortableSessionArtifactMockData {
  PortableSessionArtifactMockData._();

  static PortableSessionArtifact single({int seed = 0, int depth = 0}) {
    if (depth > 8) {
      throw UnsupportedError(
        'PortableSessionArtifactMockData cannot seed a cyclic contract graph: the nested chain is deeper than 8 levels',
      );
    }
    return PortableSessionArtifact.fromTrusted(
      formatVersion: seed % 97 + 601,
      exportedAt: seed % 97 + 486,
      checksum: 'checksum-${seed}',
      session: PortableSessionMockData.single(seed: seed, depth: depth + 1),
    );
  }

  static PortableSessionArtifact? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<PortableSessionArtifact> list({int count = 10}) {
    return List<PortableSessionArtifact>.generate(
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

/// Typed lenses over [PortableSessionArtifact] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `PortableSessionArtifact.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class PortableSessionArtifactLenses {
  const PortableSessionArtifactLenses();

  ZorphyLens<PortableSessionArtifact, int> get formatVersion =>
      const ZorphyLens<PortableSessionArtifact, int>(
        path: PortableSessionArtifact.formatVersionPointer,
        get: _getFormatVersion,
        set: _setFormatVersion,
      );

  static int _getFormatVersion(PortableSessionArtifact root) =>
      root.formatVersion;

  static PortableSessionArtifact _setFormatVersion(
    PortableSessionArtifact root,
    int value,
  ) => root.copyWith(formatVersion: value);

  ZorphyLens<PortableSessionArtifact, int> get exportedAt =>
      const ZorphyLens<PortableSessionArtifact, int>(
        path: PortableSessionArtifact.exportedAtPointer,
        get: _getExportedAt,
        set: _setExportedAt,
      );

  static int _getExportedAt(PortableSessionArtifact root) => root.exportedAt;

  static PortableSessionArtifact _setExportedAt(
    PortableSessionArtifact root,
    int value,
  ) => root.copyWith(exportedAt: value);

  ZorphyLens<PortableSessionArtifact, String> get checksum =>
      const ZorphyLens<PortableSessionArtifact, String>(
        path: PortableSessionArtifact.checksumPointer,
        get: _getChecksum,
        set: _setChecksum,
      );

  static String _getChecksum(PortableSessionArtifact root) => root.checksum;

  static PortableSessionArtifact _setChecksum(
    PortableSessionArtifact root,
    String value,
  ) => root.copyWith(checksum: value);

  ZorphyLens<PortableSessionArtifact, PortableSession> get session =>
      const ZorphyLens<PortableSessionArtifact, PortableSession>(
        path: PortableSessionArtifact.sessionPointer,
        get: _getSession,
        set: _setSession,
      );

  static PortableSession _getSession(PortableSessionArtifact root) =>
      root.session;

  static PortableSessionArtifact _setSession(
    PortableSessionArtifact root,
    PortableSession value,
  ) => root.copyWith(session: value);
}

/// Typed field descriptors over [PortableSessionArtifact] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `PortableSessionArtifactFields.all`.
abstract final class PortableSessionArtifactFields {
  static const ZorphyField<PortableSessionArtifact, int> formatVersion =
      ZorphyField<PortableSessionArtifact, int>(
        name: 'formatVersion',
        jsonKey: 'formatVersion',
        pointer: PortableSessionArtifact.formatVersionPointer,
        get: _getFormatVersion,
        set: _setFormatVersion,
      );

  static const ZorphyField<PortableSessionArtifact, int> exportedAt =
      ZorphyField<PortableSessionArtifact, int>(
        name: 'exportedAt',
        jsonKey: 'exportedAt',
        pointer: PortableSessionArtifact.exportedAtPointer,
        get: _getExportedAt,
        set: _setExportedAt,
      );

  static const ZorphyField<PortableSessionArtifact, String> checksum =
      ZorphyField<PortableSessionArtifact, String>(
        name: 'checksum',
        jsonKey: 'checksum',
        pointer: PortableSessionArtifact.checksumPointer,
        get: _getChecksum,
        set: _setChecksum,
      );

  static const ZorphyField<PortableSessionArtifact, PortableSession> session =
      ZorphyField<PortableSessionArtifact, PortableSession>(
        name: 'session',
        jsonKey: 'session',
        pointer: PortableSessionArtifact.sessionPointer,
        get: _getSession,
        set: _setSession,
      );

  static final List<ZorphyField<PortableSessionArtifact, Object?>> all =
      List.unmodifiable([
        formatVersion.asObject,
        exportedAt.asObject,
        checksum.asObject,
        session.asObject,
      ]);

  static int _getFormatVersion(PortableSessionArtifact root) =>
      root.formatVersion;

  static PortableSessionArtifact _setFormatVersion(
    PortableSessionArtifact root,
    int value,
  ) => root.copyWith(formatVersion: value);

  static int _getExportedAt(PortableSessionArtifact root) => root.exportedAt;

  static PortableSessionArtifact _setExportedAt(
    PortableSessionArtifact root,
    int value,
  ) => root.copyWith(exportedAt: value);

  static String _getChecksum(PortableSessionArtifact root) => root.checksum;

  static PortableSessionArtifact _setChecksum(
    PortableSessionArtifact root,
    String value,
  ) => root.copyWith(checksum: value);

  static PortableSession _getSession(PortableSessionArtifact root) =>
      root.session;

  static PortableSessionArtifact _setSession(
    PortableSessionArtifact root,
    PortableSession value,
  ) => root.copyWith(session: value);
}

/// The reflection-free value descriptor for [PortableSessionArtifact] (arrrrny/zorphy#1167).
final class _PortableSessionArtifactDescriptor
    implements ZorphyValueDescriptor<PortableSessionArtifact> {
  const _PortableSessionArtifactDescriptor._();

  String get typeName {
    return 'PortableSessionArtifact';
  }

  List<Field<PortableSessionArtifact, Object?>> get fields {
    return [
      Field<PortableSessionArtifact, Object?>(
        'formatVersion',
        (entity) => entity.formatVersion,
        (entity, value) => entity.copyWith(formatVersion: value as int),
      ),
      Field<PortableSessionArtifact, Object?>(
        'exportedAt',
        (entity) => entity.exportedAt,
        (entity, value) => entity.copyWith(exportedAt: value as int),
      ),
      Field<PortableSessionArtifact, Object?>(
        'checksum',
        (entity) => entity.checksum,
        (entity, value) => entity.copyWith(checksum: value as String),
      ),
      Field<PortableSessionArtifact, Object?>(
        'session',
        (entity) => entity.session,
        (entity, value) => entity.copyWith(session: value as PortableSession),
      ),
    ];
  }

  Map<String, Object?> toWire(PortableSessionArtifact entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<PortableSessionArtifact> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return PortableSessionArtifact.fromWire(raw, mode: mode);
  }

  Field<PortableSessionArtifact, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
