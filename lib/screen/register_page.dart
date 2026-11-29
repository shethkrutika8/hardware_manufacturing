import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hardware_manufacturing/screen/common_widgets.dart';
import 'package:hardware_manufacturing/screen/firebase_service.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await FirebaseService.instance.registerWithEmail(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        mobile: _mobileController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Account created successfully! Welcome to BuildTech Hardware.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
      }
    } on FirebaseAuthException catch (e) {
      // Show a clear, beginner-friendly error message
      final message = _friendlyAuthError(e.code);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      // Show the actual error so we can debug it
      final errorText = e.toString();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              errorText.length > 150
                  ? '${errorText.substring(0, 150)}…'
                  : errorText,
            ),
            backgroundColor: Colors.red.shade700,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// Converts Firebase error codes into human-readable messages
  String _friendlyAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return '⚠️ This email is already registered. Please sign in instead.';
      case 'invalid-email':
        return '⚠️ The email address is not valid. Please check and try again.';
      case 'weak-password':
        return '⚠️ Your password is too weak. Please use at least 6 characters.';
      case 'operation-not-allowed':
        return '⚠️ Email/password accounts are not enabled in Firebase Console. Please enable them.';
      case 'network-request-failed':
        return '⚠️ No internet connection. Please check your network and try again.';
      case 'too-many-requests':
        return '⚠️ Too many attempts. Please wait a moment and try again.';
      case 'configuration-not-found':
        return '⚠️ Firebase Web App not configured. Please add a Web App in Firebase Console and update firebase_options.dart.';
      default:
        return '⚠️ Registration failed: $code. Please try again.';
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthPageScaffold(
      header: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Create Account',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xff1747c0),
            ),
          ),
          SizedBox(height: 4),
          Text(
            'High Quality hardware solution built to last.',
            style: TextStyle(
              fontSize: 12,
              color: kTagBlue,
              height: 1.3,
            ),
          ),
        ],
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Full Name ──
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: authFieldDecoration(
                  'Full Name',
                  prefix: const Icon(Icons.person_outline,
                      color: Color(0xffb7b3b7), size: 22),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty
                        ? 'Please enter your full name'
                        : null,
              ),
              const SizedBox(height: 12),

              // ── Email ──
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: authFieldDecoration(
                  'Email',
                  prefix: const Icon(Icons.email_outlined,
                      color: Color(0xffb7b3b7), size: 22),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your email';
                  }
                  if (!value.contains('@') || !value.contains('.')) {
                    return 'Please enter a valid email address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // ── Mobile ──
              TextFormField(
                controller: _mobileController,
                keyboardType: TextInputType.phone,
                decoration: authFieldDecoration(
                  'Mobile Number',
                  prefix: const Icon(Icons.phone_outlined,
                      color: Color(0xffb7b3b7), size: 22),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter your mobile number';
                  }
                  if (value.trim().length < 10) {
                    return 'Please enter a valid 10-digit mobile number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // ── Password ──
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: authFieldDecoration(
                  'Password',
                  prefix: const Icon(Icons.lock_outline,
                      color: Color(0xffb7b3b7), size: 22),
                ).copyWith(
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xff7d8791),
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a password';
                  }
                  if (value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),

              // ── Confirm Password ──
              TextFormField(
                controller: _confirmController,
                obscureText: _obscureConfirm,
                decoration: authFieldDecoration(
                  'Confirm Password',
                  prefix: const Icon(Icons.lock_outline,
                      color: Color(0xffb7b3b7), size: 22),
                ).copyWith(
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                        () => _obscureConfirm = !_obscureConfirm),
                    icon: Icon(
                      _obscureConfirm
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: const Color(0xff7d8791),
                    ),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please confirm your password';
                  }
                  if (value != _passwordController.text) {
                    return 'Passwords do not match';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // ── Create Account Button ──
              _isLoading
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(8.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  : PrimaryBlueButton(
                      label: 'Create Account',
                      onPressed: _register,
                    ),

              const SizedBox(height: 14),

              // ── Sign In Link ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an account? ',
                    style: TextStyle(fontSize: 12, color: Color(0xff40505c)),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pushNamedAndRemoveUntil(
                      context,
                      '/login',
                      (route) => false,
                    ),
                    child: const Text(
                      'Sign In',
                      style: TextStyle(
                        fontSize: 12,
                        color: kIndigo,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
