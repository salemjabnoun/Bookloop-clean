import 'package:firebase_auth/firebase_auth.dart';

/// An error to show to the student, optionally tied to a form field.
class AppException implements Exception {
  final String message;
  final String? field;

  const AppException(this.message, {this.field});

  /// Turns Firebase (or any) errors into a sentence a student can act on.
  factory AppException.from(Object e) {
    if (e is AppException) return e;
    if (e is FirebaseAuthException) {
      return switch (e.code) {
        'email-already-in-use' =>
          const AppException('An account already uses this email. Log in instead.', field: 'email'),
        'invalid-email' => const AppException('This does not look like an email. Example: name@gmail.com', field: 'email'),
        'user-not-found' =>
          const AppException('No account uses this email. Check it, or create an account.', field: 'email'),
        'wrong-password' || 'invalid-credential' || 'INVALID_LOGIN_CREDENTIALS' => const AppException(
            'The email or the password is wrong. Check both, or reset your password below.',
            field: 'password'),
        'weak-password' => const AppException('Pick a stronger password: at least 8 characters.', field: 'password'),
        'too-many-requests' =>
          const AppException('Too many attempts. Wait a few minutes or reset your password.', field: 'password'),
        'user-disabled' => const AppException('This account was disabled.', field: 'email'),
        'requires-recent-login' => const AppException('Log in again, then retry.'),
        'network-request-failed' => const AppException(_offline),
        _ => AppException((e.message ?? '').length > 5 ? e.message! : 'Something went wrong. Try again.'),
      };
    }
    if (e is FirebaseException) {
      return switch (e.code) {
        'permission-denied' => const AppException('That change isn’t allowed. Pull to refresh and try again.'),
        'unavailable' || 'deadline-exceeded' => const AppException(_offline),
        'not-found' => const AppException('This no longer exists. It may have just been removed.'),
        _ => AppException(e.message ?? 'Something went wrong. Try again.'),
      };
    }
    return const AppException('Something went wrong. Try again.');
  }

  static const _offline = 'Can’t reach BookLoop. Check your connection and try again.';

  @override
  String toString() => message;
}
