import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'audit_service.dart';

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
          SnackBar(content: Text('Password reset link sent to $email'), backgroundColor: const Color(0xFF8A3FFC)),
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
      body: Container(
        // Replicating your beautiful soft purple background gradient
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE8E5FF), Color(0xFFD6D1FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              color: Colors.white.withValues(alpha: 0.95),
              child: Container(
                width: 400,
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Mock App Logo Placeholder
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0EDFF),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.favorite_rounded, color: Color(0xFF8A3FFC), size: 36),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'MediWrist Health Monitor',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF221166)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLogin ? 'Sign in to access live vitals and device status' : 'Create an account to start monitoring',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const SizedBox(height: 30),

                    // Email Field
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Email Address', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[700], fontSize: 14)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        hintText: 'your.email@example.com',
                        prefixIcon: const Icon(Icons.email_outlined, color: Color(0xFF8A3FFC)),
                        filled: true,
                        fillColor: const Color(0xFFFBFBFF),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFC6BFFF))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2DFFF))),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Password Field
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Password', style: TextStyle(fontWeight: FontWeight.w600, color: Colors.grey[700], fontSize: 14)),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(
                        hintText: 'Enter your password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xFF8A3FFC)),
                        filled: true,
                        fillColor: const Color(0xFFFBFBFF),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFC6BFFF))),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2DFFF))),
                      ),
                    ),
                    if (!_isLogin) ...[
                      const SizedBox(height: 6),
                      Text(
                        'At least 8 characters, with a letter and a number',
                        style: TextStyle(color: Colors.grey[500], fontSize: 11),
                      ),
                    ],

                    if (_isLogin) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _forgotPassword,
                          child: const Text('Forgot Password?', style: TextStyle(color: Color(0xFF8A3FFC), fontSize: 12)),
                        ),
                      ),
                    ] else const SizedBox(height: 24),

                    // Primary Action Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF8A3FFC),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: _submitting
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                            : Text(_isLogin ? 'Sign In' : 'Register Account', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Switch between Login/Register
                    TextButton(
                      onPressed: () => setState(() => _isLogin = !_isLogin),
                      child: Text(
                        _isLogin ? "Don't have an account? Register" : "Already have an account? Sign In",
                        style: const TextStyle(color: Color(0xFF8A3FFC)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}