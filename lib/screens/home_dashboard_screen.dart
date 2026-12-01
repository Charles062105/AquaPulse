import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/monitoring_provider.dart';
import '../providers/notification_provider.dart';
import '../utils/app_config.dart';
import '../utils/app_theme.dart';
import '../utils/sensor_rules.dart';
import '../widgets/device_connection_panel.dart';
import '../widgets/state_views.dart';
import '../widgets/status_badge.dart';
import 'notifications_screen.dart';

/// Screen 4: Home Dashboard summarizing water level, temperature, device status,
/// recent activity, unread notifications, and quick navigation shortcuts.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final monitoring = context.watch<MonitoringProvider>();
    final notificationProvider = context.watch<NotificationProvider>();
    final unreadCount = notificationProvider.unreadCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.appName),
        actions: [
          IconButton(
            tooltip: 'Notifications',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const NotificationsScreen(),
                ),
              );
            },
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text(unreadCount > 99 ? '99+' : '$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _buildBody(context, monitoring, notificationProvider),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MonitoringProvider monitoring,
    NotificationProvider notificationProvider,
  ) {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: DeviceConnectionPanel(),
        ),
        Expanded(
          child: _buildDashboardContent(
            context,
            monitoring,
            notificationProvider,
          ),
        ),
      ],
    );
  }

  Widget _buildDashboardContent(
    BuildContext context,
    MonitoringProvider monitoring,
    NotificationProvider notificationProvider,
  ) {
    if (monitoring.isLoading &&
        monitoring.currentReading == null &&
        monitoring.deviceStatus == null) {
      return const LoadingStateView(
        message: 'Connecting to AquaPulse telemetry...',
      );
    }

    if (monitoring.combinedError != null &&
        monitoring.currentReading == null &&
        monitoring.deviceStatus == null) {
      return ErrorStateView(
        message: monitoring.combinedError!,
        onRetry: monitoring.refreshMonitoring,
      );
    }

    if (monitoring.currentReading == null && monitoring.deviceStatus == null) {
      return EmptyStateView(
        icon: Icons.sensors_off,
        title: 'No Telemetry Data Yet',
        message:
            'Add test values under /current and /device in Firebase Realtime Database to begin live monitoring.',
        actionLabel: 'Refresh',
        onAction: monitoring.refreshMonitoring,
      );
    }

    final reading = monitoring.currentReading;
    final device = monitoring.deviceStatus;
    final connectionState = monitoring.connectionState;
    final isStale = monitoring.isSensorDataStale;

    return RefreshIndicator(
      onRefresh: () async => monitoring.refreshMonitoring(),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (monitoring.combinedError != null) ...[
            AlertBanner(
              title: 'Connection Issue',
              message: monitoring.combinedError!,
              color: AppTheme.errorRed,
              icon: Icons.error_outline,
            ),
            const SizedBox(height: 12),
          ],
          if (connectionState == DeviceConnectionState.offline) ...[
            AlertBanner(
              title: 'ESP32 Device Offline',
              message:
                  'No heartbeat received within ${AppConfig.heartbeatTimeout.inSeconds} seconds. Displayed readings may not reflect live tank conditions.',
              color: AppTheme.errorRed,
              icon: Icons.wifi_off,
            ),
            const SizedBox(height: 12),
          ],
          if (reading != null && isStale) ...[
            AlertBanner(
              title: 'Outdated Sensor Readings',
              message:
                  'Latest reading was recorded ${SensorRules.formatRelativeAge(reading.timestamp)} (${SensorRules.formatTimestamp(reading.timestamp)}).',
              color: AppTheme.warningOrange,
              icon: Icons.schedule,
            ),
            const SizedBox(height: 12),
          ],
          _WaterLevelSummaryCard(
            monitoring: monitoring,
            onTap: () => onNavigateToTab(1),
          ),
          const SizedBox(height: 14),
          _TemperatureSummaryCard(
            monitoring: monitoring,
            onTap: () => onNavigateToTab(2),
          ),
          const SizedBox(height: 14),
          _DeviceStatusCard(
            connectionState: connectionState,
            lastSeen: device?.lastSeen,
            lastSensorUpdate: reading?.timestamp,
          ),
          const SizedBox(height: 20),
          Text(
            'Quick Navigation',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _QuickShortcutsGrid(onNavigateToTab: onNavigateToTab),
          const SizedBox(height: 20),
          Text(
            'Recent Activity',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 10),
          _RecentActivityCard(
            monitoring: monitoring,
            notificationProvider: notificationProvider,
          ),
        ],
      ),
    );
  }
}

class _WaterLevelSummaryCard extends StatelessWidget {
  const _WaterLevelSummaryCard({
    required this.monitoring,
    required this.onTap,
  });

  final MonitoringProvider monitoring;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reading = monitoring.currentReading;
    final category = reading?.waterLevelCategory;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: reading == null || category == null
              ? const Text(
                  'Water Level: No reading available under /current.',
                  style: TextStyle(color: AppTheme.textMutedGray),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.water_drop, color: AppTheme.primaryBlue),
                            SizedBox(width: 8),
                            Text(
                              'Water Level',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        StatusBadge(
                          label: category.label,
                          color: category.color,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _CategoricalLevelBar(category: category),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _MiniSwitchPill(
                          label: 'Low',
                          value: reading.lowSwitch,
                        ),
                        _MiniSwitchPill(
                          label: 'Middle',
                          value: reading.middleSwitch,
                        ),
                        _MiniSwitchPill(
                          label: 'High',
                          value: reading.highSwitch,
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

class _CategoricalLevelBar extends StatelessWidget {
  const _CategoricalLevelBar({required this.category});

  final WaterLevelCategory category;

  @override
  Widget build(BuildContext context) {
    final isError = category == WaterLevelCategory.sensorError;
    final activeTier = category.visualTier;

    return Row(
      children: List.generate(3, (index) {
        final tierIndex = index + 1;
        final isFilled = !isError && activeTier >= tierIndex;
        return Expanded(
          child: Container(
            height: 10,
            margin: EdgeInsets.only(right: index < 2 ? 6 : 0),
            decoration: BoxDecoration(
              color: isError
                  ? AppTheme.errorRed.withValues(alpha: 0.25)
                  : (isFilled
                      ? category.color
                      : AppTheme.borderLight),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
      }),
    );
  }
}

class _MiniSwitchPill extends StatelessWidget {
  const _MiniSwitchPill({required this.label, required this.value});

  final String label;
  final bool? value;

  @override
  Widget build(BuildContext context) {
    final text = value == null ? 'ERR' : (value! ? 'ON' : 'OFF');
    final color = value == null
        ? AppTheme.errorRed
        : (value! ? AppTheme.successGreen : AppTheme.textMutedGray);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Text(
        '$label: $text',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _TemperatureSummaryCard extends StatelessWidget {
  const _TemperatureSummaryCard({
    required this.monitoring,
    required this.onTap,
  });

  final MonitoringProvider monitoring;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reading = monitoring.currentReading;
    final category = reading?.temperatureCategory ??
        TemperatureCategory.sensorUnavailable;
    final temp = reading?.temperature;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: category.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.thermostat,
                  color: category.color,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Water Temperature',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      temp != null && temp.isFinite
                          ? '${temp.toStringAsFixed(1)} °C'
                          : 'Unavailable',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: category.color,
                      ),
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: category.label,
                color: category.color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceStatusCard extends StatelessWidget {
  const _DeviceStatusCard({
    required this.connectionState,
    required this.lastSeen,
    required this.lastSensorUpdate,
  });

  final DeviceConnectionState connectionState;
  final DateTime? lastSeen;
  final DateTime? lastSensorUpdate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.memory, color: AppTheme.primaryBlue),
                    SizedBox(width: 8),
                    Text(
                      'ESP32 Device Status',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                StatusBadge(
                  label: connectionState.label,
                  color: connectionState.color,
                  icon: connectionState == DeviceConnectionState.online
                      ? Icons.check_circle
                      : (connectionState == DeviceConnectionState.offline
                          ? Icons.cancel
                          : Icons.sync),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _InfoRow(
              label: 'Last Heartbeat',
              value: lastSeen != null
                  ? '${SensorRules.formatRelativeAge(lastSeen)} (${SensorRules.formatShortTime(lastSeen)})'
                  : 'No heartbeat recorded',
            ),
            const SizedBox(height: 6),
            _InfoRow(
              label: 'Last Sensor Update',
              value: lastSensorUpdate != null
                  ? SensorRules.formatTimestamp(lastSensorUpdate)
                  : 'No reading timestamp',
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textMutedGray,
            fontSize: 13,
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickShortcutsGrid extends StatelessWidget {
  const _QuickShortcutsGrid({required this.onNavigateToTab});

  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      (
        label: 'Water Monitoring',
        icon: Icons.water_drop,
        tab: 1,
        color: AppTheme.primaryBlue,
      ),
      (
        label: 'Temperature',
        icon: Icons.thermostat,
        tab: 2,
        color: AppTheme.secondaryLightBlue,
      ),
      (
        label: 'History',
        icon: Icons.history,
        tab: 3,
        color: AppTheme.successGreen,
      ),
      (
        label: 'Settings',
        icon: Icons.settings,
        tab: 4,
        color: AppTheme.textMutedGray,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: shortcuts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 2.3,
      ),
      itemBuilder: (context, index) {
        final item = shortcuts[index];
        return Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onNavigateToTab(item.tab),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Icon(item.icon, color: item.color),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.label,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({
    required this.monitoring,
    required this.notificationProvider,
  });

  final MonitoringProvider monitoring;
  final NotificationProvider notificationProvider;

  @override
  Widget build(BuildContext context) {
    final items = <_DashboardEvent>[];

    for (final event in monitoring.sessionEvents) {
      items.add(
        _DashboardEvent(
          title: event.title,
          subtitle: event.subtitle,
          time: event.timestamp,
          isAlert: event.isAlert,
        ),
      );
    }

    for (final notification in notificationProvider.notifications.take(3)) {
      items.add(
        _DashboardEvent(
          title: notification.title,
          subtitle: notification.description,
          time: notification.timestamp,
          isAlert: true,
        ),
      );
    }

    for (final record in monitoring.recentHistory.reversed.take(3)) {
      if (record.timestamp == null) continue;
      final tempText = record.temperature != null
          ? '${record.temperature!.toStringAsFixed(1)}°C'
          : 'N/A';
      items.add(
        _DashboardEvent(
          title: 'Reading: ${record.waterLevelCategory.label}',
          subtitle:
              'Temp: $tempText (${record.temperatureCategory.label})',
          time: record.timestamp!,
          isAlert: record.waterLevelCategory == WaterLevelCategory.sensorError,
        ),
      );
    }

    items.sort((a, b) => b.time.compareTo(a.time));
    final displayItems = items.take(AppConfig.recentActivityLimit).toList();

    if (displayItems.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No recent monitoring activity recorded yet.',
            style: TextStyle(color: AppTheme.textMutedGray),
          ),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: displayItems.length,
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: AppTheme.borderLight),
        itemBuilder: (context, index) {
          final item = displayItems[index];
          return ListTile(
            leading: Icon(
              item.isAlert
                  ? Icons.notifications_active_outlined
                  : Icons.event_note_outlined,
              color: item.isAlert
                  ? AppTheme.warningOrange
                  : AppTheme.primaryBlue,
            ),
            title: Text(
              item.title,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
            ),
            subtitle: Text(
              item.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12.5),
            ),
            trailing: Text(
              SensorRules.formatShortTime(item.time),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppTheme.textMutedGray,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardEvent {
  const _DashboardEvent({
    required this.title,
    required this.subtitle,
    required this.time,
    required this.isAlert,
  });

  final String title;
  final String subtitle;
  final DateTime time;
  final bool isAlert;
}
