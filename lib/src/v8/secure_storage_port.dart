import 'dart:convert';

import 'package:zuraffa_core/runtime.dart';

/// The at-rest encryption seam for sensitive session material (SES-V8-000).
///
/// A [SecureSessionFileStore] hands the full secret-bearing envelope to this
/// port and never writes it in plaintext itself. Implementations own the
/// platform's secure storage (Keychain/Keystore, an encrypted file, …); the
/// in-memory implementation beside it is the deterministic test double.
///
/// The envelope is a typed Zorphy wire document (`Map<String, Object?>`), so
/// no `dynamic` crosses this boundary. The port is typed: every method
/// returns `Result<T, AppFailure>`, so a backend failure is an `Err` carrying
/// [AppFailure.storage] (code `session.backend`) rather than a thrown
/// exception.
abstract class SecureStoragePort {
  /// Writes [value] under [key], replacing any prior value.
  Future<Result<void, AppFailure>> write(
    String key,
    Map<String, Object?> value,
  );

  /// Reads the value under [key], or `null` when absent.
  Future<Result<Map<String, Object?>?, AppFailure>> read(String key);

  /// Removes [key]; returns whether a value was removed.
  Future<Result<bool, AppFailure>> remove(String key);

  /// Flushes pending writes and releases backend resources.
  ///
  /// [SessionModule.stop] awaits this exactly once, so a backend that batches
  /// writes (or holds a database handle) drains before the scope is dropped.
  /// The default has nothing to release and answers `Ok`; a persistent
  /// implementation overrides it.
  Future<Result<void, AppFailure>> close() async =>
      const Ok<void, AppFailure>(null);
}

/// Deep-copies an envelope value so nested maps and lists cannot alias the
/// source: maps become new `Map<String, Object?>`s and lists new lists, with
/// every nested level copied; other values (strings, numbers, nulls) are
/// immutable and returned as-is.
Object? _copyEnvelopeValue(Object? value) {
  if (value is Map) {
    return <String, Object?>{
      for (final entry in value.entries)
        entry.key as String: _copyEnvelopeValue(entry.value),
    };
  }
  if (value is List) {
    return value.map(_copyEnvelopeValue).toList();
  }
  return value;
}

/// Deep-copies an envelope `Map<String, Object?>` for storage or hand-off.
Map<String, Object?> _copyEnvelope(Map<String, Object?> value) =>
    _copyEnvelopeValue(value)! as Map<String, Object?>;

/// Volatile [SecureStoragePort] for tests and the deterministic mock backend.
///
/// Values are copied on write and read so a caller cannot mutate stored state
/// through a shared map reference.
class InMemorySecureStorage implements SecureStoragePort {
  final Map<String, Map<String, Object?>> _values = {};

  @override
  Future<Result<void, AppFailure>> write(
    String key,
    Map<String, Object?> value,
  ) async {
    _values[key] = _copyEnvelope(value);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<Map<String, Object?>?, AppFailure>> read(String key) async {
    final value = _values[key];
    return Ok<Map<String, Object?>?, AppFailure>(
      value == null ? null : _copyEnvelope(value),
    );
  }

  @override
  Future<Result<bool, AppFailure>> remove(String key) async =>
      Ok<bool, AppFailure>(_values.remove(key) != null);

  @override
  Future<Result<void, AppFailure>> close() async =>
      const Ok<void, AppFailure>(null);
}

/// Bridges the session at-rest seam onto zuraffa_core's asynchronous
/// [SecureCredentialService] (zuraffa_core#346).
///
/// The credential service stores opaque strings under a key, so a session map
/// is encoded as one JSON document on [write] and decoded on [read]. Every
/// failure keeps its typed [AppFailure] from the credential boundary; a stored
/// payload that is not a JSON object is reported as [AppFailure.storage]
/// instead of being thrown.
final class SecureCredentialStorage implements SecureStoragePort {
  SecureCredentialStorage(this.credentials);

  /// The platform-backed credential store this seam delegates to.
  final SecureCredentialService credentials;

  static AppFailure _corrupt(String key) => AppFailure.storage(
    message: 'The stored session envelope for "$key" is corrupt.',
    code: 'session.backend',
  );

  @override
  Future<Result<void, AppFailure>> write(
    String key,
    Map<String, Object?> value,
  ) async {
    final String encoded;
    try {
      encoded = jsonEncode(value);
    } on JsonUnsupportedObjectError {
      return Err<void, AppFailure>(
        AppFailure.storage(
          message: 'The session envelope for "$key" is not encodable.',
          code: 'session.backend',
        ),
      );
    }
    return credentials.write(key, encoded);
  }

  @override
  Future<Result<Map<String, Object?>?, AppFailure>> read(String key) async {
    final stored = await credentials.read(key);
    if (stored.isErr) {
      return Err<Map<String, Object?>?, AppFailure>(stored.errorOrNull!);
    }
    final raw = stored.valueOrNull;
    if (raw == null) {
      return const Ok<Map<String, Object?>?, AppFailure>(null);
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, Object?>) {
        return Err<Map<String, Object?>?, AppFailure>(_corrupt(key));
      }
      return Ok<Map<String, Object?>?, AppFailure>(decoded);
    } on FormatException {
      return Err<Map<String, Object?>?, AppFailure>(_corrupt(key));
    }
  }

  @override
  Future<Result<bool, AppFailure>> remove(String key) async {
    // The credential delete is a no-op success on an absent key, so the
    // "was anything removed" answer needs the read first.
    final stored = await credentials.read(key);
    if (stored.isErr) return Err<bool, AppFailure>(stored.errorOrNull!);
    if (stored.valueOrNull == null) return const Ok<bool, AppFailure>(false);
    final deleted = await credentials.delete(key);
    if (deleted.isErr) return Err<bool, AppFailure>(deleted.errorOrNull!);
    return const Ok<bool, AppFailure>(true);
  }

  /// [SecureCredentialService] owns no closeable handle; nothing to release.
  @override
  Future<Result<void, AppFailure>> close() async =>
      const Ok<void, AppFailure>(null);
}
