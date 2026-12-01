import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/monitoring_provider.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../utils/validators.dart';
import '../widgets/status_badge.dart';

/// Screen 9: Settings Screen for profile editing, device info, notification
/// preferences, app version, and confirmed logout.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showEditProfileDialog(
    BuildContext context,
    AuthProvider authProvider,
    UserProfile? profile,
  ) async {
    final firstController = TextEditingController(
      text: profile?.firstName ?? '',
    );
    final lastController = TextEditingController(text: profile?.lastName ?? '');
    final formKey = GlobalKey<FormState>();
    bool isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Profile'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: firstController,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => Validators.name(v, 'First Name'),
                      decoration: const InputDecoration(
                        labelText: 'First Name',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: lastController,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) => Validators.name(v, 'Last Name'),
                      decoration: const InputDecoration(labelText: 'Last Name'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isSaving
                      ? null
                      : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() => isSaving = true);

                          final ok = await authProvider.updateProfile(
                            firstName: firstController.text,
                            lastName: lastController.text,
                          );

                          if (!dialogContext.mounted) return;
                          setDialogState(() => isSaving = false);
                          if (ok) {
                            Navigator.of(dialogContext).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Profile updated successfully.'),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(100, 42),
                  ),
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    firstController.dispose();
    lastController.dispose();
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AuthProvider authProvider,
  ) async {
    final shouldSignOut = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirm Logout'),
          content: const Text(
            'Are you sure you want to sign out of AquaPulse?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorRed,
                minimumSize: const Size(100, 42),
              ),
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (shouldSignOut == true) {
      final signedOut = await authProvider.signOut();
      if (!signedOut && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.errorMessage ??
                  'Could not log out. Please try again.',
            ),
            backgroundColor: AppTheme.errorRed,
          ),
        );
      }
    }
  }

  Future<void> _updatePreference(
    BuildContext context,
    AuthProvider authProvider,
    NotificationPreferences updated,
  ) async {
    final ok = await authProvider.updateNotificationPreferences(updated);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Failed to save notification preferences.',
          ),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final monitoring = context.watch<MonitoringProvider>();

    final profile = authProvider.userProfile;
    final firebaseUser = authProvider.firebaseUser;
    final prefs = authProvider.notificationPreferences;
    final displayEmail = (profile?.email.isNotEmpty ?? false)
        ? profile!.email
        : (firebaseUser?.email ?? 'No email');
    final displayFirstName = profile?.firstName ?? '';
    final displayLastName = profile?.lastName ?? '';
    final displayName = (displayFirstName.isEmpty && displayLastName.isEmpty)
        ? 'Profile not set'
        : '$displayFirstName $displayLastName'.trim();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        actions: [
          IconButton(
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context, authProvider),
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (authProvider.profileError != null &&
              authProvider.userProfile == null) ...[
            AlertBanner(
              title: 'Profile Data Unavailable',
              message: authProvider.profileError!,
              color: AppTheme.errorRed,
              icon: Icons.error_outline,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: authProvider.refreshProfileSubscription,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry profile load'),
              ),
            ),
            const SizedBox(height: 8),
          ] else if (authProvider.isProfileLoading &&
              authProvider.userProfile == null) ...[
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 12),
                    Expanded(child: Text('Loading profile details...')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        radius: 26,
                        backgroundColor: AppTheme.primaryBlue,
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              displayEmail,
                              style: const TextStyle(
                                color: AppTheme.textMutedGray,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Edit Profile',
                        onPressed: () => _showEditProfileDialog(
                          context,
                          authProvider,
                          profile,
                        ),
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ],
                  ),
                  if (profile == null &&
                      !authProvider.isProfileLoading &&
                      authProvider.profileError == null) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'No profile record found under /users/{uid}. Tap the edit icon to complete your profile.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.warningOrange,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notification Preferences',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose which tank condition transitions generate alerts.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.textMutedGray,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Low Water Alerts'),
                    subtitle: const Text('Notify when tank reaches LOW'),
                    value: prefs.lowWater,
                    onChanged: (val) => _updatePreference(
                      context,
                      authProvider,
                      prefs.copyWith(lowWater: val),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Nearly Full Alerts'),
                    subtitle: const Text(
                      'Notify when tank reaches NEARLY FULL',
                    ),
                    value: prefs.nearlyFull,
                    onChanged: (val) => _updatePreference(
                      context,
                      authProvider,
                      prefs.copyWith(nearlyFull: val),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Temperature Warnings'),
                    subtitle: const Text(
                      'Notify when below 20°C or above 35°C',
                    ),
                    value: prefs.temperatureWarning,
                    onChanged: (val) => _updatePreference(
                      context,
                      authProvider,
                      prefs.copyWith(temperatureWarning: val),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sensor Error Alerts'),
                    subtitle: const Text(
                      'Notify on invalid float switches or unavailable temperature',
                    ),
                    value: prefs.sensorError,
                    onChanged: (val) => _updatePreference(
                      context,
                      authProvider,
                      prefs.copyWith(sensorError: val),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Device Offline Alerts'),
                    subtitle: const Text(
                      'Notify when ESP32 heartbeat exceeds 30 seconds',
                    ),
                    value: prefs.deviceOffline,
                    onChanged: (val) => _updatePreference(
                      context,
                      authProvider,
                      prefs.copyWith(deviceOffline: val),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Device Information',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      StatusBadge(
                        label: monitoring.connectionState.label,
                        color: monitoring.connectionState.color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SettingsInfoRow(
                    label: 'Controller Node',
                    value: 'ESP32 Water Monitor',
                  ),
                  _SettingsInfoRow(
                    label: 'Last Heartbeat',
                    value: monitoring.deviceStatus?.lastSeen != null
                        ? SensorRules.formatTimestamp(
                            monitoring.deviceStatus!.lastSeen,
                          )
                        : 'Not recorded',
                  ),
                  _SettingsInfoRow(
                    label: 'Heartbeat Timeout',
                    value: '${AppConfig.heartbeatTimeout.inSeconds} seconds',
                  ),
                  _SettingsInfoRow(
                    label: 'Stale Data Threshold',
                    value: '${AppConfig.staleDataTimeout.inSeconds} seconds',
                  ),
                  const Divider(height: 22, color: AppTheme.borderLight),
                  _SettingsInfoRow(
                    label: 'Application Version',
                    value:
                        'v${AppConfig.appVersion} (Build ${AppConfig.buildNumber})',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, authProvider),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.errorRed,
              side: const BorderSide(color: AppTheme.errorRed),
            ),
            icon: const Icon(Icons.logout),
            label: const Text('Logout'),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SettingsInfoRow extends StatelessWidget {
  const _SettingsInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.textMutedGray, fontSize: 13),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
