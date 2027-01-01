import 'package:test/test.dart';
import 'package:zuraffa_core/runtime.dart';
import 'package:zuraffa_session/zuraffa_session.dart';

/// Both barrels are imported WITHOUT `hide`: the kernel's ZFC-020
/// [SessionService] and this package's [SecureSessionService] coexist.
void main() {
  test(
    'SecureSessionService is importable beside the kernel SessionService',
    () {
      final SessionService? kernel = null;
      final SecureSessionService? ours = null;
      expect(kernel, isNull);
      expect(ours, isNull);
    },
  );
}
