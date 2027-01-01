import 'dart:io';

import 'package:zuraffa_core/durable.dart';
import 'package:zuraffa_core/runtime.dart';

import '../../domain/entities/portable_session/portable_session.dart';
import '../../v8/secure_storage_port.dart';
import 'session_scope.dart';

/// The session composition unit of the durable substrate (SES-V8-000).
///
/// A [ZfaModule] is a DESCRIPTOR, not a service locator: it registers the
/// package's entity descriptors before the store is built, and it owns the
/// async lifecycle of the file-backed session store. Application services are
/// reached through the typed [SessionScope] the module builds during [start] —
/// never through `get<T>()`.
///
/// ```dart
/// final module = SessionModule(
///   storeDir: Directory('/sessions'),
///   secrets: myPersistentSecureStorage,
/// );
/// await ZuraffaBootstrap.run(modules: [module]);
/// final sessions = module.scope?.port;
/// ```
final class SessionModule extends ZfaModule {
  SessionModule({
    required this.storeDir,
    required this.secrets,
    this.onReadError,
  });

  /// Root directory holding the file-backed session store.
  final Directory storeDir;

  /// The at-rest encryption seam handed to the secure session store.
  ///
  /// Required on purpose: this is where every secret-bearing envelope lives,
  /// so a caller must choose it. A persistent implementation (Keychain,
  /// Keystore, an encrypted file) is what production needs;
  /// `InMemorySecureStorage` is only a deterministic test double whose
  /// envelopes vanish on restart.
  final SecureStoragePort secrets;

  /// Receives every session file the file-backed store skipped as corrupt
  /// or unreadable; `null` (default) drops the report silently.
  final void Function(String message)? onReadError;

  SessionScope? _scope;
  bool _stopped = false;
  bool _closed = false;
  AppFailure? _lastStopError;

  /// The close failure the last [stop] could not return, or `null` when the
  /// at-rest seam drained cleanly.
  ///
  /// [stop]'s signature is `void`, so a backend that fails while flushing its
  /// pending writes would otherwise be lost silently; this is where it stays
  /// observable.
  AppFailure? get lastStopError => _lastStopError;

  @override
  String get id => 'zuraffa_session';

  /// The session descriptors this module owns.
  @override
  void registerDescriptors(ZfaTypeRegistry registry) {
    registry.register(PortableSession.descriptor);
  }

  /// Opens/initializes the file-backed session store and builds the typed
  /// [SessionScope].
  ///
  /// Idempotent: a started module returns `Ok` without rebuilding its scope.
  @override
  Future<Result<void, AppFailure>> start(ZfaContext context) async {
    if (_stopped) {
      return Err<void, AppFailure>(
        AppFailure.storage(
          message: 'The session module was stopped and cannot restart.',
          code: 'session.start',
        ),
      );
    }
    if (_scope != null) return const Ok<void, AppFailure>(null);
    try {
      context.throwIfCancelled();
      await Directory('${storeDir.path}/sessions').create(recursive: true);
    } on ZfaContextAbortedException catch (aborted) {
      return Err<void, AppFailure>(aborted.failure);
    } on FileSystemException {
      return Err<void, AppFailure>(
        AppFailure.storage(
          message: 'The session store directory could not be opened.',
          code: 'session.start',
        ),
      );
    }
    _scope = SessionScope(
      storeDir: storeDir,
      secrets: secrets,
      onReadError: onReadError,
    );
    return const Ok<void, AppFailure>(null);
  }

  /// Closes the scope and flushes/closes the injected [secrets] seam.
  ///
  /// Idempotent and safe after a partial [start]: the seam is closed exactly
  /// once even when [start] failed before building the scope, and a throwing
  /// backend is normalized into [lastStopError] so it never throws out of the
  /// teardown. It never throws and releases what it holds at most once.
  @override
  Future<void> stop() async {
    if (_closed) return;
    _closed = true;
    _scope = null;
    _stopped = true;
    try {
      final closed = await secrets.close();
      _lastStopError = closed.errorOrNull;
    } catch (error) {
      _lastStopError = AppFailure.from(error);
    }
  }

  /// The services built by [start], or `null` before it runs / after [stop].
  SessionScope? get scope => _scope;
}
