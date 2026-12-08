import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/app/routes.dart';
import 'package:aquera/app/validators.dart';
import 'package:aquera/features/auth/auth_provider.dart';

enum _LoginAction { none, email, google, reset }

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  _LoginAction _activeAction = _LoginAction.none;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_activeAction != _LoginAction.none ||
        !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _activeAction = _LoginAction.email);
    final auth = context.read<AuthProvider>();
    late final bool success;
    try {
      success = await auth.signIn(_email.text, _password.text);
    } finally {
      if (mounted) setState(() => _activeAction = _LoginAction.none);
    }
    if (!mounted) return;
    if (success) {
      TextInput.finishAutofillContext();
      return;
    }
    await showAppFeedback(
      context,
      title: 'Unable to sign in',
      message: auth.error ?? 'Please check your details and try again.',
      isError: true,
    );
  }

  Future<void> _signInWithGoogle() async {
    if (_activeAction != _LoginAction.none) return;
    setState(() => _activeAction = _LoginAction.google);
    final auth = context.read<AuthProvider>();
    late final bool success;
    try {
      success = await auth.signInWithGoogle();
    } finally {
      if (mounted) setState(() => _activeAction = _LoginAction.none);
    }
    if (!mounted || success || auth.error == null) return;
    await showAppFeedback(
      context,
      title: 'Google sign-in unavailable',
      message: auth.error!,
      isError: true,
    );
  }

  Future<void> _forgotPassword() async {
    if (_activeAction != _LoginAction.none) return;
    final validation = Validators.email(_email.text);
    if (validation != null) {
      await showAppFeedback(
        context,
        title: 'Check your email',
        message: validation,
        isError: true,
      );
      return;
    }
    setState(() => _activeAction = _LoginAction.reset);
    final auth = context.read<AuthProvider>();
    late final bool ok;
    try {
      ok = await auth.sendPasswordReset(_email.text);
    } finally {
      if (mounted) setState(() => _activeAction = _LoginAction.none);
    }
    if (!mounted) return;
    await showAppFeedback(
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
    final busy = auth.loading || _activeAction != _LoginAction.none;
    final emailLoading = _activeAction == _LoginAction.email;
    final googleLoading = _activeAction == _LoginAction.google;

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 760;
            return Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 32 : 20,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Card(
                    margin: EdgeInsets.zero,
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.brandGradientStart,
                                AppColors.brandSecondary,
                              ],
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.12,
                                      ),
                                      blurRadius: 14,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  Icons.water_drop_rounded,
                                  size: 36,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'AQUÉRA',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Refill. Book. Relax.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                          child: AutofillGroup(
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Welcome back',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w800,
                                        ),
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _email,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    autofillHints: const [AutofillHints.email],
                                    decoration: const InputDecoration(
                                      labelText: 'Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                    ),
                                    validator: Validators.email,
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    controller: _password,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    onFieldSubmitted: (_) =>
                                        busy ? null : _submit(),
                                    decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: const Icon(
                                        Icons.lock_outline,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Show password'
                                            : 'Hide password',
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                        ),
                                      ),
                                    ),
                                    validator: Validators.password,
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: busy ? null : _forgotPassword,
                                      style: TextButton.styleFrom(
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: const Text('Forgot password?'),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  FilledButton(
                                    onPressed: busy ? null : _submit,
                                    child: emailLoading
                                        ? const AppButtonSpinner()
                                        : const Text('Log in'),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      const Expanded(child: Divider()),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          'OR',
                                          style: Theme.of(
                                            context,
                                          ).textTheme.labelMedium,
                                        ),
                                      ),
                                      const Expanded(child: Divider()),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  _GoogleSignInButton(
                                    loading: googleLoading,
                                    onPressed: busy ? null : _signInWithGoogle,
                                  ),
                                  const SizedBox(height: 4),
                                  TextButton(
                                    onPressed: busy
                                        ? null
                                        : () => Navigator.pushNamed(
                                            context,
                                            AppRoutes.register,
                                          ),
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                    ),
                                    child: const Text('Create an account'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool loading;

  const _GoogleSignInButton({required this.onPressed, this.loading = false});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: loading ? null : onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: loading
          ? AppButtonSpinner(color: Theme.of(context).colorScheme.primary)
          : const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'G',
                  style: TextStyle(
                    color: Color(0xFF4285F4),
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(width: 12),
                Flexible(
                  child: Text(
                    'Continue with Google',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
  }
}
