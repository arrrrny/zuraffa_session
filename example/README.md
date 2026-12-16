# zuraffa_session

Portable session management for Zuraffa — cookies, storage entries and
import/export of a session as a portable artifact.

## Save, load and export a session

```dart
import 'dart:io';

import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

Future<void> main() async {
  final store = FileSessionStore(Directory('/tmp/sessions'));
  final manager = SessionManager(port: store);
  final context = ZfaContext.root();

  final session = PortableSession.fromTrusted(
    id: 'example',
    name: 'Example',
    origin: 'https://example.com',
    createdAt: DateTime.now().millisecondsSinceEpoch,
    updatedAt: DateTime.now().millisecondsSinceEpoch,
    cookies: [
      CookieEntry.fromTrusted(
        name: 'sid',
        value: 'abc123',
        domain: '.example.com',
        path: '/',
        expiresAt: null,
        secure: true,
        httpOnly: true,
      ),
    ],
    storage: const [],
  );

  await manager.save(session, context);

  final artifact = await manager.export('example', context);
  final restored = await manager.import(artifact.valueOrNull!, context);
}
```

## Validate a session

```dart
final violations = SessionValidator().validateViolations(session);
if (violations.isNotEmpty) {
  for (final violation in violations) {
    // ignore: avoid_print
    print('${violation.pointer}: ${violation.message}');
  }
}
```

## Composition through the module

```dart
import 'dart:io';

import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

Future<void> run(Directory storeDir, SecureStoragePort secrets) async {
  final module = SessionModule(storeDir: storeDir, secrets: secrets);
  final started = await module.start(ZfaContext.root());
  if (started.isErr) throw StateError('${started.errorOrNull}');
  final scope = module.scope!;
  // scope.port / scope.manager / scope.service are the typed services.
  await module.stop(); // flushes and closes the injected storage seam
}
```
