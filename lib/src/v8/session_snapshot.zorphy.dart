// dart format width=80
part of 'session_snapshot.dart';

// ignore_for_file: type=lint
final class SessionSnapshot
    implements ZorphyValueBase, ZorphyBoundedWireEncodable {
  SessionSnapshot.fromTrusted({
    required this.metadata,
    required List<CookieRecord> cookies,
    required List<StoragePartition> partitions,
    required Map<String, String> credentials,
  }) : cookies = List<CookieRecord>.unmodifiable(cookies),
       partitions = List<StoragePartition>.unmodifiable(partitions),
       credentials = Map<String, String>.unmodifiable(credentials);

  final SessionMeta metadata;

  final List<CookieRecord> cookies;

  final List<StoragePartition> partitions;

  final Map<String, String> credentials;

  static const SessionSnapshotLenses lenses = SessionSnapshotLenses();

  static const ZorphyValueDescriptor<SessionSnapshot> descriptor =
      _SessionSnapshotDescriptor._();

  static const String metadataPointer = '/metadata';

  static const String cookiesPointer = '/cookies';

  static const String partitionsPointer = '/partitions';

  static const String credentialsPointer = '/credentials';

  SessionSnapshotCopyWith get copyWith => _SessionSnapshotCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionSnapshot &&
        this.metadata == other.metadata &&
        ZorphyCollections.equals(this.cookies, other.cookies) &&
        ZorphyCollections.equals(this.partitions, other.partitions) &&
        ZorphyCollections.equals(this.credentials, other.credentials);
  }

  @override
  int get hashCode => Object.hashAll([
    metadata,
    ZorphyCollections.hash(cookies),
    ZorphyCollections.hash(partitions),
    ZorphyCollections.hash(credentials),
  ]);

  @override
  String toString() =>
      'SessionSnapshot(metadata: ${metadata}, cookies: ${cookies}, partitions: ${partitions}, credentials: ${credentials})';

  static ZorphyBoundaryResult<SessionSnapshot> fromWire(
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
      return BoundaryErr<SessionSnapshot>(
        targetType: 'SessionSnapshot',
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
          'metadata',
          'cookies',
          'partitions',
          'credentials',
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
    final Object? raw_metadata = rawMap['metadata'];
    SessionMeta? _metadata;
    final map_metadata = _boundaryObject(
      raw_metadata,
      metadataPointer,
      violations,
    );
    if (map_metadata != null) {
      SessionMeta.fromWire(
        map_metadata,
        mode: mode,
        depth: depth + 1,
        maxDepth: maxDepth,
      ).fold(
        (value) {
          _metadata = value;
        },
        (error) => violations.addAll(
          _boundaryPrefix(error.violations, metadataPointer),
        ),
      );
    }
    final Object? raw_cookies = rawMap['cookies'];
    List<CookieRecord>? _cookies;
    final list_cookies = _boundaryList(raw_cookies, cookiesPointer, violations);
    if (list_cookies != null) {
      final decoded_cookies = <CookieRecord>[];
      for (var i = 0; i < list_cookies.length; i++) {
        final path_cookies = cookiesPointer + '[$i]';
        final element_cookies = _boundaryObject(
          list_cookies[i],
          path_cookies,
          violations,
        );
        if (element_cookies != null) {
          CookieRecord.fromWire(
            element_cookies,
            mode: mode,
            depth: depth + 1,
            maxDepth: maxDepth,
          ).fold(
            (value) => decoded_cookies.add(value),
            (error) => violations.addAll(
              _boundaryPrefix(error.violations, path_cookies),
            ),
          );
        }
      }
      _cookies = decoded_cookies;
    }
    final Object? raw_partitions = rawMap['partitions'];
    List<StoragePartition>? _partitions;
    final list_partitions = _boundaryList(
      raw_partitions,
      partitionsPointer,
      violations,
    );
    if (list_partitions != null) {
      final decoded_partitions = <StoragePartition>[];
      for (var i = 0; i < list_partitions.length; i++) {
        final path_partitions = partitionsPointer + '[$i]';
        final element_partitions = _boundaryObject(
          list_partitions[i],
          path_partitions,
          violations,
        );
        if (element_partitions != null) {
          StoragePartition.fromWire(
            element_partitions,
            mode: mode,
            depth: depth + 1,
            maxDepth: maxDepth,
          ).fold(
            (value) => decoded_partitions.add(value),
            (error) => violations.addAll(
              _boundaryPrefix(error.violations, path_partitions),
            ),
          );
        }
      }
      _partitions = decoded_partitions;
    }
    final Object? raw_credentials = rawMap['credentials'];
    Map<String, String>? _credentials;
    final map_credentials = _boundaryObject(
      raw_credentials,
      credentialsPointer,
      violations,
    );
    if (map_credentials != null) {
      final decoded_credentials = <String, String>{};
      for (final entry in map_credentials.entries) {
        final path_credentials =
            credentialsPointer + '/' + ZorphyPatchWire.pointerToken(entry.key);
        final element_credentials = _boundaryAs<String>(
          map_credentials[entry.key],
          path_credentials,
          violations,
        );
        if (element_credentials != null) {
          decoded_credentials[entry.key] = element_credentials;
        }
      }
      _credentials = decoded_credentials;
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<SessionSnapshot>(
        targetType: 'SessionSnapshot',
        violations: violations,
      );
    }
    return BoundaryOk<SessionSnapshot>(
      SessionSnapshot.fromTrusted(
        metadata: _metadata!,
        cookies: _cookies!,
        partitions: _partitions!,
        credentials: _credentials!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding SessionSnapshot',
      );
    }
    final map = <String, Object?>{};
    map['metadata'] = this.metadata.toWire(
      depth: depth + 1,
      maxDepth: maxDepth,
    );
    map['cookies'] = this.cookies
        .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
        .toList();
    map['partitions'] = this.partitions
        .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
        .toList();
    map['credentials'] = this.credentials;
    return map;
  }

  static ZorphyBoundaryResult<SessionSnapshot> fromJson(
    Map<String, dynamic> json,
  ) {
    return SessionSnapshot.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [SessionSnapshot].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<SessionSnapshot, Object?>? resolvePath(String pointer) {
    final separator = pointer.indexOf('/', 1);
    if (separator > 0) {
      final remainder = pointer.substring(separator);
      if (pointer.startsWith('/metadata/')) {
        final nested = SessionMeta.resolvePath(remainder);
        if (nested == null) return null;
        return ZorphyLens<SessionSnapshot, SessionMeta>(
          path: metadataPointer,
          get: (root) => root.metadata,
          set: (root, value) => root.copyWith(metadata: value),
        ).then(nested);
      }
    }
    return switch (pointer) {
      metadataPointer => ZorphyLens<SessionSnapshot, Object?>(
        path: metadataPointer,
        get: (root) => root.metadata,
        set: (root, value) => root.copyWith(metadata: value as SessionMeta),
      ),
      cookiesPointer => ZorphyLens<SessionSnapshot, Object?>(
        path: cookiesPointer,
        get: (root) => root.cookies,
        set: (root, value) =>
            root.copyWith(cookies: value as List<CookieRecord>),
      ),
      partitionsPointer => ZorphyLens<SessionSnapshot, Object?>(
        path: partitionsPointer,
        get: (root) => root.partitions,
        set: (root, value) =>
            root.copyWith(partitions: value as List<StoragePartition>),
      ),
      credentialsPointer => ZorphyLens<SessionSnapshot, Object?>(
        path: credentialsPointer,
        get: (root) => root.credentials,
        set: (root, value) =>
            root.copyWith(credentials: value as Map<String, String>),
      ),
      _ => null,
    };
  }
}

abstract interface class SessionSnapshotCopyWith {
  SessionSnapshot call({
    SessionMeta? metadata,
    List<CookieRecord>? cookies,
    List<StoragePartition>? partitions,
    Map<String, String>? credentials,
  });
}

final class _SessionSnapshotCopyWith implements SessionSnapshotCopyWith {
  const _SessionSnapshotCopyWith(this._value);

  final SessionSnapshot _value;

  @override
  SessionSnapshot call({
    Object? metadata,
    Object? cookies,
    Object? partitions,
    Object? credentials,
  }) {
    _value;
    return SessionSnapshot.fromTrusted(
      metadata: metadata == null ? _value.metadata : metadata as SessionMeta,
      cookies: cookies == null ? _value.cookies : cookies as List<CookieRecord>,
      partitions: partitions == null
          ? _value.partitions
          : partitions as List<StoragePartition>,
      credentials: credentials == null
          ? _value.credentials
          : credentials as Map<String, String>,
    );
  }
}

class SessionSnapshotMockData {
  SessionSnapshotMockData._();

  static SessionSnapshot single({int seed = 0, int depth = 0}) {
    if (depth > 8) {
      throw UnsupportedError(
        'SessionSnapshotMockData cannot seed a cyclic contract graph: the nested chain is deeper than 8 levels',
      );
    }
    return SessionSnapshot.fromTrusted(
      metadata: SessionMetaMockData.single(seed: seed, depth: depth + 1),
      cookies: [
        ?CookieRecordMockData.maybeSingle(seed: seed, depth: depth + 1),
      ],
      partitions: [
        ?StoragePartitionMockData.maybeSingle(seed: seed, depth: depth + 1),
      ],
      credentials: {'credentials-${seed}': 'credentials-${seed}'},
    );
  }

  static SessionSnapshot? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<SessionSnapshot> list({int count = 10}) {
    return List<SessionSnapshot>.generate(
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

/// Typed lenses over [SessionSnapshot] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `SessionSnapshot.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class SessionSnapshotLenses {
  const SessionSnapshotLenses();

  ZorphyLens<SessionSnapshot, SessionMeta> get metadata =>
      const ZorphyLens<SessionSnapshot, SessionMeta>(
        path: SessionSnapshot.metadataPointer,
        get: _getMetadata,
        set: _setMetadata,
      );

  static SessionMeta _getMetadata(SessionSnapshot root) => root.metadata;

  static SessionSnapshot _setMetadata(
    SessionSnapshot root,
    SessionMeta value,
  ) => root.copyWith(metadata: value);

  ZorphyLens<SessionSnapshot, List<CookieRecord>> get cookies =>
      const ZorphyLens<SessionSnapshot, List<CookieRecord>>(
        path: SessionSnapshot.cookiesPointer,
        get: _getCookies,
        set: _setCookies,
      );

  static List<CookieRecord> _getCookies(SessionSnapshot root) => root.cookies;

  static SessionSnapshot _setCookies(
    SessionSnapshot root,
    List<CookieRecord> value,
  ) => root.copyWith(cookies: value);

  ZorphyLens<SessionSnapshot, List<StoragePartition>> get partitions =>
      const ZorphyLens<SessionSnapshot, List<StoragePartition>>(
        path: SessionSnapshot.partitionsPointer,
        get: _getPartitions,
        set: _setPartitions,
      );

  static List<StoragePartition> _getPartitions(SessionSnapshot root) =>
      root.partitions;

  static SessionSnapshot _setPartitions(
    SessionSnapshot root,
    List<StoragePartition> value,
  ) => root.copyWith(partitions: value);

  ZorphyLens<SessionSnapshot, Map<String, String>> get credentials =>
      const ZorphyLens<SessionSnapshot, Map<String, String>>(
        path: SessionSnapshot.credentialsPointer,
        get: _getCredentials,
        set: _setCredentials,
      );

  static Map<String, String> _getCredentials(SessionSnapshot root) =>
      root.credentials;

  static SessionSnapshot _setCredentials(
    SessionSnapshot root,
    Map<String, String> value,
  ) => root.copyWith(credentials: value);
}

/// Typed field descriptors over [SessionSnapshot] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `SessionSnapshotFields.all`.
abstract final class SessionSnapshotFields {
  static const ZorphyField<SessionSnapshot, SessionMeta> metadata =
      ZorphyField<SessionSnapshot, SessionMeta>(
        name: 'metadata',
        jsonKey: 'metadata',
        pointer: SessionSnapshot.metadataPointer,
        get: _getMetadata,
        set: _setMetadata,
      );

  static const ZorphyField<SessionSnapshot, List<CookieRecord>> cookies =
      ZorphyField<SessionSnapshot, List<CookieRecord>>(
        name: 'cookies',
        jsonKey: 'cookies',
        pointer: SessionSnapshot.cookiesPointer,
        get: _getCookies,
        set: _setCookies,
      );

  static const ZorphyField<SessionSnapshot, List<StoragePartition>> partitions =
      ZorphyField<SessionSnapshot, List<StoragePartition>>(
        name: 'partitions',
        jsonKey: 'partitions',
        pointer: SessionSnapshot.partitionsPointer,
        get: _getPartitions,
        set: _setPartitions,
      );

  static const ZorphyField<SessionSnapshot, Map<String, String>> credentials =
      ZorphyField<SessionSnapshot, Map<String, String>>(
        name: 'credentials',
        jsonKey: 'credentials',
        pointer: SessionSnapshot.credentialsPointer,
        get: _getCredentials,
        set: _setCredentials,
      );

  static final List<ZorphyField<SessionSnapshot, Object?>> all =
      List.unmodifiable([
        metadata.asObject,
        cookies.asObject,
        partitions.asObject,
        credentials.asObject,
      ]);

  static SessionMeta _getMetadata(SessionSnapshot root) => root.metadata;

  static SessionSnapshot _setMetadata(
    SessionSnapshot root,
    SessionMeta value,
  ) => root.copyWith(metadata: value);

  static List<CookieRecord> _getCookies(SessionSnapshot root) => root.cookies;

  static SessionSnapshot _setCookies(
    SessionSnapshot root,
    List<CookieRecord> value,
  ) => root.copyWith(cookies: value);

  static List<StoragePartition> _getPartitions(SessionSnapshot root) =>
      root.partitions;

  static SessionSnapshot _setPartitions(
    SessionSnapshot root,
    List<StoragePartition> value,
  ) => root.copyWith(partitions: value);

  static Map<String, String> _getCredentials(SessionSnapshot root) =>
      root.credentials;

  static SessionSnapshot _setCredentials(
    SessionSnapshot root,
    Map<String, String> value,
  ) => root.copyWith(credentials: value);
}

/// The reflection-free value descriptor for [SessionSnapshot] (arrrrny/zorphy#1167).
final class _SessionSnapshotDescriptor
    implements ZorphyValueDescriptor<SessionSnapshot> {
  const _SessionSnapshotDescriptor._();

  String get typeName {
    return 'SessionSnapshot';
  }

  List<Field<SessionSnapshot, Object?>> get fields {
    return [
      Field<SessionSnapshot, Object?>(
        'metadata',
        (entity) => entity.metadata,
        (entity, value) => entity.copyWith(metadata: value as SessionMeta),
      ),
      Field<SessionSnapshot, Object?>(
        'cookies',
        (entity) => entity.cookies,
        (entity, value) =>
            entity.copyWith(cookies: value as List<CookieRecord>),
      ),
      Field<SessionSnapshot, Object?>(
        'partitions',
        (entity) => entity.partitions,
        (entity, value) =>
            entity.copyWith(partitions: value as List<StoragePartition>),
      ),
      Field<SessionSnapshot, Object?>(
        'credentials',
        (entity) => entity.credentials,
        (entity, value) =>
            entity.copyWith(credentials: value as Map<String, String>),
      ),
    ];
  }

  Map<String, Object?> toWire(SessionSnapshot entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<SessionSnapshot> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return SessionSnapshot.fromWire(raw, mode: mode);
  }

  Field<SessionSnapshot, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }
}
