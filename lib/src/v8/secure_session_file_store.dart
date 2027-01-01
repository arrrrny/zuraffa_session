import 'dart:convert';
import 'dart:io';

import 'package:zorphy_annotation/zorphy_annotation.dart';
import 'package:zuraffa_core/runtime.dart';

import '../session_guard.dart';
import 'secure_storage_port.dart';
import 'session_failure.dart';
import 'session_material.dart';
import 'session_metadata.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// File-backed secure [SessionStorePort] (SES-V8-000, AC2/AC3).
///
/// The sensitive material (cookies, storage, credentials) is serialized to a
/// JSON envelope and written through a [SecureStoragePort] — the at-rest
/// encryption seam — so the raw secret bytes never sit in a plaintext file, a
/// `ZfaStore`, a UI document, a log or a failure. The non-sensitive metadata
/// is mirrored to a sibling `*.meta.json` file under `<root>/secure/` so a
/// UI/store may list sessions without ever touching the secure envelope, and
/// the plaintext mirror never collides with the portable session files under
/// `<root>/sessions/`.
///
/// A corrupt secure entry is an `Err` carrying `session.corrupt`; a crash
/// mid-write leaves either the prior envelope or a `.tmp` that is ignored on
/// read — never a half-written session.
///
/// The mirror is removed before the envelope on delete; a mirror without an
/// envelope reads as `session.corrupt`.
class SecureSessionFileStore implements SessionStorePort {
  final Directory root;
  final SecureStoragePort secrets;

  SecureSessionFileStore({required this.root, required this.secrets});

  Directory get _dir => Directory('${root.path}/secure');

  File _metaFor(String id) => File('${_dir.path}/$id.meta.json');

  String _secureKey(String id) => 'session:$id';

  @override
  Future<Result<void, AppFailure>> save(
    SessionSnapshot snapshot,
    ZfaContext context,
  ) => sessionGuard(context, () async {
    try {
      await _dir.create(recursive: true);
    } on FileSystemException {
      throw AppFailure.storage(
        message: 'The session metadata directory could not be created.',
        code: 'session.write',
      );
    }
    final id = snapshot.metadata.id;
    // Sensitive material -> encrypted secure store.
    final written = await secrets.write(_secureKey(id), snapshot.toWire());
    if (written.isErr) throw written.errorOrNull!;
    // Non-sensitive metadata -> plaintext mirror for UI/store listing.
    final metaTmp = File('${_metaFor(id).path}.tmp');
    try {
      await metaTmp.writeAsString(
        jsonEncode(snapshot.toMetadataDocument()),
        flush: true,
      );
      await metaTmp.rename(_metaFor(id).path);
    } on FileSystemException {
      await secrets.remove(_secureKey(id));
      throw AppFailure.storage(
        message: 'The session metadata could not be written.',
        code: 'session.write',
      );
    }
  });

  @override
  Future<Result<SessionSnapshot?, AppFailure>> load(
    String id,
    ZfaContext context,
  ) => sessionGuard<SessionSnapshot?>(context, () async {
    final envelope = await secrets.read(_secureKey(id));
    if (envelope.isErr) throw envelope.errorOrNull!;
    final data = envelope.valueOrNull;
    if (data == null) {
      // A mirror without its envelope is a broken pair (lost key, partial
      // delete), not an absent session.
      if (await _metaFor(id).exists()) throw SessionFailures.corrupt(id);
      return null;
    }
    try {
      final snapshot = SessionSnapshot.fromWire(
        data,
        mode: ZorphyWireMode.strict,
      ).getOrThrow();
      if (snapshot.metadata.isExpired()) return null;
      if (snapshot.metadata.id != id) {
        throw SessionFailures.corrupt(id);
      }
      return snapshot;
    } catch (_) {
      throw SessionFailures.corrupt(id);
    }
  });

  @override
  Future<Result<bool, AppFailure>> delete(String id, ZfaContext context) =>
      sessionGuard(context, () async {
        // The mirror is the index: remove it first so a later envelope failure
        // can never leave a listed session without its secret half.
        final meta = _metaFor(id);
        try {
          if (await meta.exists()) await meta.delete();
        } on FileSystemException {
          throw AppFailure.storage(
            message: 'The session metadata could not be deleted.',
            code: 'session.delete',
          );
        }
        final removed = await secrets.remove(_secureKey(id));
        if (removed.isErr) throw removed.errorOrNull!;
        return removed.valueOrNull ?? false;
      });

  @override
  Future<Result<List<SessionSnapshot>, AppFailure>> listAll(
    ZfaContext context,
  ) => sessionGuard(context, () async {
    // Listing reads the plaintext metadata mirror only — never the secure
    // envelope — so a UI/store can enumerate without touching secrets (AC3).
    final out = <SessionSnapshot>[];
    try {
      if (!await _dir.exists()) return const <SessionSnapshot>[];
      await for (final entity in _dir.list()) {
        if (entity is! File || !entity.path.endsWith('.meta.json')) continue;
        try {
          final meta =
              jsonDecode(await entity.readAsString()) as Map<String, Object?>;
          final metadata = SessionMeta.fromWire(
            meta,
            mode: ZorphyWireMode.strict,
          ).getOrThrow();
          if (metadata.isExpired()) continue;
          out.add(
            SessionSnapshot.fromTrusted(
              metadata: metadata,
              cookies: const <CookieRecord>[],
              partitions: const <StoragePartition>[],
              credentials: const <String, String>{},
            ),
          );
        } catch (_) {
          // A corrupt metadata mirror is skipped, never fatal (AC2).
        }
      }
    } on FileSystemException {
      throw AppFailure.storage(
        message: 'The secure session directory could not be read.',
        code: 'session.list',
      );
    }
    out.sort((a, b) => a.metadata.updatedAt.compareTo(b.metadata.updatedAt));
    return out;
  });
}
