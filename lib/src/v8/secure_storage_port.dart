import 'package:zuraffa_core/runtime.dart';

/// The at-rest encryption seam for sensitive session material (SES-V8-000).
///
/// A [SecureSessionFileStore] hands the full secret-bearing envelope to this
/// port and never writes it in plaintext itself. Implementations own the
/// platform's secure storage (Keychain/Keystore, an encrypted file, …); the
/// in-memory implementation beside it is the deterministic test double.
///
/// The port is typed: every method returns `Result<T, AppFailure>`, so a
/// backend failure is an `Err` carrying [AppFailure.storage] (code
/// `session.backend`) rather than a thrown exception.
abstract class SecureStoragePort {
  /// Writes [value] under [key], replacing any prior value.
  Future<Result<void, AppFailure>> write(
    String key,
    Map<String, dynamic> value,
  );

  /// Reads the value under [key], or `null` when absent.
  Future<Result<Map<String, dynamic>?, AppFailure>> read(String key);

  /// Removes [key]; returns whether a value was removed.
  Future<Result<bool, AppFailure>> remove(String key);
}

/// Volatile [SecureStoragePort] for tests and the deterministic mock backend.
///
/// Values are copied on write and read so a caller cannot mutate stored state
/// through a shared map reference.
class InMemorySecureStorage implements SecureStoragePort {
  final Map<String, Map<String, dynamic>> _values = {};

  @override
  Future<Result<void, AppFailure>> write(
    String key,
    Map<String, dynamic> value,
  ) async {
    _values[key] = Map<String, dynamic>.from(value);
    return const Ok<void, AppFailure>(null);
  }

  @override
  Future<Result<Map<String, dynamic>?, AppFailure>> read(String key) async {
    final value = _values[key];
    return Ok<Map<String, dynamic>?, AppFailure>(
      value == null ? null : Map<String, dynamic>.from(value),
    );
  }

  @override
  Future<Result<bool, AppFailure>> remove(String key) async =>
      Ok<bool, AppFailure>(_values.remove(key) != null);
}
