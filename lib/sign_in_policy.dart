/// Who may come in through "Sign in with Google".
///
/// Google is only a second way into an account that already exists in
/// MediWrist; it never creates one. Firebase, left to itself, would: a
/// Google sign-in for an email it has never seen quietly makes a new
/// account. So `_AuthGate` in main.dart checks sign-ins with these rules
/// before any of the app is built.
///
/// An account is registered if it was made by registering in the app,
/// which gives it a password sign-in and a `registered` marker on its
/// profile (see ProfileService.markRegistered), or if it's an admin's.
/// The marker matters because the password isn't permanent: when an
/// unverified @gmail.com account signs in with Google, Firebase's
/// trusted-provider rule replaces the unverified password with Google,
/// leaving an account that is registered but has only google.com.
library;

/// Whether an account has to prove it's registered before the app opens:
/// anything without a password sign-in. Fails closed, so an empty or
/// unfamiliar provider list is checked too.
bool needsRegistrationCheck(Iterable<String> providerIds) => !providerIds.contains('password');

/// Whether this very sign-in created the account. Firebase stamps a new
/// account's first sign-in with its creation time, so the two server
/// timestamps agree; the phone's own clock isn't involved. An account made
/// this way was never registered, and is removed rather than left behind.
bool createdByThisSignIn(DateTime? created, DateTime? lastSignIn) =>
    created != null && lastSignIn != null && lastSignIn.difference(created).abs() < const Duration(seconds: 2);

const googleNotRegisteredNotice =
    'This Google account isn’t registered with MediWrist. Sign in with your email and password, or create an account first.';

const googleCheckFailedNotice = 'Couldn’t check this Google account. Check your connection and try again.';
