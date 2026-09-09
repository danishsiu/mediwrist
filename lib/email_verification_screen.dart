import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'app_theme.dart';
import 'theme_palette.dart';
import 'glass_card.dart';
import 'lantern_button.dart';
import 'mediwrist_logo.dart';
import 'audit_service.dart';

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
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Email verified! Please sign in to continue.')),
          );
        }
        // Brief pause so the confirmation above is actually visible before
        // signOut() swaps this screen out from under it.
        await Future.delayed(const Duration(milliseconds: 900));
        await FirebaseAuth.instance.signOut();
        return;
      }
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Not verified yet — check your inbox and tap the link, then try again.")),
        );
      }
    } catch (e) {
      if (!silent && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not check verification status: $e'), backgroundColor: AppColors.danger),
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Verification email sent again — check your inbox.')),
        );
      }
      _startCooldown();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not resend: $e'), backgroundColor: AppColors.danger),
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
    final palette = _palette;
    final email = widget.user.email ?? 'your email';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: palette.isDark
          ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
          : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        body: Stack(
          children: [
            Container(decoration: BoxDecoration(gradient: palette.backgroundGradient)),
            if (palette.usesAmbientGlow) ...[
              Positioned(
                top: -100,
                left: -80,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
                  child: Container(
                    width: 280,
                    height: 280,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: palette.blobPrimary),
                  ),
                ),
              ),
              Positioned(
                bottom: -120,
                right: -80,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 100, sigmaY: 100),
                  child: Container(
                    width: 300,
                    height: 300,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: palette.blobSecondary),
                  ),
                ),
              ),
            ],
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Container(
                  width: 400,
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassCard(
                    palette: palette,
                    padding: const EdgeInsets.all(32.0),
                    borderRadius: BorderRadius.circular(28),
                    blur: 20,
                    tint: palette.isDark ? palette.glassSurface : Colors.white.withValues(alpha: 0.85),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const MediWristTile(size: 56),
                        const SizedBox(height: 24),
                        Text('Verify Your Email', style: AppText.theme.headlineMedium!.copyWith(color: palette.foreground)),
                        const SizedBox(height: 12),
                        Text(
                          'We sent a verification link to',
                          textAlign: TextAlign.center,
                          style: AppText.theme.bodyMedium!.copyWith(color: palette.slate),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          email,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.primary, fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Open it and tap the link — this page updates on its own once it's confirmed. Check your spam folder if you don't see it.",
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.slate, fontSize: 12.5, height: 1.4),
                        ),
                        const SizedBox(height: 28),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: palette.primaryGradient,
                              boxShadow: palette.buttonShadow(palette.primary),
                            ),
                            child: LanternButton(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _checking ? null : () => _checkVerified(),
                              child: Center(
                                child: _checking
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : Text(
                                        "I've Verified — Continue",
                                        style: GoogleFonts.sora(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextButton(
                          onPressed: (_resendCooldown > 0 || _resending) ? null : _resend,
                          child: Text(
                            _resendCooldown > 0
                                ? 'Resend available in ${_resendCooldown}s'
                                : (_resending ? 'Sending…' : 'Resend verification email'),
                            style: TextStyle(color: palette.primary, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        TextButton(
                          onPressed: _signOut,
                          child: Text('Sign out', style: TextStyle(color: palette.slate, fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
