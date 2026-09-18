import 'dart:async';
import 'package:firebase_core/firebase_core.dart';

/// Turns a failure into a sentence a caregiver can act on: what went wrong
/// and what to do next. Raw exception text ("[firebase_auth/invalid-
/// credential] The supplied auth credential is incorrect…") means nothing
/// to someone checking on a parent, so it never reaches the screen.
///
/// [fallback] names the action that failed, for anything not recognised
/// below. [wrongPassword] replaces the default sign-in wording where the
/// caregiver only typed a password (changing it, deleting the account).
String careErrorMessage(Object error, {required String fallback, String? wrongPassword}) {
  const offline = "Couldn’t connect. Check your internet connection and try again.";
  if (error is TimeoutException) return offline;
  if (error is! FirebaseException) return fallback;

  switch (error.code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'INVALID_LOGIN_CREDENTIALS':
      return wrongPassword ?? "That email and password don’t match. Check both and try again.";
    case 'user-not-found':
      return 'No account uses that email. Check the spelling, or create an account.';
    case 'invalid-email':
      return "That email address doesn’t look right. Check it and try again.";
    case 'email-already-in-use':
      return 'An account already uses this email. Sign in instead, or reset the password.';
    case 'weak-password':
      return 'That password is too easy to guess. Choose a longer one and try again.';
    case 'user-disabled':
      return 'This account has been turned off. Contact your MediWrist administrator.';
    case 'too-many-requests':
      return 'Too many attempts. Wait a few minutes, then try again.';
    case 'requires-recent-login':
      return 'For your security, log out and sign back in, then try again.';
    case 'network-request-failed':
    case 'network-error':
    case 'disconnected':
    case 'unavailable':
      return offline;
    case 'permission-denied':
      return "This account isn’t allowed to do that. Contact your MediWrist administrator.";
    default:
      return fallback;
  }
}
