import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';
import 'audit_service.dart';
import 'auth_screen.dart';
import 'email_verification_screen.dart';
import 'home_screen.dart';
import 'notification_service.dart';
import 'profile_service.dart';
import 'sign_in_policy.dart';
import 'app_theme.dart';
import 'care_brand.dart';
import 'care_theme.dart';
import 'care_widgets.dart';
import 'theme_controller.dart';
import 'Admin section/admin_dashboard.dart';
import 'package:firebase_auth/firebase_auth.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Must be registered before runApp so FCM can wake this handler
  // even when the app isn't in the foreground.
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  /// The theme lives above MaterialApp rather than inside HomeScreen so
  /// that Flutter's own Material defaults — switch tracks, dialog and
  /// menu surfaces, text selection handles, the ripple color — resolve
  /// against the *selected* appearance. Held here, they can't disagree
  /// with the palette the screens paint themselves with.
  final ThemeController _themeController = ThemeController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _themeController.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _themeController.dispose();
    super.dispose();
  }

  /// Keeps the "System" appearance option honest — without this, flipping
  /// the device to dark mode would only take effect on the next cold start.
  @override
  void didChangePlatformBrightness() {
    super.didChangePlatformBrightness();
    _themeController.setPlatformBrightness(
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: ListenableBuilder(
        listenable: _themeController,
        builder: (context, _) {
          return MaterialApp(
            title: 'MediWrist',
            debugShowCheckedModeBanner: false,
            theme: buildCareTheme(_themeController.palette),
            // StreamBuilder listens live to Firebase auth state. If a user
            // logs in, it switches screens instantly. The actual
            // Admin-vs-Patient routing decision happens inside _RoleGate
            // below, once per signed-in user — doing it here (rather than
            // inside AuthScreen) avoids a race condition where AuthScreen
            // gets unmounted the instant this StreamBuilder reacts to the
            // new auth state, before any post-login logic in AuthScreen
            // could finish running.
            home: StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return _AuthGate(user: snapshot.data!);
                }
                return const AuthScreen(); // Logged out? Show Login page.
              },
            ),
          );
        },
      ),
    );
  }
}

// Same database URL used everywhere else in the app.
const _databaseUrl = 'https://mediwrist-f35e9-default-rtdb.asia-southeast1.firebasedatabase.app';

Future<bool> _checkIsAdmin(String uid) async {
  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: _databaseUrl,
  ).ref();
  final snapshot = await db.child('admins/$uid').get();
  return snapshot.exists && snapshot.value == true;
}

/// Sits between sign-in and the real app: blocks access until the
/// account's email is verified, so a made-up address can't be used to
/// register and immediately reach patient data.
///
/// Admin accounts are exempt from the check — becoming an admin already
/// requires a trusted grant (another admin, or the Firebase console for
/// the first one), so the fake-email risk this guards against doesn't
/// apply to them, and gating them here would risk locking an admin out
/// with no way back in if their account predates this requirement.
///
/// TEMPORARY: test@mediwrist.com is also exempt — it's a demo account
/// with pre-seeded vitals/history data, used with an unverifiable email.
/// Remove this once the demo no longer needs it.
///
/// _verified is seeded once from this User's emailVerified value each
/// time the auth stream emits (i.e. on every sign-in) and never flipped
/// locally — EmailVerificationScreen signs the account back out the
/// moment it detects verification, rather than continuing straight in,
/// so the next thing that happens is always a fresh _AuthGate built from
/// a brand new sign-in event, not a local state change on this one.
class _AuthGate extends StatefulWidget {
  final User user;
  const _AuthGate({required this.user});

  static const _demoExemptEmail = 'test@mediwrist.com';

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final bool _verified = widget.user.emailVerified;
  late final Future<bool> _isAdminFuture = _checkIsAdmin(widget.user.uid);
  late final Future<bool> _registeredFuture = _checkRegistered();
  bool _turningAway = false;

  bool get _isDemoExempt =>
      widget.user.email?.toLowerCase() == _AuthGate._demoExemptEmail;

  /// No password sign-in: this account came in through Google, and has to
  /// prove it's registered (see sign_in_policy.dart).
  bool get _needsRegistrationCheck =>
      needsRegistrationCheck(widget.user.providerData.map((p) => p.providerId));

  /// This sign-in created the account, so nothing ever registered it.
  bool get _createdByThisSignIn =>
      createdByThisSignIn(widget.user.metadata.creationTime, widget.user.metadata.lastSignInTime);

  @override
  void initState() {
    super.initState();
    // Every password account carries the registered marker, including
    // ones registered before the marker existed, so Google can still find
    // it if Firebase later swaps an unverified password for Google.
    if (!_needsRegistrationCheck) {
      unawaited(ProfileService().markRegistered().catchError((Object e) => debugPrint('MediWrist: registered marker: $e')));
    }
  }

  /// Registered (marked at registration) or an admin. A rules refusal to
  /// read either is a "no"; only a failed or slow connection is an error.
  Future<bool> _checkRegistered() async {
    Future<bool> refusedMeansNo(Future<bool> check) => check.catchError((Object e) {
      if (e is FirebaseException && e.code == 'permission-denied') return false;
      throw e;
    });
    final answers = await Future.wait([
      refusedMeansNo(_isAdminFuture),
      refusedMeansNo(ProfileService().isRegistered()),
    ]).timeout(const Duration(seconds: 10));
    return answers.contains(true);
  }

  @override
  Widget build(BuildContext context) {
    if (_needsRegistrationCheck) {
      // Nothing of the app is built until this is settled, so an
      // unregistered account never starts monitoring, saves a
      // notification token or touches patient data.
      final holding = CareHoldingScreen(palette: AppThemeScope.of(context).palette);
      if (_createdByThisSignIn) {
        // No lookup needed: an account this sign-in created can't be
        // registered, and it goes whatever the connection is doing.
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _turnAway(remove: true, notice: googleNotRegisteredNotice),
        );
        return holding;
      }
      return FutureBuilder<bool>(
        future: _registeredFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) return holding;
          if (snapshot.data == true) return _gated(context);
          final notice = snapshot.hasError ? googleCheckFailedNotice : googleNotRegisteredNotice;
          WidgetsBinding.instance.addPostFrameCallback((_) => _turnAway(remove: false, notice: notice));
          return holding;
        },
      );
    }
    return _gated(context);
  }

  /// Sends an unregistered Google sign-in back to the sign-in screen with
  /// an explanation. An account this sign-in created is removed too, so
  /// it can't be used later; an older one is only signed out, since it may
  /// not be this app's to delete.
  Future<void> _turnAway({required bool remove, required String notice}) async {
    if (_turningAway) return;
    _turningAway = true;
    AuthScreen.pendingNotice.value = notice;
    if (notice == googleNotRegisteredNotice) {
      // Best effort, and never allowed to hold up the removal.
      unawaited(AuditService().logEvent(type: 'AUTH', message: 'Google sign-in turned away: account not registered'));
    }
    if (remove) {
      try {
        await widget.user.delete();
      } catch (e) {
        debugPrint('MediWrist: could not remove unregistered Google account: $e');
      }
    }
    await FirebaseAuth.instance.signOut();
  }

  Widget _gated(BuildContext context) {
    if (_verified || _isDemoExempt) {
      return _RoleGate(user: widget.user);
    }
    return FutureBuilder<bool>(
      future: _isAdminFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return CareHoldingScreen(palette: AppThemeScope.of(context).palette);
        }
        if (snapshot.data == true) {
          return _RoleGate(user: widget.user);
        }
        return EmailVerificationScreen(user: widget.user);
      },
    );
  }
}

/// Decides whether a signed-in user should see the Admin Dashboard or
/// the normal patient Home Screen, based on /admins/{uid} in Firebase.
/// The launch sequence plays while that's decided and hands over once
/// both it and the answer are ready.
class _RoleGate extends StatefulWidget {
  final User user;
  const _RoleGate({required this.user});

  @override
  State<_RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<_RoleGate> {
  // Asked once per sign-in, like _AuthGate's check: a fresh future on
  // every rebuild would reset the FutureBuilder and replay the launch.
  late final Future<bool> _isAdminFuture = _checkIsAdmin(widget.user.uid);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isAdminFuture,
      builder: (context, snapshot) {
        return CareLaunchSequence(
          palette: AppThemeScope.of(context).palette,
          destination: _destination(context, snapshot),
        );
      },
    );
  }

  Widget? _destination(BuildContext context, AsyncSnapshot<bool> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return null;

    if (snapshot.hasError) {
      // If the admin check itself fails (e.g. a rules issue), fail
      // safe into the patient view rather than getting stuck.
      return const HomeScreen();
    }

    if (snapshot.data == true) {
      return Theme(
        data: _adminTheme(isDark: AppThemeScope.of(context).isDark),
        child: AdminDashboard(
          adminEmail: widget.user.email ?? '',
          onLogout: () async {
            // Signing out here is enough — the StreamBuilder above
            // automatically swaps back to AuthScreen once the auth
            // state changes.
            await FirebaseAuth.instance.signOut();
          },
        ),
      );
    }

    return const HomeScreen();
  }
}

/// The Material theme the admin console was built against, frozen. The
/// app-wide theme now carries the caregiver design, but the admin screens
/// lean on Material defaults (dialogs, text fields, snack bars, Inter as
/// the default face) and are out of scope for that redesign, so they keep
/// resolving against exactly the values they always had: the original
/// violet palette, following the device's light/dark setting.
ThemeData _adminTheme({required bool isDark}) {
  final brightness = isDark ? Brightness.dark : Brightness.light;
  final primary = isDark ? const Color(0xFF9B8AF0) : AppColors.violet;
  final background = isDark ? const Color(0xFF100F14) : const Color(0xFFEDEAFF);
  return ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
    ).copyWith(
      primary: primary,
      surface: background,
      error: AppColors.danger,
    ),
    fontFamily: GoogleFonts.inter().fontFamily,
    textTheme: AppText.themeFor(
      foreground: isDark ? const Color(0xFFE7E6EC) : AppColors.midnight,
      slate: isDark ? const Color(0xFFA9A6B6) : const Color(0xFF5A5685),
      slateLight: isDark ? const Color(0xFF8B8899) : const Color(0xFF6E6A9A),
    ),
    scaffoldBackgroundColor: background,
    dividerColor: isDark ? const Color(0xFF2C2939) : AppColors.violetMist,
    splashFactory: InkSparkle.splashFactory,
  );
}