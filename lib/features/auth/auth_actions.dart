import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:aquera/app/app_dialogs.dart';
import 'package:aquera/features/auth/auth_provider.dart';

Future<void> confirmAndSignOut(BuildContext context) async {
  final confirmed = await showConfirmationDialog(
    context,
    title: 'Sign out?',
    message: 'You will need to sign in again to access your AQUÉRA account.',
    confirmLabel: 'Sign out',
    destructive: true,
  );
  if (!confirmed || !context.mounted) return;

  final auth = context.read<AuthProvider>();
  final success = await auth.signOut();
  if (!context.mounted || success) return;

  await showAppFeedback(
    context,
    title: 'Could not sign out',
    message: auth.error ?? 'Please try again.',
    isError: true,
  );
}
