import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/care_errors.dart';

/// Caregivers see these sentences in place of raw exception text, so the
/// contract is: a known failure gets its plain-language fix, anything else
/// gets the caller's fallback, and the exception's own text never leaks.
void main() {
  const fallback = "Couldn't save the changes. Check your connection and try again.";

  FirebaseAuthException auth(String code) =>
      FirebaseAuthException(code: code, message: 'The supplied auth credential is incorrect, malformed or has expired.');

  test('a wrong sign-in says the email and password do not match', () {
    for (final code in ['invalid-credential', 'wrong-password', 'INVALID_LOGIN_CREDENTIALS']) {
      expect(careErrorMessage(auth(code), fallback: fallback), 'That email and password don’t match. Check both and try again.');
    }
  });

  test('a wrong current password uses the caller\'s wording when given', () {
    const wrong = "Your current password isn't right. Check it and try again.";
    expect(careErrorMessage(auth('wrong-password'), fallback: fallback, wrongPassword: wrong), wrong);
  });

  test('network failures and timeouts both read as offline', () {
    const offline = 'Couldn’t connect. Check your internet connection and try again.';
    expect(careErrorMessage(auth('network-request-failed'), fallback: fallback), offline);
    expect(careErrorMessage(FirebaseException(plugin: 'firebase_database', code: 'unavailable'), fallback: fallback), offline);
    expect(careErrorMessage(TimeoutException('write timed out'), fallback: fallback), offline);
  });

  test('a database permission failure points to the administrator', () {
    final e = FirebaseException(plugin: 'firebase_database', code: 'permission-denied', message: 'Client doesn\'t have permission.');
    expect(careErrorMessage(e, fallback: fallback), contains('administrator'));
  });

  test('unrecognised failures fall back to the caller\'s sentence', () {
    expect(careErrorMessage(auth('internal-error'), fallback: fallback), fallback);
    expect(careErrorMessage(StateError('Bad state: no element'), fallback: fallback), fallback);
    expect(careErrorMessage(Exception('socket closed'), fallback: fallback), fallback);
  });

  test('raw exception text never reaches the caregiver', () {
    final failures = <Object>[
      auth('invalid-credential'),
      auth('internal-error'),
      FirebaseException(plugin: 'firebase_database', code: 'permission-denied', message: 'Client doesn\'t have permission.'),
      StateError('Bad state: no element'),
    ];
    for (final e in failures) {
      final shown = careErrorMessage(e, fallback: fallback);
      expect(shown, isNot(contains('[')), reason: 'plugin/code prefix leaked for $e');
      expect(shown, isNot(contains('firebase')), reason: 'plugin name leaked for $e');
      expect(shown, isNot(contains('Bad state')), reason: 'Dart error text leaked for $e');
      expect(shown, isNot(contains('auth credential')), reason: 'Firebase message leaked for $e');
    }
  });
}
