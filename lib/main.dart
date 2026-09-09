import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';
import 'auth_screen.dart';
import 'email_verification_screen.dart';
import 'home_screen.dart';
import 'notification_service.dart';
import 'app_theme.dart';
import 'theme_controller.dart';
import 'theme_palette.dart';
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

  ThemeData _buildTheme(AppPalette palette) {
    final brightness = palette.isDark ? Brightness.dark : Brightness.light;
    return ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: brightness,
      ).copyWith(
        primary: palette.primary,
        surface: palette.bgMid,
        error: AppColors.danger,
      ),
      // Inter as the app-wide default — every existing Text widget
      // that doesn't explicitly set its own fontFamily inherits this
      // automatically, so this one line lifts typography across the
      // whole app without touching every screen individually.
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: AppText.themeFor(
        foreground: palette.foreground,
        slate: palette.slate,
        slateLight: palette.slateLight,
      ),
      scaffoldBackgroundColor: palette.bgMid,
      // Patient screens paint their own frosted surfaces over an ambient
      // gradient, so the stock opaque card/divider fills would only ever
      // show through as seams.
      dividerColor: palette.primaryMist,
      splashFactory: InkSparkle.splashFactory,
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
            theme: _buildTheme(_themeController.palette),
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

  bool get _isDemoExempt =>
      widget.user.email?.toLowerCase() == _AuthGate._demoExemptEmail;

  @override
  Widget build(BuildContext context) {
    if (_verified || _isDemoExempt) {
      return _RoleGate(user: widget.user);
    }
    return FutureBuilder<bool>(
      future: _isAdminFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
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
class _RoleGate extends StatelessWidget {
  final User user;
  const _RoleGate({required this.user});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _checkIsAdmin(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          // If the admin check itself fails (e.g. a rules issue), fail
          // safe into the patient view rather than getting stuck.
          return const HomeScreen();
        }

        if (snapshot.data == true) {
          return AdminDashboard(
            adminEmail: user.email ?? '',
            onLogout: () async {
              // Signing out here is enough — the StreamBuilder above
              // automatically swaps back to AuthScreen once the auth
              // state changes.
              await FirebaseAuth.instance.signOut();
            },
          );
        }

        return const HomeScreen();
      },
    );
  }
}