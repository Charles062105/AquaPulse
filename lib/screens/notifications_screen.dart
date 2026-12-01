import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_notification.dart';
import '../providers/auth_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import 'login_screen.dart';

/// Screen 8: Notifications Screen displaying user-specific alerts from `/notifications/{uid}`.
class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _openNotificationDetail(
    BuildContext context,
    NotificationProvider provider,
    AppNotification item,
  ) async {
    if (!item.isRead) {
      provider.markAsRead(item.id);
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(item.type.icon, color: item.type.color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.title,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusBadge(
                label: item.type.displayName,
                color: item.type.color,
              ),
              const SizedBox(height: 12),
              Text(item.description),
              const SizedBox(height: 14),
              Text(
                SensorRules.formatTimestamp(item.timestamp),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.textMutedGray,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAuthenticated =
        context.select<AuthProvider, bool>((auth) => auth.isAuthenticated);
    if (!isAuthenticated) {
      return const LoginScreen();
    }

    final provider = context.watch<NotificationProvider>();
    final items = provider.notifications;
    final unreadCount = provider.unreadCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              onPressed: provider.markAllAsRead,
              icon: const Icon(Icons.done_all, size: 18),
              label: const Text('Mark All Read'),
            ),
        ],
      ),
      body: _buildBody(context, provider, items),
    );
  }

  Widget _buildBody(
    BuildContext context,
    NotificationProvider provider,
    List<AppNotification> items,
  ) {
    if (provider.isLoading && items.isEmpty) {
      return const LoadingStateView(message: 'Loading your notifications...');
    }

    if (provider.errorMessage != null && items.isEmpty) {
      return ErrorStateView(
        message: provider.errorMessage!,
        onRetry: provider.refresh,
      );
    }

    if (items.isEmpty) {
      return const EmptyStateView(
        icon: Icons.notifications_none,
        title: 'No Notifications',
        message:
            'Alerts for Low Water, Nearly Full, Temperature Warnings, Sensor Errors, and Offline status will appear here.',
      );
    }

    return Column(
      children: [
        if (provider.errorMessage != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: AlertBanner(
              title: 'Notification Update Error',
              message: provider.errorMessage!,
              color: AppTheme.errorRed,
              icon: Icons.error_outline,
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = items[index];
              final isUnread = !item.isRead;

              return Card(
                color: isUnread
                    ? AppTheme.primaryBlue.withValues(alpha: 0.04)
                    : AppTheme.cardWhite,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isUnread
                        ? AppTheme.primaryBlue.withValues(alpha: 0.35)
                        : AppTheme.borderLight,
                    width: isUnread ? 1.4 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openNotificationDetail(context, provider, item),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(
                          backgroundColor: item.type.color.withValues(alpha: 0.12),
                          child: Icon(item.type.icon, color: item.type.color),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.title,
                                      style: TextStyle(
                                        fontWeight: isUnread
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  if (isUnread)
                                    Container(
                                      width: 9,
                                      height: 9,
                                      decoration: const BoxDecoration(
                                        color: AppTheme.primaryBlue,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  StatusBadge(
                                    label: item.type.displayName,
                                    color: item.type.color,
                                  ),
                                  Text(
                                    SensorRules.formatTimestamp(item.timestamp),
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppTheme.textMutedGray,
                                    ),
                                  ),
                                ],
                              ),
                              if (isUnread) ...[
                                const SizedBox(height: 6),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () => provider.markAsRead(item.id),
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text('Mark as Read'),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

