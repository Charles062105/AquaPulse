import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_dialogs.dart';
import '../features/authentication/presentation/auth_actions.dart';
import '../features/authentication/presentation/login_page.dart';
import '../features/authentication/providers/auth_provider.dart';
import '../features/admin/presentation/admin_dashboard_page.dart';
import '../features/home/presentation/home_page.dart';
import '../models/app_user.dart';
import 'placeholder_page.dart';

class AuthenticationGate extends StatelessWidget {
  const AuthenticationGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    switch (auth.profileState) {
      case AuthProfileState.loading:
      case AuthProfileState.loadingProfile:
        return const _LoadingPage();
      case AuthProfileState.signedOut:
        return const LoginPage();
      case AuthProfileState.missingProfile:
        return const ProfileRecoveryPage();
      case AuthProfileState.profileError:
        return const ProfileErrorPage();
      case AuthProfileState.ready:
        final profile = auth.profile;
        if (profile == null) return const ProfileErrorPage();
        return profile.isAdmin ? const AdminDashboardPage() : const HomePage();
    }
  }
}

class AuthenticatedRoute extends StatelessWidget {
  final Widget child;

  const AuthenticatedRoute({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.profileState != AuthProfileState.ready) {
      return routeForAuthState(auth.profileState);
    }
    return child;
  }
}

class AdminRoute extends StatelessWidget {
  final Widget child;

  const AdminRoute({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.profileState != AuthProfileState.ready) {
      return routeForAuthState(auth.profileState);
    }
    if (auth.profile?.role != AppUser.adminRole) {
      return const PlaceholderPage(
        title: 'Access denied',
        message: 'This page is available to administrators only.',
      );
    }
    return child;
  }
}

Widget routeForAuthState(AuthProfileState state) {
  switch (state) {
    case AuthProfileState.loading:
    case AuthProfileState.loadingProfile:
      return const _LoadingPage();
    case AuthProfileState.signedOut:
      return const LoginPage();
    case AuthProfileState.missingProfile:
      return const ProfileRecoveryPage();
    case AuthProfileState.profileError:
      return const ProfileErrorPage();
    case AuthProfileState.ready:
      return const _LoadingPage();
  }
}

class ProfileRecoveryPage extends StatelessWidget {
  const ProfileRecoveryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile recovery')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your account profile is missing. Create a customer profile to continue.',
                textAlign: TextAlign.center,
              ),
              if (auth.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  auth.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: auth.loading
                    ? null
                    : () => _recoverCustomerProfile(context),
                child: auth.loading
                    ? const CircularProgressIndicator()
                    : const Text('Create customer profile'),
              ),
              TextButton(
                onPressed: auth.loading
                    ? null
                    : () => confirmAndSignOut(context),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileErrorPage extends StatelessWidget {
  const ProfileErrorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile unavailable')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(auth.error ?? 'Unable to load your profile.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: auth.reloadProfile,
                child: const Text('Retry'),
              ),
              TextButton(
                onPressed: auth.loading
                    ? null
                    : () => confirmAndSignOut(context),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _recoverCustomerProfile(BuildContext context) async {
  final auth = context.read<AuthProvider>();
  final success = await auth.recoverCustomerProfile();
  if (!context.mounted || success) return;
  await showAppFeedback(
    context,
    title: 'Profile recovery failed',
    message: auth.error ?? 'Please try again.',
    isError: true,
  );
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
