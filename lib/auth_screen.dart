import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'audit_service.dart';
import 'care_brand.dart';
import 'care_errors.dart';
import 'google_logo.dart';
import 'theme/mediwrist_theme.dart';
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final notice = AuthScreen.pendingNotice.value;
      if (notice == null || !mounted) return;
      AuthScreen.pendingNotice.value = null;
      showMwSnack(context, _palette, notice, tone: SnackTone.error, duration: const Duration(seconds: 6));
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
        'operation-not-allowed' =>
          'Google sign-in isn’t turned on for MediWrist yet. Sign in with your email and password.',
        'web-context-already-presented' => 'A Google sign-in page is already open. Finish or close it, then try again.',
        _ => careErrorMessage(e, fallback: 'Couldn’t sign in with Google. Try again, or use your email and password.'),
      };
      showMwSnack(context, _palette, message, tone: SnackTone.error);
    } catch (e) {
      if (mounted) {
        showMwSnack(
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
        showMwSnack(context, _palette, strengthError, tone: SnackTone.error);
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
          showMwSnack(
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
          showMwSnack(context, _palette, 'Verification email sent to $email');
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
        showMwSnack(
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
      showMwSnack(context, _palette, 'Enter your email above first, then tap “Forgot password?”');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        showMwSnack(context, _palette, 'Password reset link sent to $email');
      }
    } catch (e) {
      if (mounted) {
        showMwSnack(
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
    // paints with, even if a previous session left another colourway.
    return Theme(
      data: buildMediWristTheme(palette),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: mwOverlayStyle(palette),
        child: Scaffold(
          backgroundColor: palette.body,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: Mw.space6, vertical: Mw.space6),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: math.max(0, viewport.maxHeight - Mw.space6 * 2)),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 360),
                      // Builder so the form reads the Theme set just above,
                      // not the app-wide one this State's context sees.
                      child: Builder(
                        builder: (context) => MwOnBody(
                          palette: palette,
                          child: Builder(builder: (context) => _form(context, palette)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A quiet welcome: the logo and the name with room around them, then
  /// only what signing in needs, with the other ways in kept light below.
  Widget _form(BuildContext context, AppPalette palette) {
    final theme = Theme.of(context);
    // Everything on this page sits a size down from the app's own screens
    // (the owner's ask, 2026-10-06): slimmer fields and keys, still full
    // 48dp targets.
    return Theme(
      data: theme.copyWith(
        inputDecorationTheme: theme.inputDecorationTheme.copyWith(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: theme.filledButtonTheme.style?.copyWith(
            minimumSize: const WidgetStatePropertyAll(Size(64, Mw.target)),
          ),
        ),
      ),
      child: Builder(builder: (context) => _fields(context, palette)),
    );
  }

  Widget _fields(BuildContext context, AppPalette palette) {
    final theme = Theme.of(context);
    final text = theme.textTheme;
    // Set into a window, the wells take the key face so they still read
    // as places to write.
    // The panel is an ordinary window (by night a deep pane in the
    // colourway's hue); by night it also carries the logo's cyan along its
    // top rim (the owner's "teal glass edge", 2026-10-06), its wells sunk a
    // step darker. By day the wells take the key face.
    final glass = palette.isDark;

    final wellFill = glass ? Color.lerp(palette.window, palette.body, 0.6)! : palette.face;
    final inPanel = theme.copyWith(inputDecorationTheme: theme.inputDecorationTheme.copyWith(fillColor: wellFill));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SignInWelcome(
          palette: palette,
          line: _isLogin ? 'Sign in to your caregiver account' : 'Create a caregiver account to get started.',
        ),
        const SizedBox(height: Mw.space6),
        // The way in, in one panel: the two fields and the key that uses
        // them, so the page reads as one thing to do.
        CustomPaint(
          foregroundPainter: glass ? const _GlassRim(radius: Mw.windowRadius) : null,
          child: MwWindow(
            palette: palette,

            padding: const EdgeInsets.fromLTRB(Mw.space4, Mw.space5, Mw.space4, Mw.space4),
            child: Theme(
              data: inPanel,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MwLabelledField(
                      palette: palette,
                      label: 'Email address',
                      field: TextField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        style: text.bodyLarge,
                        decoration: const InputDecoration(
                          hintText: 'name@example.com',
                          prefixIcon: Icon(Icons.mail_outline_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: Mw.space4),
                    MwLabelledField(
                      palette: palette,
                      label: 'Password',
                      field: TextField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: [_isLogin ? AutofillHints.password : AutofillHints.newPassword],
                        style: text.bodyLarge,
                        decoration: InputDecoration(
                          hintText: _isLogin ? 'Your password' : 'Choose a password',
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
                                dimension: Mw.target,
                                child: Icon(_obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_isLogin)
                      Align(
                        alignment: Alignment.centerRight,
                        // A quiet link at the smaller legend size, so it
                        // doesn't crowd the fields and key around it.
                        child: TextButton(
                          onPressed: _forgotPassword,
                          style: TextButton.styleFrom(
                            textStyle: text.labelMedium,
                            padding: const EdgeInsets.symmetric(horizontal: Mw.space2, vertical: Mw.space2),
                          ),
                          child: const Text('Forgot password?'),
                        ),
                      )
                    else
                      const SizedBox(height: Mw.space4),
                    FilledButton(
                      onPressed: (_submitting || _googleBusy) ? null : _submit,
                      child: _submitting
                          ? SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2.4, color: palette.inkFaint),
                            )
                          : Text(_isLogin ? 'Sign in' : 'Create account'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // Only for signing in: Google can't create an account here.
        if (_isLogin) ...[
          const SizedBox(height: Mw.space5),
          _OrDivider(palette: palette),
          const SizedBox(height: Mw.space5),
          _GoogleButton(
            palette: palette,
            busy: _googleBusy,
            onPressed: (_submitting || _googleBusy) ? null : _signInWithGoogle,
          ),
        ],
        const SizedBox(height: Mw.space3),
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

/// The lit rim along the top of the dark sign-in pane: the logo's cyan,
/// strongest over the middle and gone by the corners, with a faint halo
/// under it, so the pane reads as lit from its edge like the logo's band.
class _GlassRim extends CustomPainter {
  final double radius;
  const _GlassRim({required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final r = radius.clamp(0.0, size.shortestSide / 2);
    final rim = Path()
      ..moveTo(0.75, r)
      ..arcToPoint(Offset(r, 0.75), radius: Radius.circular(r - 0.75))
      ..lineTo(size.width - r, 0.75)
      ..arcToPoint(Offset(size.width - 0.75, r), radius: Radius.circular(r - 0.75));
    Paint stroke(double width, double alpha) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: [
          AppPalettes.logoGlow.withValues(alpha: 0),
          AppPalettes.logoGlow.withValues(alpha: alpha),
          AppPalettes.logoGlow.withValues(alpha: alpha),
          AppPalettes.logoGlow.withValues(alpha: 0),
        ],
        stops: const [0, 0.25, 0.75, 1],
      ).createShader(Offset.zero & size);
    canvas.drawPath(rim.shift(const Offset(0, 1.5)), stroke(6, 0.16));
    canvas.drawPath(rim, stroke(1.75, 1));
  }

  @override
  bool shouldRepaint(_GlassRim old) => old.radius != radius;
}

/// "or" between the two ways in: a rule engraved into the body on either
/// side, and the word pressed into a small recessed pill where they meet,
/// like a label moulded into the unit.
class _OrDivider extends StatelessWidget {
  final AppPalette palette;
  const _OrDivider({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final rule = Expanded(child: MwEngravedRule(palette: p, height: 4, onBody: true));
    return ExcludeSemantics(
      child: Row(
        children: [
          rule,
          const SizedBox(width: Mw.space3),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: p.window,
              shape: MwWellShape(radius: null, shade: p.shade, glint: p.glint, depth: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Mw.space4, vertical: Mw.space1),
              child: Text('or', style: Theme.of(context).textTheme.labelMedium),
            ),
          ),
          const SizedBox(width: Mw.space3),
          rule,
        ],
      ),
    );
  }
}

/// Google's sign-in button: the official "G" and wording on a neutral face
/// key with a control edge, which is how Google's guidelines want a light
/// or dark "neutral" button. Roboto Medium for the label, as those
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
      style: MwKeys.of(
        face: p.face,
        legend: p.ink,
        lipColor: p.lip,
        disabledLegend: p.inkFaint,
        side: BorderSide(color: p.edge),
        textStyle: MwType.googleButtonLabel,
        minimumSize: const Size(64, Mw.target),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const GoogleLogo(size: 20),
          const SizedBox(width: Mw.space3),
          Flexible(child: Text(busy ? 'Signing in…' : 'Sign in with Google', textAlign: TextAlign.center)),
        ],
      ),
    );
  }
}
