import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'audit_service.dart';
import 'care_brand.dart';
import 'care_errors.dart';
import 'care_theme.dart';
import 'care_widgets.dart';
import 'theme_palette.dart';
import 'google_logo.dart';
import 'mediwrist_logo.dart';
import 'password_rule.dart';
import 'sign_in_policy.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  /// A message for the next sign-in screen to show. A turned-away Google
  /// sign-in is handled after this screen has already been swapped out,
  /// so the explanation waits here for the fresh one.
  static final pendingNotice = ValueNotifier<String?>(null);

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _submitting = false;
  bool _obscurePassword = true;
  bool _googleBusy = false;

  static const _tileSize = 60.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = AuthScreen.pendingNotice.value;
      if (notice == null || !mounted) return;
      AuthScreen.pendingNotice.value = null;
      showCareSnack(context, _palette, notice, tone: SnackTone.error, duration: const Duration(seconds: 6));
    });
  }

  /// A second way into an existing account, never a way to make one:
  /// main.dart's _AuthGate turns away any Google account that wasn't
  /// registered in MediWrist before a single screen of the app is built.
  Future<void> _signInWithGoogle() async {
    setState(() => _googleBusy = true);
    try {
      // Always show the account chooser, so a shared phone never signs in
      // the last Google account without asking.
      final provider = GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'});
      final credential = await FirebaseAuth.instance.signInWithProvider(provider);
      // Only a registered account counts as signed in; the gate turns the
      // rest away and logs that instead.
      final providers = credential.user?.providerData.map((p) => p.providerId) ?? const <String>[];
      if (!needsRegistrationCheck(providers)) {
        await AuditService().logEvent(type: 'AUTH', message: 'User signed in with Google');
      }
    } on FirebaseAuthException catch (e) {
      // Closing Google's page is a change of mind, not an error.
      if (const {'canceled', 'cancelled', 'web-context-canceled', 'web-context-cancelled'}.contains(e.code)) return;
      if (!mounted) return;
      final message = switch (e.code) {
        'account-exists-with-different-credential' =>
          'This email is registered with a password. Sign in with your email and password instead.',
        'operation-not-allowed' => 'Google sign-in isn’t turned on for MediWrist yet. Sign in with your email and password.',
        'web-context-already-presented' => 'A Google sign-in page is already open. Finish or close it, then try again.',
        _ => careErrorMessage(e, fallback: 'Couldn’t sign in with Google. Try again, or use your email and password.'),
      };
      showCareSnack(context, _palette, message, tone: SnackTone.error);
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t sign in with Google. Try again, or use your email and password.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  void _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (!_isLogin) {
      final strengthError = passwordProblem(password);
      if (strengthError != null) {
        showCareSnack(context, _palette, strengthError, tone: SnackTone.error);
        return;
      }
    }

    setState(() => _submitting = true);

    try {
      if (_isLogin) {
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
        await AuditService().logEvent(type: 'AUTH', message: 'User signed in');

        // Soft reminder only — not a hard block, so test/admin accounts
        // registered before this feature existed (or with placeholder
        // emails) aren't locked out.
        if (credential.user != null && !credential.user!.emailVerified && mounted) {
          showCareSnack(
            context,
            _palette,
            'Your email isn’t verified yet. Check your inbox, or tap Resend.',
            action: SnackBarAction(label: 'Resend', onPressed: () => credential.user?.sendEmailVerification()),
            duration: const Duration(seconds: 6),
          );
        }
      } else {
        final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
        await credential.user?.sendEmailVerification();
        await AuditService().logEvent(type: 'AUTH', message: 'New account registered');
        if (mounted) {
          showCareSnack(context, _palette, 'Verification email sent to $email');
        }
      }
      // Nothing else to do here — main.dart's StreamBuilder + _AuthGate
      // automatically detect the new auth state. _AuthGate blocks access
      // behind EmailVerificationScreen until the account is verified —
      // Firebase signs a newly-created account in immediately, but that
      // gate is what stops registering from dropping straight into the
      // app, rather than this screen forcing a separate sign-out/sign-in
      // round trip.
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(
            e,
            fallback: _isLogin
                ? "Couldn’t sign in. Check your email and password, then try again."
                : "Couldn’t create the account. Check your email and password, then try again.",
          ),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      showCareSnack(context, _palette, 'Enter your email above first, then tap “Forgot password?”');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        showCareSnack(context, _palette, 'Password reset link sent to $email');
      }
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: "Couldn’t send the reset link. Check the email address and try again."),
          tone: SnackTone.error,
        );
      }
    }
  }

  /// The sign-in screen runs before any account (and therefore any saved
  /// appearance preference) is available, so it follows the device's own
  /// light/dark setting on the app's default hue. Reading brightness off
  /// MediaQuery means it also re-renders live if the device flips mode.
  AppPalette get _palette => AppPalettes.resolve(
    AppPalettes.defaultHueId,
    isDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    final palette = _palette;
    // Material components on this screen must match the palette it
    // paints with, even if a previous session left another hue selected.
    return Theme(
      data: buildCareTheme(palette),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: careOverlayStyle(palette),
        child: Scaffold(
          backgroundColor: palette.canvas,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                // Centers the form, with the oxygen channel in the free
                // wall below it.
                child: LoginWall(
                  palette: palette,
                  minHeight: viewport.maxHeight,
                  // Builder so the form reads the Theme set just above,
                  // not the app-wide one this State's context sees.
                  child: Builder(builder: (context) => _form(context, palette)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(BuildContext context, AppPalette palette) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LoginPulseHeader(
          palette: palette,
          tileSize: _tileSize,
          tile: MediWristTile(size: _tileSize, color: palette.zone, glyphColor: palette.onZone),
        ),
        const SizedBox(height: 18),
        Semantics(
          header: true,
          child: Text('MediWrist', textAlign: TextAlign.center, style: text.headlineMedium),
        ),
        const SizedBox(height: 6),
        Text(
          _isLogin ? 'Sign in to check on the person you care for.' : 'Create a caregiver account to get started.',
          textAlign: TextAlign.center,
          style: text.bodyLarge!.copyWith(color: palette.inkSoft),
        ),
        const SizedBox(height: 28),
        Plate(
          palette: palette,
          padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  autocorrect: false,
                  style: text.bodyLarge,
                  decoration: const InputDecoration(
                    labelText: 'Email address',
                    hintText: 'name@example.com',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: [_isLogin ? AutofillHints.password : AutofillHints.newPassword],
                  style: text.bodyLarge,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    helperText: _isLogin ? null : passwordRuleHint,
                    helperMaxLines: 2,
                    suffixIcon: Tooltip(
                      message: _obscurePassword ? 'Show password' : 'Hide password',
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                        onLongPressStart: (_) => setState(() => _obscurePassword = false),
                        onLongPressEnd: (_) => setState(() => _obscurePassword = true),
                        child: SizedBox.square(
                          dimension: 48,
                          child: Icon(_obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                        ),
                      ),
                    ),
                  ),
                ),
                if (_isLogin)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot password?')),
                  )
                else
                  const SizedBox(height: 18),
                const SizedBox(height: 4),
                FilledButton(
                  onPressed: (_submitting || _googleBusy) ? null : _submit,
                  child: _submitting
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: palette.inkFaint),
                        )
                      : Text(_isLogin ? 'Sign in' : 'Create account'),
                ),
                // Only for signing in: Google can't create an account here.
                if (_isLogin) ...[
                  const SizedBox(height: 16),
                  _OrRule(palette: palette),
                  const SizedBox(height: 16),
                  _GoogleButton(
                    palette: palette,
                    busy: _googleBusy,
                    onPressed: (_submitting || _googleBusy) ? null : _signInWithGoogle,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        TextButton(
          onPressed: () => setState(() => _isLogin = !_isLogin),
          child: Text(
            _isLogin ? 'New here? Create an account' : 'Already have an account? Sign in',
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }
}

/// "or" between two hairlines, separating the two ways in.
class _OrRule extends StatelessWidget {
  final AppPalette palette;
  const _OrRule({required this.palette});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(color: palette.hairline, height: 1));
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('or', style: Theme.of(context).textTheme.bodySmall),
        ),
        line,
      ],
    );
  }
}

/// Google's sign-in button: the official "G" and wording, on a neutral
/// plate with the control edge, which is how Google's guidelines want a
/// light or dark "neutral" button. Roboto Medium for the label, as those
/// guidelines ask; everything around it stays in the app's own type.
class _GoogleButton extends StatelessWidget {
  final AppPalette palette;
  final bool busy;
  final VoidCallback? onPressed;

  const _GoogleButton({required this.palette, required this.busy, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: p.plate,
        foregroundColor: p.ink,
        disabledForegroundColor: p.inkFaint,
        side: BorderSide(color: p.edge),
        textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 16, fontWeight: FontWeight.w500),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GoogleLogo(size: 20),
          const SizedBox(width: 12),
          Flexible(child: Text(busy ? 'Signing in…' : 'Sign in with Google', textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
