import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'audit_service.dart';
import 'app_theme.dart';
import 'lantern_button.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLogin = true;
  bool _submitting = false;
  bool _obscurePassword = true;

  /// Basic strength check: at least 8 characters, one letter, one number.
  /// This runs client-side before hitting Firebase — Firebase's own
  /// minimum is just 6 characters with no complexity requirement, which
  /// is too weak on its own for a health-monitoring app.
  String? _passwordStrengthError(String password) {
    if (password.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(password)) return 'Password must include at least one letter';
    if (!RegExp(r'[0-9]').hasMatch(password)) return 'Password must include at least one number';
    return null;
  }

  void _submit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (!_isLogin) {
      final strengthError = _passwordStrengthError(password);
      if (strengthError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strengthError), backgroundColor: Colors.orange),
        );
        return;
      }
    }

    setState(() => _submitting = true);

    try {
      if (_isLogin) {
        final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
        await AuditService().logEvent(type: 'AUTH', message: 'User signed in');

        // Soft reminder only — not a hard block, so test/admin accounts
        // registered before this feature existed (or with placeholder
        // emails) aren't locked out.
        if (credential.user != null && !credential.user!.emailVerified && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Your email isn\'t verified yet. Check your inbox, or tap to resend.'),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Resend',
                onPressed: () => credential.user?.sendEmailVerification(),
              ),
              duration: const Duration(seconds: 6),
            ),
          );
        }
      } else {
        final credential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await credential.user?.sendEmailVerification();
        await AuditService().logEvent(type: 'AUTH', message: 'New account registered');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Verification email sent to $email')),
          );
        }
      }
      // Nothing else to do here — main.dart's StreamBuilder + _RoleGate
      // automatically detects the new auth state and routes to either
      // AdminDashboard or HomeScreen based on /admins/{uid}.
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email above first, then tap "Forgot Password?"'), backgroundColor: Colors.orange),
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Password reset link sent to $email'), backgroundColor: AppColors.violet),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send reset email: $e'), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Same fresh ambient background as the rest of the app —
          // this is the very first screen someone sees, so it should
          // set the tone immediately.
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFF7F5FF), Color(0xFFEDEAFF), Color(0xFFDDD7FF)],
                stops: [0.0, 0.45, 1.0],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Positioned(
            top: -100,
            left: -80,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 90, sigmaY: 90),
              child: Container(
                width: 280,
                height: 280,
                decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.violet.withValues(alpha: 0.18)),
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
                decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF4FD1C5).withValues(alpha: 0.12)),
              ),
            ),
          ),

          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Container(
                width: 400,
                margin: const EdgeInsets.symmetric(horizontal: 20),
                padding: const EdgeInsets.all(32.0),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.midnight.withValues(alpha: 0.10),
                      blurRadius: 40,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Logo mark — soft gradient tile with a subtle
                        // glow shadow, instead of a flat icon-in-a-box.
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.violet, Color(0xFF6D28D9)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(color: AppColors.violet.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 10)),
                            ],
                          ),
                          child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 32),
                        ),
                        const SizedBox(height: 24),
                        Text('MediWrist', style: AppText.theme.headlineMedium),
                        const SizedBox(height: 4),
                        Text(
                          _isLogin ? 'Sign in to monitor your patient\'s vitals' : 'Create a caregiver account to get started',
                          textAlign: TextAlign.center,
                          style: AppText.theme.bodyMedium,
                        ),
                        const SizedBox(height: 32),

                        _fieldLabel('Email Address'),
                        const SizedBox(height: 8),
                        _modernField(
                          controller: _emailController,
                          hint: 'your.email@example.com',
                          icon: Icons.mail_outline_rounded,
                        ),
                        const SizedBox(height: 18),

                        _fieldLabel('Password'),
                        const SizedBox(height: 8),
                        _modernField(
                          controller: _passwordController,
                          hint: 'Enter your password',
                          icon: Icons.lock_outline_rounded,
                          obscure: _obscurePassword,
                          suffixIcon: GestureDetector(
                            onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                            onLongPressStart: (_) => setState(() => _obscurePassword = false),
                            onLongPressEnd: (_) => setState(() => _obscurePassword = true),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: Icon(
                                _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                                color: AppColors.slate,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        if (!_isLogin) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'At least 8 characters, with a letter and a number',
                              style: TextStyle(color: AppColors.slate, fontSize: 11.5),
                            ),
                          ),
                        ],

                        if (_isLogin) ...[
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _forgotPassword,
                              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 8)),
                              child: Text('Forgot Password?', style: TextStyle(color: AppColors.violet, fontSize: 12.5, fontWeight: FontWeight.w600)),
                            ),
                          ),
                        ] else
                          const SizedBox(height: 26),

                        // Primary Action Button — gradient fill with a
                        // soft glow shadow underneath for a "lifted" feel.
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: const LinearGradient(
                                colors: [AppColors.violet, Color(0xFF6D28D9)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              boxShadow: [
                                BoxShadow(color: AppColors.violet.withValues(alpha: 0.35), blurRadius: 20, offset: const Offset(0, 10)),
                              ],
                            ),
                            child: LanternButton(
                              borderRadius: BorderRadius.circular(16),
                              onTap: _submitting ? null : _submit,
                              child: Center(
                                child: _submitting
                                    ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                                    : Text(
                                  _isLogin ? 'Sign In' : 'Register Account',
                                  style: GoogleFonts.sora(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        TextButton(
                          onPressed: () => setState(() => _isLogin = !_isLogin),
                          child: Text(
                            _isLogin ? "Don't have an account? Register" : "Already have an account? Sign In",
                            style: TextStyle(color: AppColors.violet, fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String text) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(text, style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.midnight, fontSize: 13.5)),
    );
  }

  Widget _modernField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscure = false,
    Widget? suffixIcon,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: TextStyle(color: AppColors.midnight, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: AppColors.slateLight.withValues(alpha: 0.7)),
        prefixIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: AppColors.violetSoft, borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, color: AppColors.violet, size: 16),
          ),
        ),
        suffixIcon: suffixIcon,
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.7),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.8))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.violet, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
    );
  }
}