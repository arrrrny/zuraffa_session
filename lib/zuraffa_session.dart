/// zuraffa_session — portable browser sessions for the Zuraffa ecosystem.
///
/// A standalone Dart package providing self-contained units of webview
/// state (cookies + DOM storage) that persist to a relocatable store and
/// reload into a webview for a specific site. Built with the zfa
/// clean-architecture toolchain; the [SessionPort] surface exposes a
/// general session contract (save/load/list/delete) independent of browser
/// internals, with every official port taking a trailing [ZfaContext] and
/// returning `Result<T, AppFailure>`.
///
/// Composition is module-based, never a global locator:
///
/// ```dart
/// final module = SessionModule(
///   storeDir: Directory('/sessions'),
///   secrets: myPersistentSecureStorage,
/// );
/// await ZuraffaBootstrap.run(modules: [module]);
/// final sessions = module.scope!.port;
/// await sessions.save(session, ZfaContext.root());
/// final restored = await sessions.load(session.id, ZfaContext.root());
/// ```
library;

// Domain — the general session contract and generated entities.
export 'src/domain/session/session_port.dart';
export 'src/domain/entities/cookie_entry/cookie_entry.dart';
export 'src/domain/entities/storage_entry/storage_entry.dart';
export 'src/domain/entities/portable_session/portable_session.dart';
export 'src/domain/entities/portable_session_artifact/portable_session_artifact.dart';

// Validation — consistency checks for save/import.
export 'src/domain/validation/session_validator.dart';

// Transport — artifact bundle + codec for moving sessions across consumers.
export 'src/data/transport/session_artifact_codec.dart';

// Facade + transport use cases — the consumer-facing whole-API surface.
export 'src/domain/session/session_manager.dart';
export 'src/domain/usecases/transport/export_session_usecase.dart';
export 'src/domain/usecases/transport/import_session_usecase.dart';

// Data — the file-backed store.
export 'src/data/session/file_session_store.dart'
    show FileSessionStore, SessionFileException;

// DI — the SessionModule composition unit and its typed scope.
export 'src/di/session/session_module.dart';
export 'src/di/session/session_scope.dart';

// v8 secure session boundary (SES-V8-000) — typed ports, secure persistence,
// adapters, mock backend and zikzak_session-era migration.
export 'src/v8/session_failure.dart';
export 'src/v8/session_metadata.dart';
export 'src/v8/session_material.dart';
export 'src/v8/session_snapshot.dart';
export 'src/v8/session_telemetry.dart';
export 'src/v8/session_store_port.dart';
export 'src/v8/secure_storage_port.dart';
export 'src/v8/in_memory_session_store.dart';
export 'src/v8/secure_session_file_store.dart';
export 'src/v8/session_service.dart';
export 'src/v8/session_adapters.dart';
export 'src/v8/mock_session_backend.dart';
export 'src/v8/zikzak_session_migrator.dart';
