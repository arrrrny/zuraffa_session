import 'package:zuraffa_core/runtime.dart' hide SessionService;

import 'session_metadata.dart';
import 'session_service.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// The transport-agnostic session contract every adapter consumer programs
/// against (SES-V8-000, AC1).
///
/// HTTP, browser-core and WebView adapters all satisfy this one surface, so a
/// consumer's mock contract test runs unchanged across transports with no
/// private implementation import. Every method takes the trailing
/// [ZfaContext] and returns `Result<T, AppFailure>`.
abstract class SessionContract {
  /// Persists [snapshot] (secrets handled by the secure store port).
  Future<Result<void, AppFailure>> persist(
    SessionSnapshot snapshot,
    ZfaContext context,
  );

  /// Restores the live snapshot at [id], or `null` when absent/expired.
  Future<Result<SessionSnapshot?, AppFailure>> restore(
    String id,
    ZfaContext context,
  );

  /// Lists non-sensitive metadata, optionally scoped to a [profile].
  Future<Result<List<SessionMeta>, AppFailure>> sessions(
    ZfaContext context, {
    String? profile,
  });

  /// Clears the session at [id].
  Future<Result<void, AppFailure>> clear(String id, ZfaContext context);
}

/// Shared adapter base: every transport adapter is a thin wrapper over a
/// [SessionService] on the same [SessionStorePort] backend.
class _BaseSessionAdapter implements SessionContract {
  _BaseSessionAdapter({required SessionStorePort backend})
    : _service = SessionService(store: backend);

  final SessionService _service;

  @override
  Future<Result<void, AppFailure>> persist(
    SessionSnapshot snapshot,
    ZfaContext context,
  ) => _service.save(snapshot, context);

  @override
  Future<Result<SessionSnapshot?, AppFailure>> restore(
    String id,
    ZfaContext context,
  ) => _service.load(id, context);

  @override
  Future<Result<List<SessionMeta>, AppFailure>> sessions(
    ZfaContext context, {
    String? profile,
  }) => _service.list(profile: profile, context: context);

  @override
  Future<Result<void, AppFailure>> clear(String id, ZfaContext context) =>
      _service.logout(id, context);
}

/// HTTP transport adapter (e.g. a scraper's HTTP client session).
class HttpSessionAdapter extends _BaseSessionAdapter {
  HttpSessionAdapter({required super.backend});
}

/// Browser-core transport adapter (the embedded browser engine session).
class BrowserCoreSessionAdapter extends _BaseSessionAdapter {
  BrowserCoreSessionAdapter({required super.backend});
}

/// WebView transport adapter (the `zikzak_inappwebview` consumer).
class WebViewSessionAdapter extends _BaseSessionAdapter {
  WebViewSessionAdapter({required super.backend});
}
