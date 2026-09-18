import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mediwrist/auth_screen.dart';
import 'package:mediwrist/google_logo.dart';
import 'package:mediwrist/sign_in_policy.dart';

/// "Sign in with Google" is a second way into an account registered in
/// MediWrist, never a way to make one. The gate's rules are pinned here,
/// along with the button itself.
void main() {
  group('who Google lets in', () {
    test('a registered account (it has a password) goes straight through', () {
      expect(needsRegistrationCheck(['password', 'google.com']), isFalse);
      expect(needsRegistrationCheck(['password']), isFalse);
    });

    test('an account whose only way in is Google gets checked', () {
      expect(needsRegistrationCheck(['google.com']), isTrue);
    });

    test('fails closed: no password, or providers it doesn\'t know, means checked', () {
      expect(needsRegistrationCheck(const []), isTrue);
      expect(needsRegistrationCheck(['apple.com']), isTrue);
    });

    test('only an account made by this very sign-in is removed, judged on server times', () {
      final signIn = DateTime.utc(2026, 9, 19, 10);
      // Firebase stamps a new account's first sign-in with its creation time.
      expect(createdByThisSignIn(signIn, signIn), isTrue);
      expect(createdByThisSignIn(signIn.subtract(const Duration(milliseconds: 400)), signIn), isTrue);
      // A registered account that Google took over later: never removed,
      // even if it was registered only moments earlier.
      expect(createdByThisSignIn(signIn.subtract(const Duration(seconds: 20)), signIn), isFalse);
      expect(createdByThisSignIn(signIn.subtract(const Duration(days: 30)), signIn), isFalse);
      expect(createdByThisSignIn(null, signIn), isFalse, reason: 'unknown age: never delete');
      expect(createdByThisSignIn(signIn, null), isFalse, reason: 'unknown age: never delete');
    });
  });

  group('the sign-in screen', () {
    tearDown(() => AuthScreen.pendingNotice.value = null);

    testWidgets('offers Google for signing in, not for creating an account', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
      expect(find.text('Sign in with Google'), findsOneWidget);
      expect(find.byType(GoogleLogo), findsOneWidget);

      await tester.ensureVisible(find.text('New here? Create an account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New here? Create an account'));
      await tester.pump();
      expect(find.text('Sign in with Google'), findsNothing);
    });

    testWidgets('explains a turned-away Google sign-in when it opens', (tester) async {
      AuthScreen.pendingNotice.value = googleNotRegisteredNotice;
      await tester.pumpWidget(const MaterialApp(home: AuthScreen()));
      await tester.pump();
      expect(find.text(googleNotRegisteredNotice), findsOneWidget);
      expect(AuthScreen.pendingNotice.value, isNull, reason: 'shown once, then cleared');
    });
  });

  test('the Google "G" is drawn from its path data and fills its 48-unit artboard', () {
    const parts = [
      'M24 9.5c3.54 0 6.71 1.22 9.21 3.6l6.85-6.85C35.9 2.38 30.47 0 24 0 14.62 0 6.51 5.38 2.56 13.22l7.98 6.19C12.43 13.72 17.74 9.5 24 9.5z',
      'M46.98 24.55c0-1.57-.15-3.09-.38-4.55H24v9.02h12.94c-.58 2.96-2.26 5.48-4.78 7.18l7.73 6c4.51-4.18 7.09-10.36 7.09-17.65z',
      'M10.53 28.59c-.48-1.45-.76-2.99-.76-4.59s.27-3.14.76-4.59l-7.98-6.19C.92 16.46 0 20.12 0 24c0 3.88.92 7.54 2.56 10.78l7.97-6.19z',
      'M24 48c6.48 0 11.93-2.13 15.89-5.81l-7.73-6c-2.15 1.45-4.92 2.3-8.16 2.3-6.26 0-11.57-4.22-13.47-9.91l-7.98 6.19C6.51 42.62 14.62 48 24 48z',
    ];
    var bounds = Rect.zero;
    for (final d in parts) {
      bounds = bounds.expandToInclude(svgPath(d).getBounds());
    }
    expect(bounds.left, closeTo(0, 0.5));
    expect(bounds.top, closeTo(0, 0.5));
    expect(bounds.right, closeTo(47, 1.5));
    expect(bounds.bottom, closeTo(48, 0.5));
  });
}
