import 'dart:convert';
import 'dart:io';

import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

void _expect(bool condition, String message) {
  if (!condition) {
    throw _CheckFailure(message);
  }
}

void _expectThrows<T extends Object>(void Function() action, String message) {
  try {
    action();
  } on T {
    return;
  } catch (error) {
    throw _CheckFailure(
      '$message (expected $T, got ${error.runtimeType}: $error)',
    );
  }
  throw _CheckFailure('$message (expected $T, nothing thrown)');
}

final class _CheckFailure implements Exception {
  _CheckFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

Future<void> main() async {
  final results = <String>[];
  try {
    _runReq01();
    results.add('[PASS] REQ-01: Domain Entities & Companions');

    _runReq02();
    results.add('[PASS] REQ-02: Validation Layer');

    _runReq03();
    results.add('[PASS] REQ-03: Transport Artifact Codec');

    await _runReq04();
    results.add(
      '[WORKAROUND arrrrny/zuraffa_session#27] REQ-04: File Store, Manager & Use Cases',
    );

    await _runReq05();
    results.add('[PASS] REQ-05: Module & Scope DI');

    _runReq06();
    results.add('[PASS] REQ-06: v8 Metadata, Material & Telemetry');

    await _runReq07();
    results.add('[PASS] REQ-07: v8 Secure Stores & Service');

    await _runReq08();
    results.add('[PASS] REQ-08: v8 Adapters, Mock Backend & Migrator');

    for (final line in results) {
      stdout.writeln(line);
    }
    stdout.writeln('ALL CHECKS PASSED');
  } catch (error, stackTrace) {
    for (final line in results) {
      stdout.writeln(line);
    }
    stderr.writeln('[FAIL] $error');
    stderr.writeln(stackTrace);
    exitCode = 1;
  }
}

void _runReq01() {
  const now = 1766800000000;
  final cookie = CookieEntry.fromTrusted(
    name: 'sid',
    value: 'secret-cookie-value',
    domain: '.example.com',
    path: '/',
    expiresAt: now + 3600000,
    secure: true,
    httpOnly: true,
  );
  final clearedCookie = cookie.copyWith(expiresAt: null);
  _expect(clearedCookie.expiresAt == null, 'CookieEntry copyWith clears null');
  _expect(cookie.expiresAt == now + 3600000, 'original CookieEntry unchanged');

  final storage = StorageEntry.fromTrusted(
    key: 'theme',
    value: 'dark',
    area: 'localStorage',
    origin: 'https://example.com',
  );

  final session = PortableSession.fromTrusted(
    id: 'sess-001',
    name: 'Example Session',
    origin: 'https://example.com',
    createdAt: now,
    updatedAt: now + 1000,
    cookies: [cookie, clearedCookie],
    storage: [storage],
  );

  final artifact = PortableSessionArtifact.fromTrusted(
    formatVersion: portableSessionArtifactVersion,
    exportedAt: now + 2000,
    checksum: '0' * 64,
    session: session,
  );

  _expect(
    artifact.formatVersion == portableSessionArtifactVersion,
    'artifact formatVersion matches portableSessionArtifactVersion',
  );

  // Wire round-trips + value equality for all 4 archetypes.
  final cookieRt = CookieEntry.fromWire(
    cookie.toWire(),
    mode: ZorphyWireMode.strict,
  ).getOrThrow();
  _expect(cookieRt == cookie, 'CookieEntry wire round-trip & equality');

  final storageRt = StorageEntry.fromWire(
    storage.toWire(),
    mode: ZorphyWireMode.strict,
  ).getOrThrow();
  _expect(storageRt == storage, 'StorageEntry wire round-trip & equality');

  final sessionRt = PortableSession.fromWire(
    session.toWire(),
    mode: ZorphyWireMode.strict,
  ).getOrThrow();
  _expect(sessionRt == session, 'PortableSession wire round-trip & equality');

  final artifactRt = PortableSessionArtifact.fromWire(
    artifact.toWire(),
    mode: ZorphyWireMode.strict,
  ).getOrThrow();
  _expect(
    artifactRt == artifact,
    'PortableSessionArtifact wire round-trip & equality',
  );

  // Battle-test probe: malformed nested cookies/storage return BoundaryErr.
  final badCookies = Map<String, Object?>.of(session.toWire())
    ..['cookies'] = <Object?>['not-a-map'];
  final badCookiesResult = PortableSession.fromWire(
    badCookies,
    mode: ZorphyWireMode.strict,
  );
  _expect(
    badCookiesResult is BoundaryErr<PortableSession>,
    'fromWire rejects wrong-typed nested cookies with BoundaryErr',
  );

  final missingStorage = Map<String, Object?>.of(session.toWire())
    ..remove('storage');
  final missingStorageResult = PortableSession.fromWire(
    missingStorage,
    mode: ZorphyWireMode.strict,
  );
  _expect(
    missingStorageResult is BoundaryErr<PortableSession>,
    'fromWire rejects missing storage with BoundaryErr',
  );

  _expectThrows<StateError>(
    () => badCookiesResult.getOrThrow(),
    'BoundaryErr.getOrThrow throws StateError',
  );
}

void _runReq02() {
  const now = 1766800000000;
  final validator = SessionValidator();

  final valid = PortableSession.fromTrusted(
    id: 'sess-valid',
    name: 'Valid Session',
    origin: 'https://example.com',
    createdAt: now,
    updatedAt: now + 1000,
    cookies: [
      CookieEntry.fromTrusted(
        name: 'sid',
        value: 'tok',
        domain: '.example.com',
        path: '/',
        expiresAt: null,
        secure: true,
        httpOnly: true,
      ),
    ],
    storage: [
      StorageEntry.fromTrusted(
        key: 'prefs',
        value: '{"lang":"en"}',
        area: 'localStorage',
        origin: 'https://example.com',
      ),
    ],
  );
  _expect(
    validator.validateViolations(valid).isEmpty,
    'valid session produces zero violations',
  );
  _expect(validator.validate(valid).isEmpty, 'validate() empty for valid');

  // Blank id/name/origin, empty cookie fields, invalid storage fields.
  final malformed = PortableSession.fromTrusted(
    id: '   ',
    name: '',
    origin: '',
    createdAt: now,
    updatedAt: now + 1000,
    cookies: [
      CookieEntry.fromTrusted(
        name: '',
        value: 'x',
        domain: '  ',
        path: '',
        expiresAt: null,
        secure: false,
        httpOnly: false,
      ),
    ],
    storage: [
      StorageEntry.fromTrusted(
        key: '',
        value: 'v',
        area: 'indexedDB',
        origin: '',
      ),
    ],
  );
  final violations = validator.validateViolations(malformed);
  final pointers = violations.map((v) => v.pointer).toSet();
  for (final expected in [
    '/id',
    '/name',
    '/origin',
    '/cookies/0/name',
    '/cookies/0/domain',
    '/storage/0/key',
    '/storage/0/area',
    '/storage/0/origin',
  ]) {
    _expect(
      pointers.contains(expected),
      'missing expected SessionViolation pointer $expected (got $pointers)',
    );
  }
  _expectThrows<SessionValidationException>(
    () => validator.validateAndNormalize(malformed),
    'validateAndNormalize throws SessionValidationException',
  );

  // Normalization defaults empty cookie path and casing of storage area.
  final needsNorm = valid.copyWith(
    cookies: [valid.cookies.first.copyWith(path: '')],
    storage: [valid.storage.first.copyWith(area: 'LOCALSTORAGE')],
  );
  final normalized = validator.validateAndNormalize(needsNorm);
  _expect(
    normalized.cookies.first.path == SessionValidator.defaultCookiePath,
    'empty cookie path normalized to /',
  );
  _expect(
    normalized.storage.first.area == 'localStorage',
    'storage area casing normalized to localStorage',
  );

  // Battle-test probes against REQ-02 contract (issue #26 — semantic checks):
  final badOrigin = valid.copyWith(origin: 'bare-host.example.com');
  _expect(
    validator
        .validateViolations(badOrigin)
        .map((v) => v.pointer)
        .contains('/origin'),
    'bare-host origin yields an /origin SessionViolation',
  );
  final ftpOrigin = valid.copyWith(origin: 'ftp://example.com');
  _expect(
    validator
        .validateViolations(ftpOrigin)
        .map((v) => v.pointer)
        .contains('/origin'),
    'ftp:// origin yields an /origin SessionViolation',
  );
  final invertedTimestamps = valid.copyWith(
    createdAt: now + 5000,
    updatedAt: now,
  );
  _expect(
    validator
        .validateViolations(invertedTimestamps)
        .map((v) => v.pointer)
        .contains('/updatedAt'),
    'inverted timestamps yield an /updatedAt SessionViolation',
  );
  final dupCookies = valid.copyWith(
    cookies: [valid.cookies.first, valid.cookies.first],
  );
  _expect(
    validator
        .validateViolations(dupCookies)
        .map((v) => v.pointer)
        .contains('/cookies/1'),
    'duplicate cookies yield a /cookies/1 SessionViolation',
  );
  final dupStorage = valid.copyWith(
    storage: [
      valid.storage.first,
      valid.storage.first.copyWith(area: 'LOCALSTORAGE'),
    ],
  );
  _expect(
    validator
        .validateViolations(dupStorage)
        .map((v) => v.pointer)
        .contains('/storage/1'),
    'duplicate storage entries (area casing) yield a /storage/1 '
    'SessionViolation',
  );
}

void _runReq03() {
  const now = 1766800000000;
  const codec = SessionArtifactCodec();
  final session = PortableSession.fromTrusted(
    id: 'sess-codec',
    name: 'Codec Session',
    origin: 'https://codec.example.com',
    createdAt: now,
    updatedAt: now + 500,
    cookies: [
      CookieEntry.fromTrusted(
        name: 'auth',
        value: 'tok-abc-123',
        domain: '.codec.example.com',
        path: '/',
        expiresAt: now + 86400000,
        secure: true,
        httpOnly: true,
      ),
    ],
    storage: [
      StorageEntry.fromTrusted(
        key: 'locale',
        value: 'en-US',
        area: 'localStorage',
        origin: 'https://codec.example.com',
      ),
    ],
  );

  final artifact = codec.encodeSession(session, exportedAt: now + 1000);
  _expect(
    artifact.formatVersion == SessionArtifactCodec.supportedVersion,
    'encoded artifact uses supportedVersion',
  );
  final encoded = codec.encode(artifact);
  final decoded = codec.decode(encoded);
  _expect(decoded.session == session, 'codec round-trip preserves session');
  _expect(decoded.checksum == artifact.checksum, 'codec preserves checksum');

  // Tampered checksum raises SessionChecksumException.
  final tamperedMap = jsonDecode(encoded) as Map<String, Object?>;
  tamperedMap['checksum'] = 'f' * 64;
  _expectThrows<SessionChecksumException>(
    () => codec.decode(jsonEncode(tamperedMap)),
    'tampered checksum throws SessionChecksumException',
  );

  // Tampered session payload raises SessionChecksumException.
  final tamperedPayload = jsonDecode(encoded) as Map<String, Object?>;
  final inner = Map<String, Object?>.of(
    tamperedPayload['session']! as Map<String, Object?>,
  )..['name'] = 'Tampered';
  tamperedPayload['session'] = inner;
  _expectThrows<SessionChecksumException>(
    () => codec.decode(jsonEncode(tamperedPayload)),
    'tampered session payload throws SessionChecksumException',
  );

  // Unsupported format version raises SessionUnsupportedVersionException.
  final wrongVersion = jsonDecode(encoded) as Map<String, Object?>;
  wrongVersion['formatVersion'] = 999;
  _expectThrows<SessionUnsupportedVersionException>(
    () => codec.decode(jsonEncode(wrongVersion)),
    'unsupported version throws SessionUnsupportedVersionException',
  );

  // Malformed / truncated JSON raises FormatException.
  _expectThrows<FormatException>(
    () => codec.decode('{truncated'),
    'truncated JSON throws FormatException',
  );

  // Structurally invalid artifact (missing checksum) throws FormatException.
  final missingField = jsonDecode(encoded) as Map<String, Object?>
    ..remove('checksum');
  _expectThrows<FormatException>(
    () => codec.decode(jsonEncode(missingField)),
    'missing required field throws FormatException',
  );

  // Battle-test probe: non-object JSON throws FormatException (the codec's
  // structurally-invalid contract) rather than a version error.
  _expectThrows<FormatException>(
    () => codec.decode('[]'),
    'non-object JSON rejected as FormatException',
  );
}

Future<void> _runReq04() async {
  const now = 1766800000000;
  final context = ZfaContext.root();
  final dirA = Directory.systemTemp.createTempSync('zuraffa_session_ex_a_');
  final dirB = Directory.systemTemp.createTempSync('zuraffa_session_ex_b_');
  try {
    final readErrors = <String>[];
    final SessionPort storeA = FileSessionStore(
      dirA,
      onReadError: readErrors.add,
    );
    final manager = SessionManager(port: storeA);

    final session = PortableSession.fromTrusted(
      id: 'store-001',
      name: 'Persisted Session',
      origin: 'https://shop.example.com',
      createdAt: now,
      updatedAt: now + 100,
      cookies: [
        CookieEntry.fromTrusted(
          name: 'cart',
          value: 'item-42',
          domain: '.shop.example.com',
          path: '',
          expiresAt: null,
          secure: true,
          httpOnly: false,
        ),
      ],
      storage: [
        StorageEntry.fromTrusted(
          key: 'currency',
          value: 'USD',
          area: 'LOCALSTORAGE',
          origin: 'https://shop.example.com',
        ),
      ],
    );

    final saved = await manager.save(session, context);
    _expect(saved.isOk, 'SessionManager.save succeeds: ${saved.errorOrNull}');

    // Re-open FileSessionStore from disk to confirm durability.
    final reopened = FileSessionStore(dirA);
    final loaded = await reopened.load('store-001', context);
    _expect(loaded.isOk, 'reopened FileSessionStore.load succeeds');
    final restored = loaded.valueOrNull;
    _expect(restored != null, 'reopened store finds saved session');
    _expect(
      restored!.cookies.first.path == '/',
      'manager normalized empty cookie path before save',
    );
    _expect(
      restored.storage.first.area == 'localStorage',
      'manager normalized storage area before save',
    );

    final missing = await manager.load('does-not-exist', context);
    _expect(
      missing.isOk && missing.valueOrNull == null,
      'missing session returns Ok(null)',
    );

    final listed = await manager.list(context);
    _expect(
      listed.isOk && listed.valueOrNull!.length == 1,
      'list returns 1 saved session',
    );

    // Export -> Import into a second clean store.
    final exporter = ExportSessionUseCase(storeA);
    final exported = await exporter('store-001', context);
    _expect(exported.isOk, 'ExportSessionUseCase succeeds');

    final SessionPort storeB = FileSessionStore(dirB);
    final importer = ImportSessionUseCase(storeB, SessionValidator());
    final imported = await importer(exported.valueOrNull!, context);
    _expect(imported.isOk, 'ImportSessionUseCase succeeds into clean store');
    _expect(
      imported.valueOrNull!.id == 'store-001',
      'imported session keeps original id in empty store',
    );

    // Second import into same store resolves collision non-destructively.
    final collision = await importer(exported.valueOrNull!, context);
    _expect(
      collision.isOk && collision.valueOrNull!.id == 'store-001__imported',
      'colliding import gets __imported suffix',
    );

    // Corrupt file on disk triggers onReadError sink and never crashes.
    final corruptFile = File('${dirA.path}/sessions/corrupt.json');
    await corruptFile.writeAsString('{"id": "corrupt", "formatVersion": 99}');
    final corruptLoad = await storeA.load('corrupt', context);
    _expect(
      corruptLoad.isOk && corruptLoad.valueOrNull == null,
      'corrupt session load returns Ok(null) instead of throwing',
    );
    _expect(
      readErrors.isNotEmpty,
      'corrupt session file reports through onReadError sink',
    );

    // Also verify the exported SessionFileException type directly.
    const fileException = SessionFileException('corrupt payload');
    _expect(
      fileException.toString().contains('SessionFileException'),
      'SessionFileException formats cleanly',
    );

    // Delete works and returns true then false.
    final deleted = await manager.delete('store-001', context);
    _expect(deleted.isOk && deleted.valueOrNull == true, 'delete returns true');
    final deletedAgain = await manager.delete('store-001', context);
    _expect(
      deletedAgain.isOk && deletedAgain.valueOrNull == false,
      'second delete returns false',
    );

    // Battle-test probe: path-traversal session ID!
    // WORKAROUND(session-store-path-traversal): https://github.com/arrrrny/zuraffa_session/issues/27 — .workarounds/session-store-path-traversal/workaround.md
    // FileSessionStore currently interpolates `id` directly into the file path
    // without rejecting traversal segments; temp dir is deleted in `finally`.
    final traversal = session.copyWith(id: '../escape');
    final traversalSaved = await storeA.save(traversal, context);
    final escapedFile = File('${dirA.path}/escape.json');
    _expect(
      traversalSaved.isOk && escapedFile.existsSync(),
      'documented gap #27: ../escape currently writes outside sessions/',
    );
  } finally {
    dirA.deleteSync(recursive: true);
    dirB.deleteSync(recursive: true);
  }
}

Future<void> _runReq05() async {
  const now = 1766800000000;
  final context = ZfaContext.root();
  final dir = Directory.systemTemp.createTempSync('zuraffa_session_ex_mod_');
  try {
    // Note: InMemorySecureStorage is strictly a deterministic test double;
    // its envelopes vanish on restart. Production callers must inject a
    // persistent SecureStoragePort (Keychain, Keystore, encrypted file).
    final secrets = InMemorySecureStorage();
    final module = SessionModule(storeDir: dir, secrets: secrets);

    _expect(module.id == 'zuraffa_session', 'module.id is zuraffa_session');
    _expect(module.scope == null, 'module.scope is null before start()');

    final started = await module.start(context);
    _expect(started.isOk, 'SessionModule.start succeeds');
    final SessionScope? scope = module.scope;
    _expect(scope != null, 'module.scope populated after start()');

    // Second start while active is idempotent.
    final restarted = await module.start(context);
    _expect(restarted.isOk, 'repeated start() while active is idempotent');
    _expect(identical(module.scope, scope), 'scope instance reused');

    // Exercise typed SessionScope CRUD without any global locator.
    final session = PortableSession.fromTrusted(
      id: 'mod-001',
      name: 'Module Session',
      origin: 'https://module.example.com',
      createdAt: now,
      updatedAt: now + 100,
      cookies: const [],
      storage: const [],
    );
    _expect(
      (await scope!.port.save(session, context)).isOk,
      'scope.port.save succeeds',
    );
    _expect(
      (await scope.port.load('mod-001', context)).valueOrNull == session,
      'scope.port.load round-trips session',
    );
    _expect(
      (await scope.port.list(context)).valueOrNull?.length == 1,
      'scope.port.list returns 1 session',
    );
    _expect(
      (await scope.port.delete('mod-001', context)).valueOrNull == true,
      'scope.port.delete returns true',
    );

    // First stop clears scope and drains secrets cleanly.
    await module.stop();
    _expect(module.scope == null, 'module.scope is null after stop()');
    _expect(module.lastStopError == null, 'module.lastStopError is null');

    // Second stop is idempotent and does not throw.
    await module.stop();
    _expect(module.scope == null, 'module.scope remains null on second stop()');

    // Terminal teardown: start() after stop() returns Err.
    final afterStop = await module.start(context);
    _expect(afterStop.isErr, 'start() after stop() returns Err');
  } finally {
    dir.deleteSync(recursive: true);
  }
}

void _runReq06() {
  const now = 1766800000000;
  const cookieSecret = 'TOP_SECRET_COOKIE_VAL_9981';
  const storageSecret = 'TOP_SECRET_STORAGE_VAL_7742';
  const credSecret = 'TOP_SECRET_CRED_VAL_5519';

  // 6 v8 Zorphy archetypes: SessionMeta, CookieRecord, StorageRecord,
  // StoragePartition, SessionSnapshot, SessionTelemetry.
  final meta = SessionMeta.fromTrusted(
    id: 'v8-meta-001',
    type: 'browser',
    origin: 'https://app.example.com',
    profileId: 'work',
    createdAt: now,
    updatedAt: now + 500,
    expiresAt: now + 60000,
  );
  final clearedMeta = meta.copyWith(expiresAt: null);
  _expect(clearedMeta.expiresAt == null, 'SessionMeta copyWith clears null');
  _expect(!meta.isExpired(at: now + 59999), 'active SessionMeta not expired');
  _expect(meta.isExpired(at: now + 60000), 'boundary SessionMeta is expired');
  _expect(meta.isExpired(at: now + 90000), 'past SessionMeta is expired');
  _expect(!clearedMeta.isExpired(at: now + 999999), 'no-expiry never expires');

  final cookie = CookieRecord.fromTrusted(
    name: 'session_id',
    value: cookieSecret,
    domain: '.app.example.com',
    path: '/',
    expiresAt: now + 60000,
    secure: true,
    httpOnly: true,
  );
  _expect(
    cookie.copyWith(expiresAt: null).expiresAt == null,
    'CookieRecord copyWith clears nullable expiresAt',
  );

  final storageRecord = StorageRecord.fromTrusted(
    key: 'auth_token',
    value: storageSecret,
  );
  final partition = StoragePartition.fromTrusted(
    area: 'localStorage',
    origin: 'https://app.example.com',
    entries: [storageRecord],
  );
  final snapshot = SessionSnapshot.fromTrusted(
    metadata: meta,
    cookies: [cookie],
    partitions: [partition],
    credentials: const {'bearer': credSecret},
  );
  final telemetry = telemetryOf(snapshot);

  // Strict wire round-trips for all 6 archetypes.
  _expect(
    SessionMeta.fromWire(
          meta.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        meta,
    'SessionMeta wire round-trip',
  );
  _expect(
    CookieRecord.fromWire(
          cookie.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        cookie,
    'CookieRecord wire round-trip',
  );
  _expect(
    StorageRecord.fromWire(
          storageRecord.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        storageRecord,
    'StorageRecord wire round-trip',
  );
  _expect(
    StoragePartition.fromWire(
          partition.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        partition,
    'StoragePartition wire round-trip',
  );
  _expect(
    SessionSnapshot.fromWire(
          snapshot.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        snapshot,
    'SessionSnapshot wire round-trip',
  );
  _expect(
    SessionTelemetry.fromWire(
          telemetry.toWire(),
          mode: ZorphyWireMode.strict,
        ).getOrThrow() ==
        telemetry,
    'SessionTelemetry wire round-trip',
  );

  // Redaction probes: projection and telemetry must never leak secrets.
  final docJson = jsonEncode(snapshot.toMetadataDocument());
  final patchJson = jsonEncode(snapshot.toMetadataPatch());
  final logLine = telemetry.toLogLine();
  for (final surface in [docJson, patchJson, logLine]) {
    _expect(!surface.contains(cookieSecret), 'no cookie secret leaked');
    _expect(!surface.contains(storageSecret), 'no storage secret leaked');
    _expect(!surface.contains(credSecret), 'no credential secret leaked');
  }
  _expect(telemetry.cookieCount == 1, 'telemetry reports cookieCount == 1');
  _expect(
    telemetry.partitionCount == 1,
    'telemetry reports partitionCount == 1',
  );
  _expect(
    telemetry.credentialCount == 1,
    'telemetry reports credentialCount == 1',
  );

  // SessionFailures factories produce typed AppFailure instances and redact ids.
  final corrupt = SessionFailures.corrupt(credSecret);
  final notFound = SessionFailures.notFound(credSecret);
  final unsupported = SessionFailures.unsupported();
  final malformed = SessionFailures.malformed('/cookies');
  final backend = SessionFailures.backend();
  final unauth = SessionFailures.unauthenticated(
    provider: 'oauth',
    renewalHint: 're-login',
  );
  final net = SessionFailures.network(
    message: 'connection timed out',
    reason: NetworkFailureReason.connect,
    vendorCode: 'ETIMEDOUT',
  );
  _expect(
    corrupt.code == SessionFailures.corruptCode &&
        !corrupt.message.contains(credSecret),
    'corrupt failure has stable code and redacts id',
  );
  _expect(
    notFound.code == SessionFailures.notFoundCode &&
        !notFound.message.contains(credSecret),
    'notFound failure has stable code and redacts id',
  );
  _expect(
    unsupported.code == SessionFailures.unsupportedCode,
    'unsupported failure code matches',
  );
  _expect(
    malformed.code == SessionFailures.malformedCode,
    'malformed failure code matches',
  );
  _expect(
    backend.code == SessionFailures.backendCode,
    'backend failure code matches',
  );
  _expect(unauth is UnauthenticatedFailure, 'unauthenticated AppFailure type');
  _expect(net is NetworkFailure, 'network AppFailure type');
}

SessionSnapshot _sampleSnapshot({
  required String id,
  required String profileId,
  required int now,
  int? expiresAt,
  String cookieSecret = 'SECRET_COOKIE_007',
  String storageSecret = 'SECRET_STORAGE_007',
  String credSecret = 'SECRET_CRED_007',
}) {
  return SessionSnapshot.fromTrusted(
    metadata: SessionMeta.fromTrusted(
      id: id,
      type: 'browser',
      origin: 'https://secure.example.com',
      profileId: profileId,
      createdAt: now,
      updatedAt: now + 100,
      expiresAt: expiresAt,
    ),
    cookies: [
      CookieRecord.fromTrusted(
        name: 'sid',
        value: cookieSecret,
        domain: '.secure.example.com',
        path: '/',
        expiresAt: expiresAt,
        secure: true,
        httpOnly: true,
      ),
    ],
    partitions: [
      StoragePartition.fromTrusted(
        area: 'localStorage',
        origin: 'https://secure.example.com',
        entries: [
          StorageRecord.fromTrusted(key: 'token', value: storageSecret),
        ],
      ),
    ],
    credentials: {'apiKey': credSecret},
  );
}

final class _FakeCredentialService implements SecureCredentialService {
  final Map<String, String> values = {};

  @override
  Future<Result<String?, AppFailure>> read(String key) async =>
      Ok<String?, AppFailure>(values[key]);

  @override
  Future<Result<void, AppFailure>> write(String key, String secret) async {
    values[key] = secret;
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<void, AppFailure>> delete(String key) async {
    values.remove(key);
    return const Ok<void, AppFailure>(null);
  }
}

Future<void> _runReq07() async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final context = ZfaContext.root();

  // 1. InMemorySecureStorage (volatile test double).
  final SecureStoragePort memSecrets = InMemorySecureStorage();
  _expect(
    (await memSecrets.write('k', {'v': 1})).isOk,
    'InMemorySecureStorage.write succeeds',
  );
  _expect(
    (await memSecrets.read('k')).valueOrNull?['v'] == 1,
    'InMemorySecureStorage.read returns copy',
  );
  _expect(
    (await memSecrets.remove('k')).valueOrNull == true,
    'InMemorySecureStorage.remove returns true',
  );
  _expect(
    (await memSecrets.remove('k')).valueOrNull == false,
    'InMemorySecureStorage.remove on absent returns false',
  );

  // 2. SecureCredentialStorage bridge over SecureCredentialService.
  final credService = _FakeCredentialService();
  final SecureStoragePort credStorage = SecureCredentialStorage(credService);
  _expect(
    (await credStorage.write('s:1', {'ok': true})).isOk,
    'SecureCredentialStorage.write succeeds',
  );
  _expect(
    (await credStorage.read('s:1')).valueOrNull?['ok'] == true,
    'SecureCredentialStorage.read decodes JSON envelope',
  );
  credService.values['bad'] = 'not-json';
  _expect(
    (await credStorage.read('bad')).errorOrNull?.code ==
        SessionFailures.backendCode,
    'SecureCredentialStorage returns typed Err on corrupt JSON',
  );
  _expect(
    (await credStorage.remove('s:1')).valueOrNull == true,
    'SecureCredentialStorage.remove returns true',
  );

  // 3. InMemorySessionStore + corruption + lazy expiry.
  final memStore = InMemorySessionStore();
  final live = _sampleSnapshot(
    id: 'mem-live',
    profileId: 'personal',
    now: now,
    expiresAt: now + 600000,
  );
  final expired = _sampleSnapshot(
    id: 'mem-expired',
    profileId: 'personal',
    now: now - 10000,
    expiresAt: now - 1000,
  );
  await memStore.save(live, context);
  await memStore.save(expired, context);
  _expect(
    (await memStore.load('mem-live', context)).valueOrNull == live,
    'InMemorySessionStore loads live snapshot',
  );
  _expect(
    (await memStore.load('mem-expired', context)).valueOrNull == null,
    'InMemorySessionStore lazily expires old snapshot',
  );
  memStore.corrupt('mem-live');
  _expect(
    (await memStore.load('mem-live', context)).errorOrNull?.code ==
        SessionFailures.corruptCode,
    'InMemorySessionStore.corrupt yields session.corrupt',
  );

  // 4. SecureSessionFileStore: disk contains metadata ONLY (no plaintext secrets).
  final dir = Directory.systemTemp.createTempSync('zuraffa_session_ex_sec_');
  try {
    const cookieSecret = 'NO_PLAINTEXT_COOKIE_4491';
    const storageSecret = 'NO_PLAINTEXT_STORAGE_4491';
    const credSecret = 'NO_PLAINTEXT_CRED_4491';
    final snapA = _sampleSnapshot(
      id: 'sec-a',
      profileId: 'work',
      now: now,
      cookieSecret: cookieSecret,
      storageSecret: storageSecret,
      credSecret: credSecret,
    );
    final snapB = _sampleSnapshot(id: 'sec-b', profileId: 'personal', now: now);

    final sharedSecrets = InMemorySecureStorage();
    final SessionStorePort secureStore = SecureSessionFileStore(
      root: dir,
      secrets: sharedSecrets,
    );
    final service = SecureSessionService(store: secureStore);

    _expect((await service.save(snapA, context)).isOk, 'service.save snapA');
    _expect((await service.save(snapB, context)).isOk, 'service.save snapB');

    // Inspect every file written to disk — zero secrets may appear in plaintext.
    final files = dir.listSync(recursive: true).whereType<File>().toList();
    _expect(files.isNotEmpty, 'SecureSessionFileStore wrote metadata files');
    for (final file in files) {
      final contents = file.readAsStringSync();
      _expect(
        !contents.contains(cookieSecret) &&
            !contents.contains(storageSecret) &&
            !contents.contains(credSecret),
        'on-disk file ${file.path} contains no plaintext secrets',
      );
    }

    // Re-open with the SAME SecureStoragePort decrypts exact snapshot.
    final reopened = SecureSessionFileStore(root: dir, secrets: sharedSecrets);
    final decrypted = await reopened.load('sec-a', context);
    _expect(
      decrypted.isOk && decrypted.valueOrNull == snapA,
      're-opened SecureSessionFileStore recovers exact snapshot',
    );

    // Re-open with a FRESH/empty SecureStoragePort: a never-saved id on a
    // mirror-free root still reads as Ok(null), while a saved id whose
    // mirror survives but whose envelope is unreadable under the fresh key
    // is a broken pair (lost key) and must throw session.corrupt — never
    // Ok(null).
    final emptyKeyStore = SecureSessionFileStore(
      root: dir,
      secrets: InMemorySecureStorage(),
    );
    final neverSaved = await emptyKeyStore.load('sec-never-saved', context);
    _expect(
      neverSaved.isOk && neverSaved.valueOrNull == null,
      'fresh key store yields Ok(null) for a never-saved id',
    );
    final missingEnvelope = await emptyKeyStore.load('sec-a', context);
    _expect(
      missingEnvelope.isErr &&
          missingEnvelope.errorOrNull?.code == SessionFailures.corruptCode,
      'fresh key store yields session.corrupt when the mirror survives without the envelope',
    );

    // Corrupt envelope yields typed session.corrupt Err.
    await sharedSecrets.write('session:sec-a', {'corrupt': true});
    final corruptRes = await service.load('sec-a', context);
    _expect(
      corruptRes.isErr &&
          corruptRes.errorOrNull?.code == SessionFailures.corruptCode,
      'corrupt secure envelope returns typed session.corrupt Err',
    );

    // Restore valid envelope and verify profile isolation + logout.
    await service.save(snapA, context);
    final workList = await service.list(profile: 'work', context: context);
    _expect(
      workList.isOk &&
          workList.valueOrNull!.length == 1 &&
          workList.valueOrNull!.first.id == 'sec-a',
      'SecureSessionService.list filters by profileId',
    );
    _expect(
      (await service.logout('sec-a', context)).isOk,
      'SecureSessionService.logout succeeds',
    );
    _expect(
      (await service.load('sec-a', context)).valueOrNull == null,
      'logged-out session reads as null',
    );

    // SessionContract polymorphism check.
    final SessionContract contract = HttpSessionAdapter(backend: secureStore);
    _expect(
      (await contract.sessions(
            context,
            profile: 'personal',
          )).valueOrNull?.length ==
          1,
      'SessionContract.sessions lists personal profile',
    );
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<void> _runReq08() async {
  final now = DateTime.now().millisecondsSinceEpoch;
  final context = ZfaContext.root();

  // 1. All 3 transport adapters satisfy SessionContract over a shared backend.
  final nominalBackend = MockSessionBackend(
    scenario: const MockNominalScenario(),
  );
  final List<SessionContract> adapters = [
    HttpSessionAdapter(backend: nominalBackend),
    BrowserCoreSessionAdapter(backend: nominalBackend),
    WebViewSessionAdapter(backend: nominalBackend),
  ];
  for (var i = 0; i < adapters.length; i++) {
    final snap = _sampleSnapshot(id: 'adapter-$i', profileId: 'p-$i', now: now);
    _expect(
      (await adapters[i].persist(snap, context)).isOk,
      'adapter $i persist succeeds',
    );
    _expect(
      (await adapters[i].restore('adapter-$i', context)).valueOrNull == snap,
      'adapter $i restore round-trips exact snapshot',
    );
    _expect(
      (await adapters[i].sessions(
            context,
            profile: 'p-$i',
          )).valueOrNull?.length ==
          1,
      'adapter $i sessions filters by profile',
    );
    _expect(
      (await adapters[i].clear('adapter-$i', context)).isOk,
      'adapter $i clear succeeds',
    );
  }
  _expect(
    nominalBackend.metadataDocuments.isEmpty,
    'MockSessionBackend metadataDocuments cleared after adapter clears',
  );

  // 2. MockSessionBackend under all 3 MockScenarioPolicy variants.
  const MockScenarioPolicy failingPolicy = MockFailingScenario();
  final failingBackend = MockSessionBackend(scenario: failingPolicy);
  final failSave = await failingBackend.save(
    _sampleSnapshot(id: 'fail-1', profileId: 'p', now: now),
    context,
  );
  _expect(
    failSave.isErr && failSave.errorOrNull?.code == SessionFailures.backendCode,
    'MockFailingScenario returns typed session.backend failure',
  );

  const MockScenarioPolicy crashPolicy = MockCrashAfterScenario(2);
  final crashBackend = MockSessionBackend(scenario: crashPolicy);
  _expect(
    (await crashBackend.save(
      _sampleSnapshot(id: 'c-1', profileId: 'p', now: now),
      context,
    )).isOk,
    'MockCrashAfterScenario(2) write 1 succeeds',
  );
  _expect(
    (await crashBackend.save(
      _sampleSnapshot(id: 'c-2', profileId: 'p', now: now),
      context,
    )).isOk,
    'MockCrashAfterScenario(2) write 2 succeeds',
  );
  final crashWrite3 = await crashBackend.save(
    _sampleSnapshot(id: 'c-3', profileId: 'p', now: now),
    context,
  );
  _expect(
    crashWrite3.isErr &&
        crashWrite3.errorOrNull?.code == SessionFailures.backendCode,
    'MockCrashAfterScenario(2) write 3 fails deterministically',
  );
  _expect(
    crashBackend.metadataDocuments.length == 2,
    'only the 2 committed writes are visible in ZfaStore partition',
  );

  // 3. ZikzakSessionMigrator: valid fixture, unsupported version, malformed.
  const migrator = ZikzakSessionMigrator();
  final migrated = migrator.migrate({
    'version': ZikzakSessionMigrator.supportedVersion,
    'id': 'legacy-001',
    'origin': 'https://legacy.example.com',
    'cookies': [
      {
        'name': 'sid',
        'value': 'legacy-cookie',
        'domain': '.legacy.example.com',
        'path': '/app',
        'expiresAt': now + 3600000,
        'secure': true,
        'httpOnly': true,
      },
    ],
    'storage': {
      'localStorage': {'theme': 'dark'},
      'sessionStorage': {'step': '2'},
    },
  });
  _expect(migrated.isOk, 'valid legacy fixture migrates cleanly');
  final migSnap = migrated.valueOrNull!;
  _expect(migSnap.metadata.id == 'legacy-001', 'migrated id preserved');
  _expect(
    migSnap.metadata.origin == 'https://legacy.example.com',
    'migrated origin preserved',
  );
  _expect(migSnap.metadata.profileId == 'default', 'migrated profile default');
  _expect(migSnap.cookies.length == 1, 'migrated cookie count == 1');
  _expect(migSnap.partitions.length == 2, 'migrated partition count == 2');

  final futureVersion = migrator.migrate({
    'version': 99,
    'id': 'legacy-99',
    'origin': 'https://legacy.example.com',
  });
  _expect(
    futureVersion.isErr &&
        futureVersion.errorOrNull?.code == SessionFailures.unsupportedCode,
    'unsupported version returns session.unsupported Err',
  );

  final badCookies = migrator.migrate({
    'version': 1,
    'id': 'legacy-bad',
    'origin': 'https://legacy.example.com',
    'cookies': 'not-a-list',
  });
  _expect(
    badCookies.isErr &&
        badCookies.errorOrNull?.code == SessionFailures.malformedCode,
    'wrong-typed cookies returns session.malformed Err',
  );

  // Battle-test probe: malformed optional cookie fields must return typed Err,
  // never throw a raw TypeError.
  final badExpires = migrator.migrate({
    'version': 1,
    'id': 'legacy-bad-expires',
    'origin': 'https://legacy.example.com',
    'cookies': [
      {
        'name': 'sid',
        'value': 'v',
        'domain': '.example.com',
        'expiresAt': 'not-a-number',
      },
    ],
  });
  _expect(
    badExpires.isErr &&
        badExpires.errorOrNull?.code == SessionFailures.malformedCode,
    'wrong-typed expiresAt returns session.malformed Err',
  );
  final zeroVersion = migrator.migrate({
    'version': 0,
    'id': 'legacy-0',
    'origin': 'https://legacy.example.com',
  });
  _expect(
    zeroVersion.isErr &&
        zeroVersion.errorOrNull?.code == SessionFailures.unsupportedCode,
    'version 0 returns session.unsupported Err',
  );
}
