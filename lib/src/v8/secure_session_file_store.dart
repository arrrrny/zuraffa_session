import 'dart:convert';
import 'dart:io';

import 'package:zuraffa/zuraffa.dart';

import 'session_failure.dart';
import 'session_metadata.dart';
import 'session_snapshot.dart';
import 'session_store_port.dart';

/// File-backed secure [SessionStorePort] (SES-V8-000, AC2/AC3).
///
/// The sensitive material (cookies, storage, credentials) is serialized to a
/// JSON envelope and written through a [SecureStoragePort] — the at-rest
/// encryption seam — so the raw secret bytes never sit in a plaintext file, a
/// `ZfaStore`, a UI document, a log or an exception. The non-sensitive
/// metadata is mirrored to a sibling `*.meta.json` file so a UI/store may list
/// sessions without ever touching the secure envelope.
///
/// A corrupt secure entry surfaces a typed [SessionFailure] with code
/// `corrupt`; a crash mid-write leaves either the prior envelope or a `.tmp`
/// that is ignored on read — never a half-written session.
class SecureSessionFileStore implements SessionStorePort {
  final Directory root;
  final SecureStoragePort secrets;

  SecureSessionFileStore({required this.root, required this.secrets});

  Directory get _dir => Directory('${root.path}/sessions');

  File _metaFor(String id) => File('${_dir.path}/$id.meta.json');

  String _secureKey(String id) => 'session:$id';

  @override
  Future<void> save(SessionSnapshot snapshot, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    await _dir.create(recursive: true);
    final id = snapshot.metadata.id;
    // Sensitive material -> encrypted secure store.
    await secrets.write(_secureKey(id), snapshot.toSecureJson());
    // Non-sensitive metadata -> plaintext mirror for UI/store listing.
    final metaTmp = File('${_metaFor(id).path}.tmp');
    await metaTmp.writeAsString(
      jsonEncode(snapshot.toMetadataDocument()),
      flush: true,
    );
    await metaTmp.rename(_metaFor(id).path);
  }

  @override
  Future<SessionSnapshot?> load(String id, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    final Map<String, dynamic>? envelope;
    try {
      envelope = await secrets.read(_secureKey(id));
    } on SecureStorageException {
      throw SessionFailure.corrupt(id);
    }
    if (envelope == null) return null;
    try {
      final snapshot = SessionSnapshot.fromSecureJson(envelope);
      if (snapshot.metadata.isExpired()) return null;
      return snapshot;
    } on SessionFailure {
      rethrow;
    } catch (_) {
      throw SessionFailure.corrupt(id);
    }
  }

  @override
  Future<bool> delete(String id, {required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    final removed = await secrets.remove(_secureKey(id));
    final meta = _metaFor(id);
    if (await meta.exists()) {
      try {
        await meta.delete();
      } on FileSystemException {
        // best-effort; the secure entry is the source of truth.
      }
    }
    return removed;
  }

  @override
  Future<List<SessionSnapshot>> listAll({required ZfaContext ctx}) async {
    ctx.cancellation.throwIfCancelled();
    // Listing reads the plaintext metadata mirror only — never the secure
    // envelope — so a UI/store can enumerate without touching secrets (AC3).
    if (!await _dir.exists()) return const [];
    final out = <SessionSnapshot>[];
    await for (final entity in _dir.list()) {
      if (entity is! File || !entity.path.endsWith('.meta.json')) continue;
      try {
        final meta =
            jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
        final metadata = SessionMeta.fromJson(meta);
        if (metadata.isExpired()) continue;
        out.add(
          SessionSnapshot(
            metadata: metadata,
            cookies: const [],
            partitions: const [],
            credentials: const {},
          ),
        );
      } catch (_) {
        // A corrupt metadata mirror is skipped, never fatal (AC2).
      }
    }
    out.sort((a, b) => a.metadata.updatedAt.compareTo(b.metadata.updatedAt));
    return out;
  }
}
