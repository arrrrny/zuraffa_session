import 'package:zuraffa_core/runtime.dart';

/// Runs [body] under a cooperative cancellation checkpoint and normalizes the
/// outcome into a [Result] (SES-V8-000).
///
/// A cancelled, expired or over-budget context is an [Err] carrying its typed
/// [AppFailure] (never a thrown [ZfaContextAbortedException]); a typed
/// [AppFailure] raised inside [body] is likewise returned as an [Err]. A raw
/// error still escapes: normalizing it is the boundary implementation's job,
/// not this helper's.
Future<Result<T, AppFailure>> sessionGuard<T>(
  ZfaContext context,
  Future<T> Function() body,
) async {
  try {
    context.throwIfCancelled();
    return Ok<T, AppFailure>(await body());
  } on ZfaContextAbortedException catch (aborted) {
    return Err<T, AppFailure>(aborted.failure);
  } on AppFailure catch (failure) {
    return Err<T, AppFailure>(failure);
  }
}
