import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/routes.dart';
import '../../../app/validators.dart';
import '../providers/auth_provider.dart';
import 'auth_feedback_dialog.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _googleLoading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.signIn(_email.text, _password.text);
    if (!mounted || success) return;
    await showAuthFeedback(
      context,
      title: 'Unable to sign in',
      message: auth.error ?? 'Please check your details and try again.',
      isError: true,
    );
  }

  Future<void> _signInWithGoogle() async {
    if (_googleLoading) return;
    setState(() => _googleLoading = true);
    final auth = context.read<AuthProvider>();
    late final bool success;
    try {
      success = await auth.signInWithGoogle();
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
    if (!mounted || success || auth.error == null) return;
    await showAuthFeedback(
      context,
      title: 'Google sign-in unavailable',
      message: auth.error!,
      isError: true,
    );
  }

  Future<void> _forgotPassword() async {
    final validation = Validators.email(_email.text);
    if (validation != null) {
      await showAuthFeedback(
        context,
        title: 'Check your email',
        message: validation,
        isError: true,
      );
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(_email.text);
    if (!mounted) return;
    await showAuthFeedback(
      context,
      title: ok ? 'Check your inbox' : 'Could not send reset email',
      message: ok
          ? 'If an account exists for this email, a password reset link has been sent.'
          : auth.error ?? 'Please try again in a moment.',
      isError: !ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.water_drop_rounded,
                    size: 48,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  Text(
                    'AQUÉRA',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Refill. Book. Relax.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.email,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: auth.loading ? null : _submit,
                    child: auth.loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Log in'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'OR',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ),
                      const Expanded(child: Divider()),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GoogleSignInButton(
                    loading: _googleLoading,
                    onPressed: auth.loading ? null : _signInWithGoogle,
                  ),
                  TextButton(
                    onPressed: auth.loading ? null : _forgotPassword,
                    child: const Text('Forgot password?'),
                  ),
                  TextButton(
                    onPressed: auth.loading
                        ? null
                        : () =>
                              Navigator.pushNamed(context, AppRoutes.register),
                    child: const Text('Create an account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
