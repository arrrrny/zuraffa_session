// dart format width=80
part of 'portable_session.dart';

// ignore_for_file: type=lint
final class PortableSession
    implements ZorphyEntityBase<String>, ZorphyBoundedWireEncodable {
  PortableSession.fromTrusted({
    required this.id,
    required this.name,
    required this.origin,
    required this.createdAt,
    required this.updatedAt,
    required List<CookieEntry> cookies,
    required List<StorageEntry> storage,
  }) : cookies = List<CookieEntry>.unmodifiable(cookies),
       storage = List<StorageEntry>.unmodifiable(storage);

  final String id;

  final String name;

  final String origin;

  final int createdAt;

  final int updatedAt;

  final List<CookieEntry> cookies;

  final List<StorageEntry> storage;

  static const PortableSessionLenses lenses = PortableSessionLenses();

  static const ZorphySingleKeyDescriptor<PortableSession> descriptor =
      _PortableSessionDescriptor._();

  static const String idPointer = '/id';

  static const String namePointer = '/name';

  static const String originPointer = '/origin';

  static const String createdAtPointer = '/createdAt';

  static const String updatedAtPointer = '/updatedAt';

  static const String cookiesPointer = '/cookies';

  static const String storagePointer = '/storage';

  PortableSessionCopyWith get copyWith => _PortableSessionCopyWith(this);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PortableSession &&
        this.id == other.id &&
        this.name == other.name &&
        this.origin == other.origin &&
        this.createdAt == other.createdAt &&
        this.updatedAt == other.updatedAt &&
        ZorphyCollections.equals(this.cookies, other.cookies) &&
        ZorphyCollections.equals(this.storage, other.storage);
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    origin,
    createdAt,
    updatedAt,
    ZorphyCollections.hash(cookies),
    ZorphyCollections.hash(storage),
  ]);

  @override
  String toString() =>
      'PortableSession(id: ${id}, name: ${name}, origin: ${origin}, createdAt: ${createdAt}, updatedAt: ${updatedAt}, cookies: ${cookies}, storage: ${storage})';

  String get principalKey => id;

  static ZorphyBoundaryResult<PortableSession> fromWire(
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
      return BoundaryErr<PortableSession>(
        targetType: 'PortableSession',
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
          'name',
          'origin',
          'createdAt',
          'updatedAt',
          'cookies',
          'storage',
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
    final Object? raw_name = rawMap['name'];
    final String? _name = _boundaryAs<String>(
      raw_name,
      namePointer,
      violations,
    );
    final Object? raw_origin = rawMap['origin'];
    final String? _origin = _boundaryAs<String>(
      raw_origin,
      originPointer,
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
    final Object? raw_cookies = rawMap['cookies'];
    List<CookieEntry>? _cookies;
    final list_cookies = _boundaryList(raw_cookies, cookiesPointer, violations);
    if (list_cookies != null) {
      final decoded_cookies = <CookieEntry>[];
      for (var i = 0; i < list_cookies.length; i++) {
        final path_cookies = cookiesPointer + '[$i]';
        final element_cookies = _boundaryObject(
          list_cookies[i],
          path_cookies,
          violations,
        );
        if (element_cookies != null) {
          CookieEntry.fromWire(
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
    final Object? raw_storage = rawMap['storage'];
    List<StorageEntry>? _storage;
    final list_storage = _boundaryList(raw_storage, storagePointer, violations);
    if (list_storage != null) {
      final decoded_storage = <StorageEntry>[];
      for (var i = 0; i < list_storage.length; i++) {
        final path_storage = storagePointer + '[$i]';
        final element_storage = _boundaryObject(
          list_storage[i],
          path_storage,
          violations,
        );
        if (element_storage != null) {
          StorageEntry.fromWire(
            element_storage,
            mode: mode,
            depth: depth + 1,
            maxDepth: maxDepth,
          ).fold(
            (value) => decoded_storage.add(value),
            (error) => violations.addAll(
              _boundaryPrefix(error.violations, path_storage),
            ),
          );
        }
      }
      _storage = decoded_storage;
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<PortableSession>(
        targetType: 'PortableSession',
        violations: violations,
      );
    }
    return BoundaryOk<PortableSession>(
      PortableSession.fromTrusted(
        id: _id!,
        name: _name!,
        origin: _origin!,
        createdAt: _createdAt!,
        updatedAt: _updatedAt!,
        cookies: _cookies!,
        storage: _storage!,
      ),
    );
  }

  Map<String, Object?> toWire({int depth = 0, int maxDepth = 64}) {
    if (depth > maxDepth) {
      throw StateError(
        'max_depth_exceeded: depth $depth > maxDepth $maxDepth while encoding PortableSession',
      );
    }
    final map = <String, Object?>{};
    map['id'] = this.id;
    map['name'] = this.name;
    map['origin'] = this.origin;
    map['createdAt'] = this.createdAt;
    map['updatedAt'] = this.updatedAt;
    map['cookies'] = this.cookies
        .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
        .toList();
    map['storage'] = this.storage
        .map((e) => e.toWire(depth: depth + 1, maxDepth: maxDepth))
        .toList();
    return map;
  }

  static ZorphyBoundaryResult<PortableSession> fromJson(
    Map<String, dynamic> json,
  ) {
    return PortableSession.fromWire(json);
  }

  Map<String, dynamic> toJson() {
    return toWire();
  }

  /// Resolves a JSON Pointer into a [ZorphyLens] over [PortableSession].
  ///
  /// One switch step per segment, so a pointer costs O(depth)
  /// — no regex, no mirrors, no reflective lookup.
  ///
  /// A pointer this node does not carry answers `null`.
  static ZorphyLens<PortableSession, Object?>? resolvePath(String pointer) {
    return switch (pointer) {
      idPointer => ZorphyLens<PortableSession, Object?>(
        path: idPointer,
        get: (root) => root.id,
        set: (root, value) => root.copyWith(id: value as String),
      ),
      namePointer => ZorphyLens<PortableSession, Object?>(
        path: namePointer,
        get: (root) => root.name,
        set: (root, value) => root.copyWith(name: value as String),
      ),
      originPointer => ZorphyLens<PortableSession, Object?>(
        path: originPointer,
        get: (root) => root.origin,
        set: (root, value) => root.copyWith(origin: value as String),
      ),
      createdAtPointer => ZorphyLens<PortableSession, Object?>(
        path: createdAtPointer,
        get: (root) => root.createdAt,
        set: (root, value) => root.copyWith(createdAt: value as int),
      ),
      updatedAtPointer => ZorphyLens<PortableSession, Object?>(
        path: updatedAtPointer,
        get: (root) => root.updatedAt,
        set: (root, value) => root.copyWith(updatedAt: value as int),
      ),
      cookiesPointer => ZorphyLens<PortableSession, Object?>(
        path: cookiesPointer,
        get: (root) => root.cookies,
        set: (root, value) =>
            root.copyWith(cookies: value as List<CookieEntry>),
      ),
      storagePointer => ZorphyLens<PortableSession, Object?>(
        path: storagePointer,
        get: (root) => root.storage,
        set: (root, value) =>
            root.copyWith(storage: value as List<StorageEntry>),
      ),
      _ => null,
    };
  }
}

abstract interface class PortableSessionCopyWith {
  PortableSession call({
    String? id,
    String? name,
    String? origin,
    int? createdAt,
    int? updatedAt,
    List<CookieEntry>? cookies,
    List<StorageEntry>? storage,
  });
}

final class _PortableSessionCopyWith implements PortableSessionCopyWith {
  const _PortableSessionCopyWith(this._value);

  final PortableSession _value;

  @override
  PortableSession call({
    Object? id,
    Object? name,
    Object? origin,
    Object? createdAt,
    Object? updatedAt,
    Object? cookies,
    Object? storage,
  }) {
    _value;
    return PortableSession.fromTrusted(
      id: id == null ? _value.id : id as String,
      name: name == null ? _value.name : name as String,
      origin: origin == null ? _value.origin : origin as String,
      createdAt: createdAt == null ? _value.createdAt : createdAt as int,
      updatedAt: updatedAt == null ? _value.updatedAt : updatedAt as int,
      cookies: cookies == null ? _value.cookies : cookies as List<CookieEntry>,
      storage: storage == null ? _value.storage : storage as List<StorageEntry>,
    );
  }
}

final class PortableSessionPatch implements ZorphyPatch<PortableSession> {
  PortableSessionPatch({
    PatchValue<String> id = const PatchValue.unchanged(),
    PatchValue<String> name = const PatchValue.unchanged(),
    PatchValue<String> origin = const PatchValue.unchanged(),
    PatchValue<int> createdAt = const PatchValue.unchanged(),
    PatchValue<int> updatedAt = const PatchValue.unchanged(),
    PatchValue<List<CookieEntry>> cookies = const PatchValue.unchanged(),
    PatchValue<List<StorageEntry>> storage = const PatchValue.unchanged(),
  }) : id = id,
       name = name,
       origin = origin,
       createdAt = createdAt,
       updatedAt = updatedAt,
       cookies = cookies,
       storage = storage;

  final PatchValue<String> id;

  final PatchValue<String> name;

  final PatchValue<String> origin;

  final PatchValue<int> createdAt;

  final PatchValue<int> updatedAt;

  final PatchValue<List<CookieEntry>> cookies;

  final PatchValue<List<StorageEntry>> storage;

  PortableSessionPatch withId(String value) {
    return PortableSessionPatch(
      id: PatchValue.set(value),
      name: this.name,
      origin: this.origin,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      cookies: this.cookies,
      storage: this.storage,
    );
  }

  PortableSessionPatch withName(String value) {
    return PortableSessionPatch(
      id: this.id,
      name: PatchValue.set(value),
      origin: this.origin,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      cookies: this.cookies,
      storage: this.storage,
    );
  }

  PortableSessionPatch withOrigin(String value) {
    return PortableSessionPatch(
      id: this.id,
      name: this.name,
      origin: PatchValue.set(value),
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      cookies: this.cookies,
      storage: this.storage,
    );
  }

  PortableSessionPatch withCreatedAt(int value) {
    return PortableSessionPatch(
      id: this.id,
      name: this.name,
      origin: this.origin,
      createdAt: PatchValue.set(value),
      updatedAt: this.updatedAt,
      cookies: this.cookies,
      storage: this.storage,
    );
  }

  PortableSessionPatch withUpdatedAt(int value) {
    return PortableSessionPatch(
      id: this.id,
      name: this.name,
      origin: this.origin,
      createdAt: this.createdAt,
      updatedAt: PatchValue.set(value),
      cookies: this.cookies,
      storage: this.storage,
    );
  }

  PortableSessionPatch withCookies(List<CookieEntry> value) {
    return PortableSessionPatch(
      id: this.id,
      name: this.name,
      origin: this.origin,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      cookies: PatchValue.set(value),
      storage: this.storage,
    );
  }

  PortableSessionPatch withStorage(List<StorageEntry> value) {
    return PortableSessionPatch(
      id: this.id,
      name: this.name,
      origin: this.origin,
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      cookies: this.cookies,
      storage: PatchValue.set(value),
    );
  }

  @override
  bool get isEmpty {
    return id.isUnchanged &&
        name.isUnchanged &&
        origin.isUnchanged &&
        createdAt.isUnchanged &&
        updatedAt.isUnchanged &&
        cookies.isUnchanged &&
        storage.isUnchanged;
  }

  @override
  bool get isNotEmpty {
    return !isEmpty;
  }

  @override
  Set<String> get changedPaths {
    final paths = <String>{};
    for (final pointer in this.id.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.idPointer
            : '${PortableSession.idPointer}$pointer',
      );
    }
    for (final pointer in this.name.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.namePointer
            : '${PortableSession.namePointer}$pointer',
      );
    }
    for (final pointer in this.origin.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.originPointer
            : '${PortableSession.originPointer}$pointer',
      );
    }
    for (final pointer in this.createdAt.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.createdAtPointer
            : '${PortableSession.createdAtPointer}$pointer',
      );
    }
    for (final pointer in this.updatedAt.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.updatedAtPointer
            : '${PortableSession.updatedAtPointer}$pointer',
      );
    }
    for (final pointer in this.cookies.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.cookiesPointer
            : '${PortableSession.cookiesPointer}$pointer',
      );
    }
    for (final pointer in this.storage.changedPaths) {
      paths.add(
        pointer.isEmpty
            ? PortableSession.storagePointer
            : '${PortableSession.storagePointer}$pointer',
      );
    }
    return paths;
  }

  @override
  PortableSession apply(covariant PortableSession target) {
    if (isEmpty) return target;
    return target.copyWith(
      id: this.id.isUnchanged ? target.id : this.id.valueOrNull,
      name: this.name.isUnchanged ? target.name : this.name.valueOrNull,
      origin: this.origin.isUnchanged ? target.origin : this.origin.valueOrNull,
      createdAt: this.createdAt.isUnchanged
          ? target.createdAt
          : this.createdAt.valueOrNull,
      updatedAt: this.updatedAt.isUnchanged
          ? target.updatedAt
          : this.updatedAt.valueOrNull,
      cookies: this.cookies.isUnchanged
          ? target.cookies
          : this.cookies.valueOrNull,
      storage: this.storage.isUnchanged
          ? target.storage
          : this.storage.valueOrNull,
    );
  }

  @override
  PortableSessionPatch compose(ZorphyPatch<PortableSession> next) {
    if (next.isEmpty) return this;
    if (next is! PortableSessionPatch) {
      throw ArgumentError.value(
        next,
        'next',
        'PortableSessionPatch cannot compose ${next.runtimeType}',
      );
    }
    if (isEmpty) return next;
    return PortableSessionPatch(
      id: next.id.isUnchanged ? this.id : next.id,
      name: next.name.isUnchanged ? this.name : next.name,
      origin: next.origin.isUnchanged ? this.origin : next.origin,
      createdAt: next.createdAt.isUnchanged ? this.createdAt : next.createdAt,
      updatedAt: next.updatedAt.isUnchanged ? this.updatedAt : next.updatedAt,
      cookies: next.cookies.isUnchanged ? this.cookies : next.cookies,
      storage: next.storage.isUnchanged ? this.storage : next.storage,
    );
  }

  @override
  PortableSessionPatch invert(PortableSession before) {
    return PortableSessionPatch(
      id: this.id.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.id),
      name: this.name.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.name),
      origin: this.origin.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.origin),
      createdAt: this.createdAt.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.createdAt),
      updatedAt: this.updatedAt.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.updatedAt),
      cookies: this.cookies.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.cookies),
      storage: this.storage.isUnchanged
          ? const PatchValue.unchanged()
          : PatchValue.set(before.storage),
    );
  }

  @override
  Map<String, Object?> toWire() {
    final wire = <String, Object?>{};
    if (this.id.isSet) wire['id'] = this.id.valueOrNull;
    if (this.name.isSet) wire['name'] = this.name.valueOrNull;
    if (this.origin.isSet) wire['origin'] = this.origin.valueOrNull;
    if (this.createdAt.isSet) wire['createdAt'] = this.createdAt.valueOrNull;
    if (this.updatedAt.isSet) wire['updatedAt'] = this.updatedAt.valueOrNull;
    if (this.cookies.isSet)
      wire['cookies'] = this.cookies.valueOrNull
          ?.map((element) => element.toWire())
          .toList();
    if (this.storage.isSet)
      wire['storage'] = this.storage.valueOrNull
          ?.map((element) => element.toWire())
          .toList();
    return wire;
  }

  Map<String, Object?> toEnvelope({Object? principalKey}) {
    return <String, Object?>{
      'entityType': 'PortableSession',
      'patchKind': 'PortableSession',
      'principalKey': principalKey,
      'ops': toWire(),
    };
  }

  static PortableSessionPatch diff(
    PortableSession previous,
    PortableSession next,
  ) {
    if (identical(previous, next)) return PortableSessionPatch();
    final patch_id = previous.id != next.id
        ? PatchValue<String>.set(next.id)
        : const PatchValue<String>.unchanged();
    final patch_name = previous.name != next.name
        ? PatchValue<String>.set(next.name)
        : const PatchValue<String>.unchanged();
    final patch_origin = previous.origin != next.origin
        ? PatchValue<String>.set(next.origin)
        : const PatchValue<String>.unchanged();
    final patch_createdAt = previous.createdAt != next.createdAt
        ? PatchValue<int>.set(next.createdAt)
        : const PatchValue<int>.unchanged();
    final patch_updatedAt = previous.updatedAt != next.updatedAt
        ? PatchValue<int>.set(next.updatedAt)
        : const PatchValue<int>.unchanged();
    final patch_cookies =
        !zorphyCollectionEquals(previous.cookies, next.cookies)
        ? PatchValue<List<CookieEntry>>.set(next.cookies)
        : const PatchValue<List<CookieEntry>>.unchanged();
    final patch_storage =
        !zorphyCollectionEquals(previous.storage, next.storage)
        ? PatchValue<List<StorageEntry>>.set(next.storage)
        : const PatchValue<List<StorageEntry>>.unchanged();
    return PortableSessionPatch(
      id: patch_id,
      name: patch_name,
      origin: patch_origin,
      createdAt: patch_createdAt,
      updatedAt: patch_updatedAt,
      cookies: patch_cookies,
      storage: patch_storage,
    );
  }

  static ZorphyBoundaryResult<PortableSessionPatch> fromWire(
    Map<String, Object?> raw,
  ) {
    final violations = <FieldViolation>[];
    final ops = ZorphyPatchWire.opsOf(raw, '', violations);
    final prefix = ZorphyPatchWire.opsPathOf(raw);
    PatchValue<String>? idValue;
    if (ops != null && ops.containsKey('id')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['id'],
        '$prefix/id',
        violations,
      );
      idValue = (() {
        final idDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/id',
          violations,
        );
        return idDecoded == null ? null : PatchValue<String>.set(idDecoded);
      })();
    }
    PatchValue<String>? nameValue;
    if (ops != null && ops.containsKey('name')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['name'],
        '$prefix/name',
        violations,
      );
      nameValue = (() {
        final nameDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/name',
          violations,
        );
        return nameDecoded == null ? null : PatchValue<String>.set(nameDecoded);
      })();
    }
    PatchValue<String>? originValue;
    if (ops != null && ops.containsKey('origin')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['origin'],
        '$prefix/origin',
        violations,
      );
      originValue = (() {
        final originDecoded = ZorphyPatchWire.as<String>(
          rawValue,
          '$prefix/origin',
          violations,
        );
        return originDecoded == null
            ? null
            : PatchValue<String>.set(originDecoded);
      })();
    }
    PatchValue<int>? createdAtValue;
    if (ops != null && ops.containsKey('createdAt')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['createdAt'],
        '$prefix/createdAt',
        violations,
      );
      createdAtValue = (() {
        final createdAtDecoded = ZorphyPatchWire.as<int>(
          rawValue,
          '$prefix/createdAt',
          violations,
        );
        return createdAtDecoded == null
            ? null
            : PatchValue<int>.set(createdAtDecoded);
      })();
    }
    PatchValue<int>? updatedAtValue;
    if (ops != null && ops.containsKey('updatedAt')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['updatedAt'],
        '$prefix/updatedAt',
        violations,
      );
      updatedAtValue = (() {
        final updatedAtDecoded = ZorphyPatchWire.as<int>(
          rawValue,
          '$prefix/updatedAt',
          violations,
        );
        return updatedAtDecoded == null
            ? null
            : PatchValue<int>.set(updatedAtDecoded);
      })();
    }
    PatchValue<List<CookieEntry>>? cookiesValue;
    if (ops != null && ops.containsKey('cookies')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['cookies'],
        '$prefix/cookies',
        violations,
      );
      cookiesValue = (() {
        final cookiesDecoded = ZorphyPatchWire.listValue<CookieEntry>(
          rawValue,
          '$prefix/cookies',
          violations,
          (element, elementPath, violations) => (() {
            final map = ZorphyPatchWire.asObject(
              element,
              elementPath,
              violations,
            );
            return map == null
                ? null
                : CookieEntry.fromWire(map)
                      .fold<CookieEntry?>((decoded) => decoded, (error) {
                        violations.addAll(
                          ZorphyPatchWire.prefix(error.violations, elementPath),
                        );
                        return null;
                      });
          })(),
        );
        return cookiesDecoded == null
            ? null
            : PatchValue<List<CookieEntry>>.set(cookiesDecoded);
      })();
    }
    PatchValue<List<StorageEntry>>? storageValue;
    if (ops != null && ops.containsKey('storage')) {
      final Object? rawValue = ZorphyPatchWire.fieldValue(
        ops['storage'],
        '$prefix/storage',
        violations,
      );
      storageValue = (() {
        final storageDecoded = ZorphyPatchWire.listValue<StorageEntry>(
          rawValue,
          '$prefix/storage',
          violations,
          (element, elementPath, violations) => (() {
            final map = ZorphyPatchWire.asObject(
              element,
              elementPath,
              violations,
            );
            return map == null
                ? null
                : StorageEntry.fromWire(map)
                      .fold<StorageEntry?>((decoded) => decoded, (error) {
                        violations.addAll(
                          ZorphyPatchWire.prefix(error.violations, elementPath),
                        );
                        return null;
                      });
          })(),
        );
        return storageDecoded == null
            ? null
            : PatchValue<List<StorageEntry>>.set(storageDecoded);
      })();
    }
    if (violations.isNotEmpty) {
      return BoundaryErr<PortableSessionPatch>(
        targetType: 'PortableSessionPatch',
        violations: violations,
      );
    }
    return BoundaryOk<PortableSessionPatch>(
      PortableSessionPatch(
        id: idValue ?? const PatchValue<String>.unchanged(),
        name: nameValue ?? const PatchValue<String>.unchanged(),
        origin: originValue ?? const PatchValue<String>.unchanged(),
        createdAt: createdAtValue ?? const PatchValue<int>.unchanged(),
        updatedAt: updatedAtValue ?? const PatchValue<int>.unchanged(),
        cookies:
            cookiesValue ?? const PatchValue<List<CookieEntry>>.unchanged(),
        storage:
            storageValue ?? const PatchValue<List<StorageEntry>>.unchanged(),
      ),
    );
  }
}

class PortableSessionMockData {
  PortableSessionMockData._();

  static PortableSession single({int seed = 0, int depth = 0}) {
    if (depth > 8) {
      throw UnsupportedError(
        'PortableSessionMockData cannot seed a cyclic contract graph: the nested chain is deeper than 8 levels',
      );
    }
    return PortableSession.fromTrusted(
      id: 'id-${seed}',
      name: 'name-${seed}',
      origin: 'origin-${seed}',
      createdAt: seed % 97 + 299,
      updatedAt: seed % 97 + 334,
      cookies: [?CookieEntryMockData.maybeSingle(seed: seed, depth: depth + 1)],
      storage: [
        ?StorageEntryMockData.maybeSingle(seed: seed, depth: depth + 1),
      ],
    );
  }

  static PortableSession? maybeSingle({int seed = 0, int depth = 0}) {
    try {
      return single(seed: seed, depth: depth);
    } on UnsupportedError {
      return null;
    }
  }

  static List<PortableSession> list({int count = 10}) {
    return List<PortableSession>.generate(
      count,
      (index) => single(seed: index),
    );
  }

  static PortableSessionPatch samplePatch() {
    var patch = PortableSessionPatch();
    patch = patch.withId('id-${0}');
    patch = patch.withName('name-${0}');
    patch = patch.withOrigin('origin-${0}');
    patch = patch.withCreatedAt(0 % 97 + 299);
    patch = patch.withUpdatedAt(0 % 97 + 334);
    return patch;
  }
}

class PortableSessionWireFixtures {
  PortableSessionWireFixtures._();

  static Map<String, Object?> validMap({int seed = 0}) {
    return PortableSessionMockData.single(seed: seed).toWire();
  }

  static List<Map<String, Object?>> corruptMaps() {
    final base = validMap();
    final maps = <Map<String, Object?>>[];
    maps.add(Map<String, Object?>.of(base)..remove('id'));
    maps.add(Map<String, Object?>.of(base)..['id'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('name'));
    maps.add(Map<String, Object?>.of(base)..['name'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('origin'));
    maps.add(Map<String, Object?>.of(base)..['origin'] = 12345);
    maps.add(Map<String, Object?>.of(base)..remove('createdAt'));
    maps.add(Map<String, Object?>.of(base)..['createdAt'] = 'not-an-int');
    maps.add(Map<String, Object?>.of(base)..remove('updatedAt'));
    maps.add(Map<String, Object?>.of(base)..['updatedAt'] = 'not-an-int');
    maps.add(Map<String, Object?>.of(base)..remove('cookies'));
    maps.add(Map<String, Object?>.of(base)..['cookies'] = 'not-a-list');
    maps.add(Map<String, Object?>.of(base)..remove('storage'));
    maps.add(Map<String, Object?>.of(base)..['storage'] = 'not-a-list');
    return maps;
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

/// Typed lenses over [PortableSession] — one per writable field.
///
/// Compose with `then` to reach a nested value:
/// `PortableSession.lenses.<field>.then(<Nested>.lenses.<leaf>)`.
final class PortableSessionLenses {
  const PortableSessionLenses();

  ZorphyLens<PortableSession, String> get id =>
      const ZorphyLens<PortableSession, String>(
        path: PortableSession.idPointer,
        get: _getId,
        set: _setId,
      );

  static String _getId(PortableSession root) => root.id;

  static PortableSession _setId(PortableSession root, String value) =>
      root.copyWith(id: value);

  ZorphyLens<PortableSession, String> get name =>
      const ZorphyLens<PortableSession, String>(
        path: PortableSession.namePointer,
        get: _getName,
        set: _setName,
      );

  static String _getName(PortableSession root) => root.name;

  static PortableSession _setName(PortableSession root, String value) =>
      root.copyWith(name: value);

  ZorphyLens<PortableSession, String> get origin =>
      const ZorphyLens<PortableSession, String>(
        path: PortableSession.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static String _getOrigin(PortableSession root) => root.origin;

  static PortableSession _setOrigin(PortableSession root, String value) =>
      root.copyWith(origin: value);

  ZorphyLens<PortableSession, int> get createdAt =>
      const ZorphyLens<PortableSession, int>(
        path: PortableSession.createdAtPointer,
        get: _getCreatedAt,
        set: _setCreatedAt,
      );

  static int _getCreatedAt(PortableSession root) => root.createdAt;

  static PortableSession _setCreatedAt(PortableSession root, int value) =>
      root.copyWith(createdAt: value);

  ZorphyLens<PortableSession, int> get updatedAt =>
      const ZorphyLens<PortableSession, int>(
        path: PortableSession.updatedAtPointer,
        get: _getUpdatedAt,
        set: _setUpdatedAt,
      );

  static int _getUpdatedAt(PortableSession root) => root.updatedAt;

  static PortableSession _setUpdatedAt(PortableSession root, int value) =>
      root.copyWith(updatedAt: value);

  ZorphyLens<PortableSession, List<CookieEntry>> get cookies =>
      const ZorphyLens<PortableSession, List<CookieEntry>>(
        path: PortableSession.cookiesPointer,
        get: _getCookies,
        set: _setCookies,
      );

  static List<CookieEntry> _getCookies(PortableSession root) => root.cookies;

  static PortableSession _setCookies(
    PortableSession root,
    List<CookieEntry> value,
  ) => root.copyWith(cookies: value);

  ZorphyLens<PortableSession, List<StorageEntry>> get storage =>
      const ZorphyLens<PortableSession, List<StorageEntry>>(
        path: PortableSession.storagePointer,
        get: _getStorage,
        set: _setStorage,
      );

  static List<StorageEntry> _getStorage(PortableSession root) => root.storage;

  static PortableSession _setStorage(
    PortableSession root,
    List<StorageEntry> value,
  ) => root.copyWith(storage: value);
}

/// Typed field descriptors over [PortableSession] — one
/// `ZorphyField` per payload field, inherited fields
/// included (issue #247).
///
/// Query with the predicate methods, sort with `asc` /
/// `desc`, resolve wire pointers through
/// `PortableSessionFields.all`.
abstract final class PortableSessionFields {
  static const ZorphyField<PortableSession, String> id =
      ZorphyField<PortableSession, String>(
        name: 'id',
        jsonKey: 'id',
        pointer: PortableSession.idPointer,
        get: _getId,
        set: _setId,
      );

  static const ZorphyField<PortableSession, String> name =
      ZorphyField<PortableSession, String>(
        name: 'name',
        jsonKey: 'name',
        pointer: PortableSession.namePointer,
        get: _getName,
        set: _setName,
      );

  static const ZorphyField<PortableSession, String> origin =
      ZorphyField<PortableSession, String>(
        name: 'origin',
        jsonKey: 'origin',
        pointer: PortableSession.originPointer,
        get: _getOrigin,
        set: _setOrigin,
      );

  static const ZorphyField<PortableSession, int> createdAt =
      ZorphyField<PortableSession, int>(
        name: 'createdAt',
        jsonKey: 'createdAt',
        pointer: PortableSession.createdAtPointer,
        get: _getCreatedAt,
        set: _setCreatedAt,
      );

  static const ZorphyField<PortableSession, int> updatedAt =
      ZorphyField<PortableSession, int>(
        name: 'updatedAt',
        jsonKey: 'updatedAt',
        pointer: PortableSession.updatedAtPointer,
        get: _getUpdatedAt,
        set: _setUpdatedAt,
      );

  static const ZorphyField<PortableSession, List<CookieEntry>> cookies =
      ZorphyField<PortableSession, List<CookieEntry>>(
        name: 'cookies',
        jsonKey: 'cookies',
        pointer: PortableSession.cookiesPointer,
        get: _getCookies,
        set: _setCookies,
      );

  static const ZorphyField<PortableSession, List<StorageEntry>> storage =
      ZorphyField<PortableSession, List<StorageEntry>>(
        name: 'storage',
        jsonKey: 'storage',
        pointer: PortableSession.storagePointer,
        get: _getStorage,
        set: _setStorage,
      );

  static final List<ZorphyField<PortableSession, Object?>> all =
      List.unmodifiable([
        id.asObject,
        name.asObject,
        origin.asObject,
        createdAt.asObject,
        updatedAt.asObject,
        cookies.asObject,
        storage.asObject,
      ]);

  static String _getId(PortableSession root) => root.id;

  static PortableSession _setId(PortableSession root, String value) =>
      root.copyWith(id: value);

  static String _getName(PortableSession root) => root.name;

  static PortableSession _setName(PortableSession root, String value) =>
      root.copyWith(name: value);

  static String _getOrigin(PortableSession root) => root.origin;

  static PortableSession _setOrigin(PortableSession root, String value) =>
      root.copyWith(origin: value);

  static int _getCreatedAt(PortableSession root) => root.createdAt;

  static PortableSession _setCreatedAt(PortableSession root, int value) =>
      root.copyWith(createdAt: value);

  static int _getUpdatedAt(PortableSession root) => root.updatedAt;

  static PortableSession _setUpdatedAt(PortableSession root, int value) =>
      root.copyWith(updatedAt: value);

  static List<CookieEntry> _getCookies(PortableSession root) => root.cookies;

  static PortableSession _setCookies(
    PortableSession root,
    List<CookieEntry> value,
  ) => root.copyWith(cookies: value);

  static List<StorageEntry> _getStorage(PortableSession root) => root.storage;

  static PortableSession _setStorage(
    PortableSession root,
    List<StorageEntry> value,
  ) => root.copyWith(storage: value);
}

/// The reflection-free descriptor for [PortableSession] (issue #251).
final class _PortableSessionDescriptor
    implements
        ZorphySingleKeyDescriptor<PortableSession>,
        ZorphyPatchWireDecodable<PortableSession>,
        ZorphyKeyMapDigestible<PortableSession>,
        ZorphySingleKeyDigestible<PortableSession> {
  const _PortableSessionDescriptor._();

  String get typeName {
    return 'PortableSession';
  }

  int get schemaVersion {
    return 1;
  }

  Map<String, Object?> Function(Map<String, Object?> raw, int fromVersion)?
  get migrateWire {
    return null;
  }

  List<Field<PortableSession, Object?>> get principalKeyFields {
    return [
      Field<PortableSession, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
    ];
  }

  Field<PortableSession, Object?> get principalKeyField {
    return principalKeyFields.single;
  }

  Map<String, Object?> encodeKey(PortableSession entity) {
    return <String, Object?>{'id': entity.id};
  }

  ZorphyBoundaryResult<void> validateKey(PortableSession entity) {
    final violations = <FieldViolation>[];
    if (violations.isEmpty) return const BoundaryOk<void>(null);
    return BoundaryErr<void>(
      targetType: 'PortableSession',
      violations: List<FieldViolation>.unmodifiable(violations),
    );
  }

  String keyDigest(PortableSession entity) {
    return _keySegment('id', entity.id);
  }

  static String _keySegment(String field, Object? value) {
    final text = value == null ? '' : value.toString();
    final tag = value == null ? '~' : '=';
    return '${field.length}:$field^@$tag${text.length}:$text|';
  }

  String keyDigestOf(Object key) {
    if (key is! String) {
      throw ArgumentError.value(key, 'id', 'expected String');
    }
    return _keySegment('id', key);
  }

  Object? keyComponent(PortableSession entity, String field) {
    switch (field) {
      case 'id':
        return entity.id;
    }
    return null;
  }

  ZorphyBoundaryResult<String> decodeKey(Map<String, Object?> key) {
    final violations = <FieldViolation>[];
    final c0 = key['id'];
    if (c0 is! String) {
      violations.add(
        FieldViolation(
          path: PortableSession.idPointer,
          expected: 'String',
          actual: c0 == null ? 'null' : c0.runtimeType.toString(),
          code: c0 == null ? 'missing_principal_key' : 'invalid_principal_key',
        ),
      );
    }
    if (violations.isNotEmpty) {
      return BoundaryErr(
        targetType: 'PortableSession',
        violations: List<FieldViolation>.unmodifiable(violations),
      );
    }
    return BoundaryOk(c0 as String);
  }

  List<Field<PortableSession, Object?>> get fields {
    return [
      Field<PortableSession, Object?>(
        'id',
        (entity) => entity.id,
        (entity, value) => entity.copyWith(id: value as String),
      ),
      Field<PortableSession, Object?>(
        'name',
        (entity) => entity.name,
        (entity, value) => entity.copyWith(name: value as String),
      ),
      Field<PortableSession, Object?>(
        'origin',
        (entity) => entity.origin,
        (entity, value) => entity.copyWith(origin: value as String),
      ),
      Field<PortableSession, Object?>(
        'createdAt',
        (entity) => entity.createdAt,
        (entity, value) => entity.copyWith(createdAt: value as int),
      ),
      Field<PortableSession, Object?>(
        'updatedAt',
        (entity) => entity.updatedAt,
        (entity, value) => entity.copyWith(updatedAt: value as int),
      ),
      Field<PortableSession, Object?>(
        'cookies',
        (entity) => entity.cookies,
        (entity, value) => entity.copyWith(cookies: value as List<CookieEntry>),
      ),
      Field<PortableSession, Object?>(
        'storage',
        (entity) => entity.storage,
        (entity, value) =>
            entity.copyWith(storage: value as List<StorageEntry>),
      ),
    ];
  }

  List<ZorphyIndex<PortableSession>> get indexes {
    return const <ZorphyIndex<PortableSession>>[];
  }

  ZorphyPatch<PortableSession> diff(
    PortableSession previous,
    PortableSession next,
  ) {
    return PortableSessionPatch.diff(previous, next);
  }

  PortableSession applyPatch(
    PortableSession entity,
    ZorphyPatch<PortableSession> patch,
  ) {
    return patch.apply(entity);
  }

  Map<String, Object?> toWire(PortableSession entity) {
    return entity.toWire();
  }

  ZorphyBoundaryResult<PortableSession> fromWire(
    Map<String, Object?> raw, {
    ZorphyWireMode mode = ZorphyWireMode.tolerant,
  }) {
    return PortableSession.fromWire(raw, mode: mode);
  }

  ZorphyBoundaryResult<ZorphyPatch<PortableSession>> patchFromWire(
    Map<String, Object?> raw,
  ) {
    return PortableSessionPatch.fromWire(raw)
        .fold<ZorphyBoundaryResult<ZorphyPatch<PortableSession>>>(
          (value) => BoundaryOk<ZorphyPatch<PortableSession>>(value),
          (error) => BoundaryErr<ZorphyPatch<PortableSession>>(
            targetType: error.targetType,
            violations: error.violations,
          ),
        );
  }

  ZorphyBoundaryResult<String> keyDigestFromMap(Map<String, Object?> key) {
    final decoded = decodeKey(key);
    return decoded.fold<ZorphyBoundaryResult<String>>(
      (value) => BoundaryOk<String>(_keySegment('id', value)),
      (error) => BoundaryErr<String>(
        targetType: error.targetType,
        violations: error.violations,
      ),
    );
  }

  Object principalKeyOf(PortableSession entity) {
    return entity.id;
  }

  Field<PortableSession, Object?>? fieldByPath(String jsonPointer) {
    final name = jsonPointer.startsWith('/')
        ? jsonPointer.substring(1)
        : jsonPointer;
    for (final field in fields) {
      if (field.name == name) return field;
    }
    return null;
  }

  Set<String> conflictingPaths(
    ZorphyPatch<PortableSession> a,
    ZorphyPatch<PortableSession> b,
  ) {
    final mine = a.toWire().keys.toSet();
    final theirs = b.toWire().keys.toSet();
    return <String>{for (final key in mine.intersection(theirs)) '/$key'};
  }

  ZorphyPatch<PortableSession> composePatches(
    ZorphyPatch<PortableSession> base,
    ZorphyPatch<PortableSession> next,
  ) {
    return base.compose(next);
  }
}
