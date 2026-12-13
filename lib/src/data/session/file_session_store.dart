import 'dart:convert';
import 'dart:io';

import 'package:zuraffa_core/runtime.dart';

import '../../domain/entities/portable_session/portable_session.dart';
import '../../domain/entities/portable_session_artifact/portable_session_artifact.dart';
import '../../domain/session/session_port.dart';
import '../../session_guard.dart';

/// File-backed [SessionPort] (spec FR-006/FR-008/FR-009).
///
/// Each session lives as one JSON file under `<storeDir>/sessions/`, making
/// every session a self-contained, copyable, relocatable unit that any
/// consumer sharing the package and store path can read (US3). Writes are
/// atomic (temporary file + rename), so a mid-write crash leaves either
/// the old session or an ignored `.tmp` — never a half-written file. A
/// corrupt session file is skipped and reported; it never takes other
/// sessions down with it (SC-005).
///
/// Every method observes the trailing [ZfaContext] and reports through
/// `Result<T, AppFailure>`: cancellation is an `Err` carrying the context's
/// typed failure, and a filesystem error is an `Err` carrying
/// [AppFailure.storage] (SES-V8-000).
class FileSessionStore implements SessionPort {
  /// Root directory holding the `sessions/` subdirectory.
  final Directory storeDir;

  /// Errors encountered by the most recent [load]/[list] call (cleared at
  /// its start), so operators can report skipped sessions while the API
  /// itself never fails on corrupt data.
  final List<String> lastReadErrors = [];

  FileSessionStore(this.storeDir);

  Directory get sessionsDirectory => Directory('${storeDir.path}/sessions');

  File _fileFor(String id) => File('${sessionsDirectory.path}/$id.json');

  @override
  Future<Result<void, AppFailure>> save(
    PortableSession session,
    ZfaContext context,
  ) => sessionGuard(context, () async {
    final target = _fileFor(session.id);
    final tmp = File('${target.path}.tmp');
    // Atomic write: the rename is the commit point.
    final map = session.toWire();
    // Embed the format version so a future reader can reject unsupported
    // formats (spec FR-011). Absent version = legacy (tolerated).
    map['formatVersion'] = PortableSessionArtifact.version;
    try {
      await sessionsDirectory.create(recursive: true);
      await tmp.writeAsString(jsonEncode(map), flush: true);
      await tmp.rename(target.path);
    } on FileSystemException {
      throw AppFailure.storage(
        message: 'The session could not be written.',
        code: 'session.write',
      );
    }
  });

  @override
  Future<Result<PortableSession?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => sessionGuard<PortableSession?>(context, () async {
    lastReadErrors.clear();
    final file = _fileFor(id);
    final bool exists;
    try {
      exists = await file.exists();
    } on FileSystemException {
      throw AppFailure.storage(
        message: 'The session could not be read.',
        code: 'session.read',
      );
    }
    if (!exists) return null;
    try {
      return _decode(await file.readAsString());
    } on SessionFileException catch (error) {
      lastReadErrors.add(error.message);
      return null;
    } on FormatException {
      lastReadErrors.add('Session "$id" is corrupt and was skipped.');
      return null;
    } on FileSystemException {
      lastReadErrors.add('Session "$id" could not be read.');
      return null;
    }
  });

  @override
  Future<Result<List<PortableSession>, AppFailure>> list(ZfaContext context) =>
      sessionGuard(context, () async {
        lastReadErrors.clear();
        final sessions = <PortableSession>[];
        try {
          if (!await sessionsDirectory.exists())
            return const <PortableSession>[];
          await for (final entity in sessionsDirectory.list()) {
            if (entity is! File) continue;
            final path = entity.path;
            // The atomic-write temp files are ignored everywhere.
            if (path.endsWith('.tmp')) continue;
            if (!path.endsWith('.json')) continue;
            try {
              sessions.add(_decode(await File(path).readAsString()));
            } on SessionFileException {
              // Corrupt session: record and skip — the other sessions stay
              // intact and loadable (FR-009 / SC-005).
              lastReadErrors.add(
                'Session file "$path" is corrupt and was skipped.',
              );
            } on FormatException {
              lastReadErrors.add(
                'Session file "$path" is corrupt and was skipped.',
              );
            } on FileSystemException {
              lastReadErrors.add('Session file "$path" could not be read.');
            }
          }
        } on FileSystemException {
          throw AppFailure.storage(
            message: 'The sessions directory could not be read.',
            code: 'session.list',
          );
        }
        sessions.sort((a, b) => a.updatedAt.compareTo(b.updatedAt));
        return sessions;
      });

  @override
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context) =>
      sessionGuard(context, () async {
        final file = _fileFor(id);
        try {
          if (!await file.exists()) return false;
          await file.delete();
          return true;
        } on FileSystemException {
          return false;
        }
      });

  /// Decodes and validates one session file's content.
  PortableSession _decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const SessionFileException('session file is not a JSON object');
    }
    final version = decoded['formatVersion'];
    if (version is int && version > PortableSessionArtifact.version) {
      throw SessionFileException(
        'unsupported session format version: $version',
      );
    }
    final id = decoded['id'];
    if (id is! String || id.isEmpty) {
      throw const SessionFileException('session file has no valid id');
    }
    // A corrupt/legacy wire payload is a typed store failure, never a raw
    // BoundaryErr/StateError — the typed-failure guarantee holds at the
    // trust boundary (the store's load/list catch SessionFileException).
    return PortableSession.fromWire(decoded).fold(
      (session) => session,
      (_) =>
          throw const SessionFileException('session wire payload is corrupt'),
    );
  }
}

/// Recoverable store-level error (corrupt/unreadable session data).
class SessionFileException implements Exception {
  final String message;
  const SessionFileException(this.message);

  @override
  String toString() => 'SessionFileException: $message';
}
