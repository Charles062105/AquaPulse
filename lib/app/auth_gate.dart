import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/app/app_widgets.dart';
import 'package:aquera/features/auth/auth_actions.dart';
import 'package:aquera/features/auth/login_page.dart';
import 'package:aquera/features/auth/auth_provider.dart';
import 'package:aquera/features/admin/admin_dashboard_page.dart';
import 'package:aquera/features/home/home_page.dart';
import 'package:aquera/core/models/app_user.dart';
import 'package:aquera/app/placeholder_page.dart';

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
      return const AuthenticationGate();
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_circle_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your account profile is missing. Create a customer profile to continue.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: auth.loading
                      ? null
                      : () => _recoverCustomerProfile(context),
                  child: auth.loading
                      ? const AppButtonSpinner()
                      : const Text('Create customer profile'),
                ),
                const SizedBox(height: 8),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.cloud_off_outlined,
                  size: 48,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(height: 12),
                Text(
                  'Unable to load your profile. Check your connection and try again.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: auth.reloadProfile,
                  child: const Text('Retry'),
                ),
                const SizedBox(height: 8),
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
