import 'dart:io';

import '../../domain/session/session_manager.dart';
import '../../domain/session/session_port.dart';
import '../../data/session/file_session_store.dart';
import '../../v8/secure_session_file_store.dart';
import '../../v8/secure_storage_port.dart';
import '../../v8/session_service.dart';
import '../../v8/session_store_port.dart';

/// The typed, constructor-injected composition root of the session package
/// (SES-V8-000).
///
/// There is no global service locator: a [SessionScope] owns the concrete
/// instances and hands them to whoever needs them through constructor
/// injection. [SessionModule] builds one during its async `start` phase and
/// releases it on `stop`.
class SessionScope {
  SessionScope({
    required Directory storeDir,
    required SecureStoragePort secrets,
    void Function(String message)? onReadError,
  }) : port = FileSessionStore(storeDir, onReadError: onReadError),
       secureStore = SecureSessionFileStore(root: storeDir, secrets: secrets),
       secrets = secrets {
    manager = SessionManager(port: port);
    service = SecureSessionService(store: secureStore);
  }

  /// The relocatable file-backed session port (save/load/list/delete).
  final SessionPort port;

  /// The secure at-rest store for full snapshots.
  final SessionStorePort secureStore;

  /// The at-rest encryption seam.
  final SecureStoragePort secrets;

  /// Facade over [port] plus the transport use cases.
  late final SessionManager manager;

  /// Orchestration service over [secureStore].
  late final SecureSessionService service;
}
