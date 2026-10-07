import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'care_errors.dart';
import 'mediwrist_logo.dart';
import 'audit_service.dart';
import 'theme/mediwrist_theme.dart';

/// Gate shown right after sign-in when the account's email hasn't been
/// verified yet. Blocks access to patient/admin data until the user taps
/// the link Firebase emailed them — this is what stops a made-up email
/// address from being used to register and immediately reach vitals data.
///
/// Once verified, this screen signs the account back out rather than
/// continuing straight in — registering (or signing in unverified) is
/// deliberately never enough on its own to reach the app; a separate,
/// explicit sign-in is always required afterward.
class EmailVerificationScreen extends StatefulWidget {
  final User user;

  const EmailVerificationScreen({super.key, required this.user});

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  Timer? _pollTimer;
  Timer? _cooldownTimer;
  bool _checking = false;
  bool _resending = false;
  int _resendCooldown = 0;

  @override
  void initState() {
    super.initState();
    // Poll quietly in the background so tapping the link in an email
    // client is enough on its own — no need to switch back to the app.
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _checkVerified(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _cooldownTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkVerified({bool silent = false}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      await widget.user.reload();
      final refreshed = FirebaseAuth.instance.currentUser;
      if (refreshed != null && refreshed.emailVerified) {
        _pollTimer?.cancel();
        if (mounted) {
          showMwSnack(context, _palette, 'Email verified. Please sign in to continue.');
        }
        // Brief pause so the confirmation above is actually visible before
        // signOut() swaps this screen out from under it.
        await Future.delayed(const Duration(milliseconds: 900));
        await FirebaseAuth.instance.signOut();
        return;
      }
      if (!silent && mounted) {
        showMwSnack(context, _palette, 'Not verified yet. Open the link in your email, then try again.');
      }
    } catch (e) {
      if (!silent && mounted) {
        showMwSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: "Couldn’t check whether the email is verified. Try again in a moment."),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_resendCooldown > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      await widget.user.sendEmailVerification();
      await AuditService().logEvent(type: 'AUTH', message: 'Verification email resent');
      if (mounted) {
        showMwSnack(context, _palette, 'Verification email sent again. Check your inbox.');
      }
      _startCooldown();
    } catch (e) {
      if (mounted) {
        showMwSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: "Couldn’t send the email again. Try again in a moment."),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  void _startCooldown() {
    setState(() => _resendCooldown = 30);
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _resendCooldown -= 1;
        if (_resendCooldown <= 0) timer.cancel();
      });
    });
  }

  Future<void> _signOut() async {
    _pollTimer?.cancel();
    // main.dart's outer StreamBuilder swaps back to AuthScreen automatically
    // once this signs out — nothing else to do here.
    await FirebaseAuth.instance.signOut();
  }

  /// Runs before any patient theme preference is loadable (verification
  /// blocks reaching Profile), so — same as AuthScreen — it follows the
  /// device's own light/dark setting on the app's default hue.
  AppPalette get _palette => AppPalettes.resolve(
    AppPalettes.defaultHueId,
    isDark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
  );

  @override
  Widget build(BuildContext context) {
    return EmailVerificationView(
      palette: _palette,
      email: widget.user.email ?? 'your email',
      checking: _checking,
      resending: _resending,
      resendCooldown: _resendCooldown,
      onCheck: () => _checkVerified(),
      onResend: _resend,
      onSignOut: _signOut,
    );
  }
}

/// The verification screen's layout, separate from the Firebase user it
/// polls so it can be previewed and tested on its own.
class EmailVerificationView extends StatelessWidget {
  final AppPalette palette;
  final String email;
  final bool checking;
  final bool resending;
  final int resendCooldown;
  final VoidCallback onCheck;
  final VoidCallback onResend;
  final VoidCallback onSignOut;

  const EmailVerificationView({
    super.key,
    required this.palette,
    required this.email,
    required this.checking,
    required this.resending,
    required this.resendCooldown,
    required this.onCheck,
    required this.onResend,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Theme(
      data: buildMediWristTheme(p),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: mwOverlayStyle(p),
        child: Scaffold(
          backgroundColor: p.body,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(Mw.gutter, Mw.space8, Mw.gutter, Mw.space8),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Builder(builder: _content),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// What was sent and where is read in a window; what to do about it is
  /// the keys under it.
  Widget _content(BuildContext context) {
    final p = palette;
    final text = Theme.of(context).textTheme;
    final cooling = resendCooldown > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: MediWristLogo(height: 60)),
        const SizedBox(height: Mw.space5),
        Semantics(
          header: true,
          child: Text(
            'Check Your Email',
            textAlign: TextAlign.center,
            style: text.headlineMedium!.copyWith(color: p.bodyInk),
          ),
        ),
        const SizedBox(height: Mw.space6),
        // Like sign-in: what was sent and the key that answers it in one
        // panel, the quieter ways out as small links below.
        MwWindow(
          palette: p,
          padding: const EdgeInsets.fromLTRB(Mw.space4, Mw.space5, Mw.space4, Mw.space4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: MwGlyphWell(palette: p, icon: Icons.mark_email_unread_outlined, color: p.accent, size: 48),
              ),
              const SizedBox(height: Mw.space4),
              Text('We sent a verification link to', textAlign: TextAlign.center, style: text.bodyMedium),
              const SizedBox(height: Mw.space1),
              Text(email, textAlign: TextAlign.center, style: text.titleMedium),
              const SizedBox(height: Mw.space3),
              // Two short lines read comfortably centred; the page itself says
              // when the email is verified, so that needs no sentence.
              Text(
                'Open the email and tap the link. Check spam if it’s not there.',
                textAlign: TextAlign.center,
                style: text.bodyMedium,
              ),
              const SizedBox(height: Mw.space5),
              FilledButton(
                onPressed: checking ? null : onCheck,
                style: FilledButton.styleFrom(minimumSize: const Size(64, Mw.target)),
                child: checking
                    ? SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: p.inkFaint),
                      )
                    : const Text('I’ve verified, continue'),
              ),
            ],
          ),
        ),
        const SizedBox(height: Mw.space3),
        MwOnBody(
          palette: p,
          child: TextButton(
            style: TextButton.styleFrom(textStyle: text.labelMedium),
            onPressed: (cooling || resending) ? null : onResend,
            child: Text(
              cooling
                  ? 'Resend in $resendCooldown ${resendCooldown == 1 ? 'second' : 'seconds'}'
                  : (resending ? 'Sending…' : 'Resend verification email'),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        TextButton(
          onPressed: onSignOut,
          style: TextButton.styleFrom(foregroundColor: p.bodyInkSoft, textStyle: text.labelMedium),
          child: const Text('Log out'),
        ),
      ],
    );
  }
}
