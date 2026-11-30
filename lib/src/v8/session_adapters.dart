import 'package:zuraffa/zuraffa.dart';

import 'session_metadata.dart';
import 'session_service.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// The transport-agnostic session contract every adapter consumer programs
/// against (SES-V8-000, AC1).
///
/// HTTP, browser-core and WebView adapters all satisfy this one surface, so a
/// consumer's mock contract test runs unchanged across transports with no
/// private implementation import.
abstract class SessionContract {
  /// Persists [snapshot] (secrets handled by the secure store port).
  Future<void> persist(SessionSnapshot snapshot, {required ZfaContext ctx});

  /// Restores the live snapshot at [id], or `null` when absent/expired.
  Future<SessionSnapshot?> restore(String id, {required ZfaContext ctx});

  /// Lists non-sensitive metadata, optionally scoped to a [profile].
  Future<List<SessionMeta>> sessions({
    String? profile,
    required ZfaContext ctx,
  });

  /// Clears the session at [id].
  Future<void> clear(String id, {required ZfaContext ctx});
}

/// Shared adapter base: every transport adapter is a thin wrapper over a
/// [SessionService] on the same [SessionStorePort] backend.
class _BaseSessionAdapter implements SessionContract {
  _BaseSessionAdapter({required SessionStorePort backend})
    : _service = SessionService(store: backend);

  final SessionService _service;

  @override
  Future<void> persist(SessionSnapshot snapshot, {required ZfaContext ctx}) =>
      _service.save(snapshot, ctx: ctx);

  @override
  Future<SessionSnapshot?> restore(String id, {required ZfaContext ctx}) =>
      _service.load(id, ctx: ctx);

  @override
  Future<List<SessionMeta>> sessions({
    String? profile,
    required ZfaContext ctx,
  }) => _service.list(profile: profile, ctx: ctx);

  @override
  Future<void> clear(String id, {required ZfaContext ctx}) =>
      _service.logout(id, ctx: ctx);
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
